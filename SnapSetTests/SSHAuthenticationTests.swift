import CryptoKit
import Foundation
import Network
import NIOCore
import NIOSSH
import NIOTransportServices
import XCTest
@testable import SnapSet

// The server listens only on the test device's loopback address.
private final class TestPasswordDelegate: NIOSSHServerUserAuthenticationDelegate, @unchecked Sendable {
    private let lock = NSLock()
    private var requests = 0
    var passwordRequests: Int { lock.withLock { requests } }
    var supportedAuthenticationMethods: NIOSSHAvailableUserAuthenticationMethods { .password }

    func requestReceived(request: NIOSSHUserAuthenticationRequest,
                         responsePromise: EventLoopPromise<NIOSSHUserAuthenticationOutcome>) {
        guard case .password(let password) = request.request else {
            responsePromise.succeed(.failure)
            return
        }
        lock.withLock { requests += 1 }
        responsePromise.succeed(request.username == "test" && password.password == "test-password" ? .success : .failure)
    }
}

final class SSHAuthenticationTests: XCTestCase {
    func testFingerprintFormatsAndManualEndpoint() throws {
        let bytes = Data(repeating: 0xAB, count: 32)
        let base64 = bytes.base64EncodedString().replacingOccurrences(of: "=", with: "")
        let hex = Array(repeating: "ab", count: 32).joined(separator: ":")
        XCTAssertEqual(HostFingerprint("SHA256:" + base64)?.digest, bytes)
        XCTAssertEqual(HostFingerprint(hex)?.digest, bytes)
        XCTAssertNil(HostFingerprint("invalid"))
        XCTAssertNotNil(WirelessCandidate.manual(address: "192.168.0.20", port: "22"))
        XCTAssertNotNil(WirelessCandidate.manual(address: "fe80::1", port: "2222"))
        XCTAssertNil(WirelessCandidate.manual(address: "not-an-ip", port: "22"))
        XCTAssertNil(WirelessCandidate.manual(address: "192.168.0.20", port: "0"))
    }

    func testSSHLoginValidatesHostBeforeSendingPassword() async throws {
        let group = NIOTSEventLoopGroup(loopCount: 1)
        defer { group.shutdownGracefully(queue: .global()) { _ in } }
        let key = NIOSSHPrivateKey(ed25519Key: .init())
        let keyString = String(openSSHPublicKey: key.publicKey)
        let keyBlob = try XCTUnwrap(Data(base64Encoded: String(keyString.split(separator: " ")[1])))
        let pin = try XCTUnwrap(HostFingerprint(Data(SHA256.hash(data: keyBlob)).base64EncodedString()))
        let wrongPin = try XCTUnwrap(HostFingerprint(Data(repeating: 0, count: 32).base64EncodedString()))
        let delegate = TestPasswordDelegate()
        let listener = try await NIOTSListenerBootstrap(group: group)
            .childChannelInitializer { channel in
                channel.eventLoop.makeCompletedFuture {
                    try channel.pipeline.syncOperations.addHandler(
                        NIOSSHHandler(role: .server(.init(hostKeys: [key], userAuthDelegate: delegate)),
                                     allocator: channel.allocator, inboundChildChannelInitializer: nil))
                }
            }
            .bind(host: "127.0.0.1", port: 0).get()
        defer { listener.close(promise: nil) }
        let port = try XCTUnwrap(listener.localAddress?.port)
        let endpoint = try XCTUnwrap(WirelessCandidate.manual(address: "127.0.0.1", port: String(port))).endpoint
        let authenticator = SSHAuthenticator()

        do {
            try await authenticator.authenticate(endpoint: endpoint, username: "test", password: "test-password", fingerprint: wrongPin)
            XCTFail("Unexpected authentication for a mismatched host key")
        } catch {
            XCTAssertEqual(error as? SSHAuthenticationError, .fingerprintMismatch)
        }
        XCTAssertEqual(delegate.passwordRequests, 0)

        do {
            try await authenticator.authenticate(endpoint: endpoint, username: "test", password: "wrong-password", fingerprint: pin)
            XCTFail("Unexpected authentication for a wrong password")
        } catch {
            XCTAssertEqual(error as? SSHAuthenticationError, .passwordRejected)
        }
        XCTAssertEqual(delegate.passwordRequests, 1)

        try await authenticator.authenticate(endpoint: endpoint, username: "test", password: "test-password", fingerprint: pin)
        XCTAssertEqual(delegate.passwordRequests, 2)
    }
}
