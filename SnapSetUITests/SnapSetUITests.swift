import XCTest

final class SnapSetUITests: XCTestCase {
    @MainActor
    func testFavoriteSimulateAndCopy() {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["-isolatedUITest"]
        app.launch()
        let feature = app.buttons["feature-scene-0"]
        XCTAssertTrue(feature.waitForExistence(timeout: 8))
        app.buttons.matching(identifier: "heart-scene-1").firstMatch.tap()
        app.tabBars.buttons["보관함"].tap()
        XCTAssertTrue(app.buttons["card-scene-1"].waitForExistence(timeout: 3))
        app.tabBars.buttons["프리셋"].tap()
        feature.tap()
        let apply = app.buttons["simulate"]
        XCTAssertTrue(apply.waitForExistence(timeout: 4))
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = "Preset details"
        shot.lifetime = .keepAlways
        add(shot)
        apply.tap()
        XCTAssertTrue(app.alerts["시뮬레이션 완료"].waitForExistence(timeout: 5))
        app.alerts.buttons["확인"].tap()
        app.buttons["edit"].tap()
        let save = app.buttons["save"]
        XCTAssertTrue(save.waitForExistence(timeout: 3))
        save.tap()
        XCTAssertTrue(app.buttons["내 프리셋"].waitForExistence(timeout: 4))
        app.buttons["내 프리셋"].tap()
        XCTAssertTrue(
            app.buttons.containing(NSPredicate(format: "label CONTAINS '주간 풍경 사본'")).firstMatch.waitForExistence(
                timeout: 3)
                || app.buttons.matching(NSPredicate(format: "label CONTAINS '주간 풍경 사본'")).firstMatch.exists)
    }
}

extension SnapSetUITests {
    @MainActor
    func testDiscoveryConnectsIdentifiedCamera() {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["-isolatedUITest"]
        app.launch()
        app.tabBars.buttons["카메라"].tap()
        app.buttons["discover-cameras"].tap()
        let discovered = app.buttons["connect-demo-2"]
        XCTAssertTrue(discovered.waitForExistence(timeout: 4))
        discovered.tap()
        let model = app.descendants(matching: .any)["recognized-model"].firstMatch
        XCTAssertTrue(model.waitForExistence(timeout: 4))
        XCTAssertEqual(model.value as? String, "Sony α7 IV")
        XCTAssertEqual(app.descendants(matching: .any)["demo-connection-status"].firstMatch.value as? String, "모의 연결됨")
    }

    @MainActor
    func testQuickSimulationFailureAndRecovery() {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["-isolatedUITest", "-darkUI"]
        app.launch()
        let tab = app.tabBars.buttons["카메라"]
        XCTAssertTrue(tab.waitForExistence(timeout: 6))
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = "Dark gallery"
        shot.lifetime = .keepAlways
        add(shot)
        tab.tap()
        app.switches["시뮬레이션"].firstMatch.coordinate(withNormalizedOffset: CGVector(dx: 0.92, dy: 0.5)).tap()
        let failure = app.switches["두 번째 설정 실패 재현"].firstMatch
        XCTAssertTrue(failure.waitForExistence(timeout: 3))
        failure.coordinate(withNormalizedOffset: CGVector(dx: 0.92, dy: 0.5)).tap()
        app.tabBars.buttons["프리셋"].tap()
        app.buttons["quick-scene-1"].tap()
        XCTAssertTrue(app.alerts["시뮬레이션 중단"].waitForExistence(timeout: 4))
        app.alerts.buttons["확인"].tap()
        tab.tap()
        app.buttons["이전 모의 설정 복원"].tap()
        XCTAssertTrue(app.alerts["시뮬레이션 복원 완료"].waitForExistence(timeout: 3))
    }
}
