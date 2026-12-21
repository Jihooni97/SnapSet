import CryptoKit
import Foundation
import Network
import NIOCore
import NIOSSH
import NIOTransportServices

enum SSHAuthenticationError: LocalizedError, Equatable {
    case invalidFingerprint, fingerprintMismatch, passwordRejected, timedOut, disconnected, transport

    var errorDescription: String? {
        switch self {
        case .invalidFingerprint: "카메라의 SHA-256 지문 형식을 확인하세요."
        case .fingerprintMismatch: "카메라 지문이 일치하지 않아 인증을 중단했습니다."
        case .passwordRejected: "SSH 사용자 인증에 실패했거나 비밀번호 인증을 지원하지 않습니다."
        case .timedOut: "SSH 인증 시간이 초과되었습니다."
        case .disconnected: "인증 완료 전에 연결이 종료되었습니다."
        case .transport: "SSH 연결에 실패했습니다. 주소, 포트, Wi-Fi 및 PC 원격 설정을 확인하세요."
        }
    }
}

struct HostFingerprint: Equatable, Sendable {
    let digest: Data

    init?(_ input: String) {
        let text = input.trimmingCharacters(in: .whitespacesAndNewlines)
        let hasPrefix = text.lowercased().hasPrefix("sha256:")
        let value = hasPrefix ? String(text.dropFirst(7)) : text
        let hex = value.replacingOccurrences(of: ":", with: "")
        if hex.count == 64, hex.allSatisfy(\.isHexDigit) {
            var bytes = Data()
            var start = hex.startIndex
            for _ in 0..<32 {
                let end = hex.index(start, offsetBy: 2)
                guard let byte = UInt8(hex[start..<end], radix: 16) else { return nil }
                bytes.append(byte)
                start = end
            }
            digest = bytes
            return
        }
        let padding = (4 - value.utf8.count % 4) % 4
        guard let bytes = Data(base64Encoded: value + String(repeating: "=", count: padding)), bytes.count == 32 else {
            return nil
        }
        digest = bytes
    }

    func matches(_ hostKey: NIOSSHPublicKey) -> Bool {
        let key = String(openSSHPublicKey: hostKey).split(separator: " ")
        guard key.count >= 2, let blob = Data(base64Encoded: String(key[1])) else { return false }
        return digest == Data(SHA256.hash(data: blob))
    }
}

// All delegate methods and observer callbacks run on the same NIO event loop.
private final class AuthenticationDelegate: NIOSSHClientServerAuthenticationDelegate, NIOSSHClientUserAuthenticationDelegate {
    private let fingerprint: HostFingerprint
    private let completion: EventLoopPromise<Void>
    private var offer: NIOSSHUserAuthenticationOffer?
    private(set) var verified = false
    private(set) var offeredPassword = false

    init(username: String, password: String, fingerprint: HostFingerprint, completion: EventLoopPromise<Void>) {
        self.fingerprint = fingerprint
        self.completion = completion
        offer = NIOSSHUserAuthenticationOffer(username: username, serviceName: "", offer: .password(.init(password: password)))
    }

    func validateHostKey(hostKey: NIOSSHPublicKey, validationCompletePromise: EventLoopPromise<Void>) {
        guard fingerprint.matches(hostKey) else {
            offer = nil
            completion.fail(SSHAuthenticationError.fingerprintMismatch)
            validationCompletePromise.fail(SSHAuthenticationError.fingerprintMismatch)
            return
        }
        verified = true
        validationCompletePromise.succeed(())
    }

    func nextAuthenticationType(availableMethods: NIOSSHAvailableUserAuthenticationMethods,
                                nextChallengePromise: EventLoopPromise<NIOSSHUserAuthenticationOffer?>) {
        guard verified, availableMethods.contains(.password), let offer else {
            self.offer = nil
            completion.fail(SSHAuthenticationError.passwordRejected)
            nextChallengePromise.fail(SSHAuthenticationError.passwordRejected)
            return
        }
        self.offer = nil
        offeredPassword = true
        nextChallengePromise.succeed(offer)
    }
}

private final class AuthenticationObserver: ChannelInboundHandler {
    typealias InboundIn = NIOAny
    private let delegate: AuthenticationDelegate
    private let completion: EventLoopPromise<Void>
    private var finished = false
    private var timer: Scheduled<Void>?

    init(delegate: AuthenticationDelegate, completion: EventLoopPromise<Void>) {
        self.delegate = delegate
        self.completion = completion
    }

    func handlerAdded(context: ChannelHandlerContext) {
        let observer = NIOLoopBound(self, eventLoop: context.eventLoop)
        timer = context.eventLoop.scheduleTask(in: .seconds(12)) {
            observer.value.finish(.failure(SSHAuthenticationError.timedOut))
        }
    }

    func userInboundEventTriggered(context: ChannelHandlerContext, event: Any) {
        if event is UserAuthSuccessEvent {
            if delegate.verified && delegate.offeredPassword {
                finish(.success(()))
            } else {
                finish(.failure(SSHAuthenticationError.passwordRejected))
            }
        }
        context.fireUserInboundEventTriggered(event)
    }

    func errorCaught(context: ChannelHandlerContext, error: any Error) {
        finish(.failure(error as? SSHAuthenticationError ?? SSHAuthenticationError.transport))
        context.close(promise: nil)
    }

    func channelInactive(context: ChannelHandlerContext) {
        finish(.failure(SSHAuthenticationError.disconnected))
        context.fireChannelInactive()
    }

    private func finish(_ result: Result<Void, any Error>) {
        guard !finished else { return }
        finished = true
        timer?.cancel()
        timer = nil
        completion.completeWith(result)
    }
}

struct SSHAuthenticator: Sendable {
    /// Verifies only a standard encrypted SSH login. No shell, forwarding, or camera command is sent.
    func authenticate(endpoint: NWEndpoint, username: String, password: String, fingerprint: HostFingerprint) async throws {
        let group = NIOTSEventLoopGroup(loopCount: 1)
        defer { group.shutdownGracefully(queue: .global()) { _ in } }
        let completed = group.next().makePromise(of: Void.self)
        let bootstrap = NIOTSConnectionBootstrap(group: group)
            .connectTimeout(.seconds(8))
            .channelInitializer { channel in
                channel.eventLoop.makeCompletedFuture {
                    let delegate = AuthenticationDelegate(username: username, password: password, fingerprint: fingerprint, completion: completed)
                    let ssh = NIOSSHHandler(role: .client(.init(userAuthDelegate: delegate, serverAuthDelegate: delegate)),
                                            allocator: channel.allocator, inboundChildChannelInitializer: nil)
                    try channel.pipeline.syncOperations.addHandler(ssh)
                    try channel.pipeline.syncOperations.addHandler(AuthenticationObserver(delegate: delegate, completion: completed))
                }
            }
        let channel: any Channel
        do {
            channel = try await bootstrap.connect(endpoint: endpoint).get()
        } catch {
            completed.fail(SSHAuthenticationError.transport)
            throw SSHAuthenticationError.transport
        }
        defer { channel.close(promise: nil) }
        try await completed.futureResult.get()
    }
}
