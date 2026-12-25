import XCTest

/// 起動画面 → 地図選択 → 探索 → 戻る、と設定の開け閉めが本物の画面でつながっているかを見る（#5）。
/// 位置情報の許可は CI が `simctl privacy grant` で先に済ませる。手元で許可の確認が出たときは閉じる
@MainActor
final class AppNavigationUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUpWithError() throws {
        continueAfterFailure = false
        app = XCUIApplication()
        // 遊び方（初回だけ全画面で出る）は見終わった扱いにして、つなぎだけを見る（#10）。
        // UserDefaults の引数の上書きなので、シミュレータに残る記録は変えない
        app.launchArguments += ["-tutorial.isFirstLaunch", "YES", "-tutorial.isCompleted", "YES"]
        app.launch()
    }

    override func tearDownWithError() throws {
        app.terminate()
        app = nil
    }

    func testStartToExplorationAndBack() throws {
        let startButton = app.buttons["startHuntButton"]
        XCTAssertTrue(startButton.waitForExistence(timeout: 10), "起動画面に「宝探しを始める」がない")
        startButton.tap()

        XCTAssertTrue(app.navigationBars["宝の地図"].waitForExistence(timeout: 10), "地図選択に進んでいない")
        let uenoRow = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "上野")).firstMatch
        XCTAssertTrue(uenoRow.waitForExistence(timeout: 10), "上野の地図が一覧にない")
        uenoRow.tap()

        dismissLocationAlertIfNeeded()
        XCTAssertTrue(app.navigationBars["宝探し"].waitForExistence(timeout: 10), "探索画面に進んでいない")
        XCTAssertTrue(app.buttons["宝を探す"].exists, "探索画面に「宝を探す」がない")
        XCTAssertTrue(app.buttons["ソナーモード"].exists, "探し方の切り替えがない")

        app.navigationBars["宝探し"].buttons.firstMatch.tap()
        XCTAssertTrue(app.navigationBars["宝の地図"].waitForExistence(timeout: 10), "探索から地図選択に戻れない")
    }

    func testOpenAndCloseSettings() throws {
        let settingsButton = app.buttons["settingsButton"]
        XCTAssertTrue(settingsButton.waitForExistence(timeout: 10), "起動画面に設定のボタンがない")
        settingsButton.tap()

        let settingsBar = app.navigationBars["設定"]
        XCTAssertTrue(settingsBar.waitForExistence(timeout: 10), "設定が開かない")

        settingsBar.swipeDown(velocity: .fast)
        XCTAssertTrue(app.buttons["startHuntButton"].waitForExistence(timeout: 10), "設定を閉じて起動画面に戻れない")
    }

    func testHowToPlayOpensTutorialFromStart() throws {
        let howToPlay = app.buttons["howToPlayButton"]
        XCTAssertTrue(howToPlay.waitForExistence(timeout: 10), "起動画面に「遊び方」がない")
        howToPlay.tap()

        let title = app.staticTexts["tutorialTitle"]
        XCTAssertTrue(title.waitForExistence(timeout: 10), "遊び方が開かない")
        XCTAssertEqual(title.label, "公園で 宝さがし", "見終わった後でも 1 ページ目から始まっていない")

        let next = app.buttons["tutorialNextButton"]
        // ページが変わったのを見てから次を押す（続けて押すと、切り替わる前の押下が抜けることがある）
        for nextTitle in ["ダウジングで 方角を知る", "ソナーで 近さを知る", "近づいたら 宝を探す"] {
            next.tap()
            XCTAssertTrue(
                app.staticTexts[nextTitle].waitForExistence(timeout: 5),
                "「\(nextTitle)」のページに進んでいない"
            )
        }
        XCTAssertEqual(next.label, "はじめる")
        next.tap()
        XCTAssertTrue(app.buttons["startHuntButton"].waitForExistence(timeout: 10), "遊び方を閉じて起動画面に戻れない")
    }

    /// 位置情報の確認（システムの画面）が出ていたら、使用中だけ許可して閉じる
    private func dismissLocationAlertIfNeeded() {
        let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        let alert = springboard.alerts.firstMatch
        guard alert.waitForExistence(timeout: 3) else { return }
        let allow = alert.buttons.matching(NSPredicate(
            format: "label CONTAINS %@ OR label CONTAINS %@", "While Using", "使用中"
        )).firstMatch
        if allow.exists {
            allow.tap()
        } else {
            alert.buttons.firstMatch.tap()
        }
    }
}


/// 初めての起動で遊び方が全画面で出て、「とばす」で起動画面に戻れるか（#10）
@MainActor
final class FirstLaunchTutorialUITests: XCTestCase {
    func testTutorialShowsOnFirstLaunchAndCanBeSkipped() throws {
        continueAfterFailure = false
        let app = XCUIApplication()
        // 初めての起動と同じ状態にする（UserDefaults の引数の上書き。シミュレータの記録は変えない）
        app.launchArguments += ["-tutorial.isFirstLaunch", "NO", "-tutorial.isCompleted", "NO"]
        app.launch()
        defer { app.terminate() }

        let title = app.staticTexts["tutorialTitle"]
        XCTAssertTrue(title.waitForExistence(timeout: 10), "初めての起動で遊び方が出ない")
        XCTAssertEqual(title.label, "公園で 宝さがし")

        app.buttons["tutorialSkipButton"].tap()
        XCTAssertTrue(app.buttons["startHuntButton"].waitForExistence(timeout: 10), "「とばす」で起動画面に戻れない")
    }
}
