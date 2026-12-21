import XCTest

@testable import SnapSet

final class SnapSetTests: XCTestCase {
    func testAllScenesAreValid() {
        XCTAssertEqual(Set(Preset.defaults.map(\.id)).count, 14)
        XCTAssertEqual(Set(Catalog().presets.map(\.id)), Set(Preset.defaults.map(\.id)))
        for p in Preset.defaults {
            XCTAssertNil(p.values.issue(), p.name)
            XCTAssertTrue((0..<14).contains(p.scene))
            XCTAssertFalse(p.copyForEditing().isDefault)
        }
    }

    func testConflictingSettings() {
        XCTAssertNotNil(Settings().issue())
        XCTAssertNotNil(([.mode: "S", .aperture: "F8"] as Settings).issue())
        XCTAssertNotNil(([.shutter: "1/60"] as Settings).issue(current: [.mode: "A"]))
        XCTAssertNotNil(([.iso: "1000000"] as Settings).issue())
        XCTAssertNotNil(([.focus: "AF-S", .area: "추적: 존"] as Settings).issue())
    }

    @MainActor func testSaveEditAndDelete() throws {
        let file = URL.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: file) }
        let library = Library(file: file)
        var copy = Preset.defaults[1].copyForEditing()
        XCTAssertTrue(library.upsert(copy))
        library.toggle(copy.id)
        copy.name = "오후"
        XCTAssertTrue(library.upsert(copy))
        library.change {
            $0.record(copy.id)
            $0.record(copy.id)
            $0.restore()
        }
        let reopened = Library(file: file)
        XCTAssertEqual(reopened.catalog.presets.count, 15)
        XCTAssertEqual(reopened.catalog.presets.first, copy)
        XCTAssertEqual(reopened.catalog.recent, [copy.id])
        XCTAssertTrue(reopened.catalog.favorites.contains(copy.id))
        reopened.change { $0.remove(copy.id) }
        let final = Library(file: file).catalog
        XCTAssertEqual(final.presets.count, 14)
        XCTAssertTrue(final.favorites.isEmpty)
        XCTAssertTrue(final.recent.isEmpty)
    }

    @MainActor func testUnreadableDataIsPreserved() throws {
        let file = URL.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: file) }
        let data = Data("bad-json".utf8)
        try data.write(to: file)
        let library = Library(file: file)
        XCTAssertFalse(library.upsert(Preset()))
        XCTAssertEqual(try Data(contentsOf: file), data)
    }

    @MainActor func testDiscoveryConnectsReturnedDeviceAndClearsOnDisconnect() async {
        let discovery = CameraDiscovery()
        await discovery.search()
        guard case .results(let devices) = discovery.state else {
            return XCTFail("Expected discovery results")
        }
        XCTAssertEqual(devices.count, 2)
        XCTAssertEqual(Set(devices.map(\.id)).count, 2)
        let camera = Simulation()
        camera.start(device: devices[1])
        XCTAssertTrue(camera.active)
        XCTAssertEqual(camera.detectedCamera, devices[1])
        camera.stop()
        XCTAssertFalse(camera.active)
        XCTAssertNil(camera.detectedCamera)
    }

    @MainActor func testSimulationReadbackAndUnselectedValues() async {
        let camera = Simulation()
        camera.start()
        for p in Preset.defaults {
            let outcome = await camera.execute(p, delay: .zero)
            XCTAssertTrue(outcome.complete, p.name)
            for (key, value) in p.values { XCTAssertEqual(camera.values[key], value) }
        }
        var expected = camera.values
        expected[.iso] = "500"
        _ = await camera.execute(Preset(values: [.iso: "500"]), delay: .zero)
        XCTAssertEqual(camera.values, expected)
    }

    @MainActor func testStopAndRestorePartialWrite() async {
        let camera = Simulation()
        let before = camera.values
        let p = Preset.defaults[0]
        let offline = await camera.execute(p, delay: .zero)
        XCTAssertFalse(offline.complete)
        camera.start()
        camera.simulateFailure = true
        let outcome = await camera.execute(p, delay: .zero)
        XCTAssertFalse(outcome.complete)
        XCTAssertNil(camera.applied)
        XCTAssertNotEqual(camera.values, before)
        camera.restore()
        XCTAssertEqual(camera.values, before)
        XCTAssertFalse(camera.canRestore)
    }

    @MainActor func testCancelPreventsSuccess() async {
        let camera = Simulation()
        let library = Library(file: URL.temporaryDirectory.appending(path: UUID().uuidString))
        camera.start()
        camera.apply(Preset.defaults[0], library: library)
        camera.cancel()
        while camera.running { await Task.yield() }
        XCTAssertEqual(camera.result?.complete, false)
        XCTAssertTrue(library.catalog.recent.isEmpty)
    }
}
