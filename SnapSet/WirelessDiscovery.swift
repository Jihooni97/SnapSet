import Foundation
import Network
import Observation

struct WirelessCandidate: Identifiable, Equatable, Sendable {
    let endpoint: NWEndpoint
    let name: String

    var id: NWEndpoint { endpoint }

    var supportsSSH: Bool {
        if case let .service(_, type, _, _) = endpoint {
            return type.trimmingCharacters(in: CharacterSet(charactersIn: ".")) == "_ssh._tcp"
        }
        return true
    }

    static func manual(address: String, port: String) -> Self? {
        let address = address.trimmingCharacters(in: .whitespacesAndNewlines)
        guard IPv4Address(address) != nil || IPv6Address(address) != nil,
              let number = UInt16(port), number != 0,
              let port = NWEndpoint.Port(rawValue: number) else { return nil }
        return Self(endpoint: .hostPort(host: .init(address), port: port), name: address)
    }
}

// Browses standard SSH and Picture Transfer Protocol Bonjour services.
// Whether Sony cameras advertise these services has to be tested on hardware.
@MainActor @Observable
final class WirelessDiscovery {
    private(set) var candidates: [WirelessCandidate] = []
    private(set) var scanning = false
    private(set) var message: String?
    private var browsers: [String: NWBrowser] = [:]
    private var resultsByService: [String: [WirelessCandidate]] = [:]
    private var failedServices = Set<String>()
    private var timeout: Task<Void, Never>?
    private var generation = UUID()

    func start() {
        stop()
        candidates = []
        message = nil
        scanning = true
        let token = generation
        resultsByService = [:]
        failedServices = []
        for type in ["_ssh._tcp", "_ptp._tcp"] {
            startBrowser(type: type, token: token)
        }
        timeout = Task { [weak self] in
            try? await Task.sleep(for: .seconds(10))
            guard !Task.isCancelled, let self, self.generation == token else { return }
            if self.candidates.isEmpty {
                self.message = self.message ?? "PTP 또는 SSH 서비스가 발견되지 않았습니다. 카메라 IP로 직접 연결할 수 있습니다."
            }
            self.stop()
        }
    }

    private func startBrowser(type: String, token: UUID) {
        let browser = NWBrowser(for: .bonjour(type: type, domain: "local."), using: .tcp)
        browsers[type] = browser
        browser.browseResultsChangedHandler = { [weak self] results, _ in
            let candidates = results.compactMap { result -> WirelessCandidate? in
                guard case let .service(name, _, _, _) = result.endpoint else { return nil }
                return WirelessCandidate(endpoint: result.endpoint, name: name)
            }
            Task { @MainActor in
                guard let self, self.generation == token else { return }
                self.resultsByService[type] = candidates
                self.candidates = self.resultsByService.values.flatMap { $0 }.sorted {
                    $0.name.localizedStandardCompare($1.name) == .orderedAscending
                }
            }
        }
        browser.stateUpdateHandler = { [weak self] state in
            Task { @MainActor in
                guard let self, self.generation == token else { return }
                switch state {
                case .failed:
                    self.failedServices.insert(type)
                    self.message = "일부 검색에 실패했습니다. Wi-Fi 및 iOS 로컬 네트워크 권한을 확인하세요."
                    if self.failedServices.count == self.browsers.count { self.stop() }
                case .waiting:
                    self.message = "네트워크 또는 로컬 네트워크 접근 허용을 기다리는 중입니다."
                case .ready:
                    if self.failedServices.isEmpty { self.message = nil }
                default:
                    break
                }
            }
        }
        browser.start(queue: .main)
    }

    func stop() {
        generation = UUID()
        timeout?.cancel()
        timeout = nil
        for browser in browsers.values { browser.cancel() }
        browsers = [:]
        scanning = false
    }
}
