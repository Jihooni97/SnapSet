import Foundation
import Observation

struct DiscoveredCamera: Identifiable, Equatable, Sendable {
    let id: String
    let manufacturer: String
    let model: String
    let firmware: String?

    var name: String { "\(manufacturer) \(model)" }
}

// Discovery is independent of preset application and does not require a model input.
protocol CameraDiscovering: Sendable {
    func discover() async throws -> [DiscoveredCamera]
}

struct MockCameraDiscovery: CameraDiscovering {
    func discover() async throws -> [DiscoveredCamera] {
        [
            DiscoveredCamera(id: "demo-1", manufacturer: "Sony", model: "α7C II", firmware: nil),
            DiscoveredCamera(id: "demo-2", manufacturer: "Sony", model: "α7 IV", firmware: nil),
        ]
    }
}

@MainActor @Observable
final class CameraDiscovery {
    enum State: Equatable {
        case idle, searching, results([DiscoveredCamera]), failed
    }

    private let provider: any CameraDiscovering
    private(set) var state: State = .idle

    init(provider: any CameraDiscovering = MockCameraDiscovery()) {
        self.provider = provider
    }

    func search() async {
        guard state != .searching else { return }
        state = .searching
        do {
            let devices = try await provider.discover()
            try Task.checkCancellation()
            state = .results(devices)
        } catch is CancellationError {
            state = .idle
        } catch {
            state = .failed
        }
    }
}
