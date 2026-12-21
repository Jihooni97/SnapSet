import Foundation
import Observation

// A local state machine for exercising partial writes, cancellation and readback.
// No network endpoints, wire protocol, or real device capabilities.
struct MockTransport {
    private(set) var values: Settings = [
        .mode: "M", .aperture: "F4", .iso: "200", .shutter: "1/125", .focus: "AF-S", .white: "자동", .steady: "켬",
        .drive: "단일 촬영",
    ]
    var failSecondWrite = false
    func read() -> Settings { values }
    mutating func write(_ key: Setting, value: String, number: Int) -> Bool {
        guard !(failSecondWrite && number == 2), key.choices.contains(value) else { return false }
        values[key] = value
        if key == .mode {
            if !["A", "M"].contains(value) { values[.aperture] = nil }
            if !["S", "M"].contains(value) { values[.shutter] = nil }
        }
        if key == .focus && (value == "MF" || (value != "AF-C" && values[.area] == "추적: 존")) {
            values[.area] = nil
        }
        return true
    }
}

struct Outcome: Identifiable {
    let id = UUID()
    let title: String
    let message: String
    var complete = false
}

@MainActor @Observable
final class Simulation {
    private(set) var active = false
    private(set) var detectedCamera: DiscoveredCamera?
    private(set) var applied: Preset?
    private(set) var transport = MockTransport()
    private(set) var running = false
    private var backup: MockTransport?
    private var previous: Preset?
    var result: Outcome?
    var simulateFailure = false
    private var task: Task<Void, Never>?
    var canRestore: Bool { backup != nil && !running }
    var values: Settings { transport.read() }

    func start(device: DiscoveredCamera? = nil) {
        guard !active else { return }
        detectedCamera = device
        active = true
    }
    func stop() {
        guard !running else { return }
        active = false
        detectedCamera = nil
        applied = nil
        backup = nil
        previous = nil
        simulateFailure = false
        transport = MockTransport()
    }
    func restore() {
        guard canRestore, let backup else { return }
        transport = backup
        applied = previous
        self.backup = nil
        previous = nil
        result = Outcome(title: "시뮬레이션 복원 완료", message: "직전 적용 전의 모의 설정으로 되돌렸습니다.")
    }
    func cancel() { task?.cancel() }

    func apply(_ preset: Preset, library: Library) {
        guard active, !running else { return }
        running = true
        task = Task {
            let outcome = await execute(preset)
            if outcome.complete { library.change { $0.record(preset.id) } }
            result = outcome
            running = false
            task = nil
        }
    }

    func execute(_ preset: Preset, delay: Duration = .milliseconds(150)) async -> Outcome {
        guard active else { return Outcome(title: "연결 안 됨", message: "시뮬레이션을 시작하세요.") }
        if let error = preset.values.issue(current: values) {
            return Outcome(title: "시뮬레이션 적용 불가", message: error)
        }
        backup = transport
        previous = applied
        applied = nil
        transport.failSecondWrite = simulateFailure
        let keys = Setting.allCases.filter { preset.values[$0] != nil }
        var failure: String?
        var done = [String]()
        for (index, key) in keys.enumerated() {
            do {
                try await Task.sleep(for: delay)
                try Task.checkCancellation()
            } catch {
                failure = "사용자가 취소했습니다."
                break
            }
            guard let value = preset.values[key],
                transport.write(key, value: value, number: index + 1),
                transport.read()[key] == value
            else {
                failure = "\(key.rawValue) 변경에 실패했습니다."
                break
            }
            done.append(key.rawValue)
        }
        let snapshot = transport.read()
        if let failure {
            let left = keys.dropFirst(done.count).map(\.rawValue).joined(separator: ", ")
            return Outcome(
                title: "시뮬레이션 중단",
                message:
                    "\(failure)\n확인 완료 · \(done.isEmpty ? "없음" : done.joined(separator: ", "))\n미완료 · \(left)\n카메라 탭에서 이전 모의 설정으로 복원할 수 있습니다."
            )
        }
        guard preset.values.allSatisfy({ snapshot[$0.key] == $0.value }) else {
            return Outcome(title: "시뮬레이션 불일치", message: "카메라 탭에서 모의 설정을 확인하세요.")
        }
        applied = preset
        return Outcome(
            title: "시뮬레이션 완료", message: "\(preset.name) · \(done.count)개 모의 설정을 확인했습니다.\n실제 카메라는 변경되지 않았습니다.",
            complete: true)
    }
}
