import XCTest

final class ScreenshotTests: XCTestCase {

    let app = XCUIApplication()

    override func setUp() {
        continueAfterFailure = false
        app.launch()
    }

    func testTakeScreenshots() {
        sleep(2)

        // Screenshot 1: Half court (default state)
        let shot1 = XCUIScreen.main.screenshot()
        let attach1 = XCTAttachment(screenshot: shot1)
        attach1.name = "01_halfcourt"
        attach1.lifetime = .keepAlways
        add(attach1)
        saveScreenshot(shot1.pngRepresentation, name: "screenshot_1_halfcourt.png")

        // Tap "Half" button to switch to Full court
        let halfButton = app.buttons["Half"]
        if halfButton.exists {
            halfButton.tap()
            sleep(1)
        }

        // Screenshot 2: Full court
        let shot2 = XCUIScreen.main.screenshot()
        let attach2 = XCTAttachment(screenshot: shot2)
        attach2.name = "02_fullcourt"
        attach2.lifetime = .keepAlways
        add(attach2)
        saveScreenshot(shot2.pngRepresentation, name: "screenshot_2_fullcourt.png")

        // Tap "Full" to go back to Half
        let fullButton = app.buttons["Full"]
        if fullButton.exists {
            fullButton.tap()
            sleep(1)
        }

        // Tap draw mode (pencil icon)
        let pencilButton = app.buttons.matching(identifier: "pencil.tip").firstMatch
        if pencilButton.exists {
            pencilButton.tap()
            sleep(1)
        }

        // Screenshot 3: Draw mode with tools visible
        let shot3 = XCUIScreen.main.screenshot()
        let attach3 = XCTAttachment(screenshot: shot3)
        attach3.name = "03_drawtools"
        attach3.lifetime = .keepAlways
        add(attach3)
        saveScreenshot(shot3.pngRepresentation, name: "screenshot_3_drawtools.png")

        // Draw a line on the court
        let courtArea = app.otherElements.firstMatch
        let start = courtArea.coordinate(withNormalizedOffset: CGVector(dx: 0.3, dy: 0.5))
        let end = courtArea.coordinate(withNormalizedOffset: CGVector(dx: 0.7, dy: 0.35))
        start.press(forDuration: 0.05, thenDragTo: end)
        sleep(1)

        // Screenshot 4: With drawn line
        let shot4 = XCUIScreen.main.screenshot()
        let attach4 = XCTAttachment(screenshot: shot4)
        attach4.name = "04_withline"
        attach4.lifetime = .keepAlways
        add(attach4)
        saveScreenshot(shot4.pngRepresentation, name: "screenshot_4_withline.png")
    }

    // MARK: - Store screenshots (ja, 4 scenes)
    //
    // 実際のタップ・ドラッグで場面を作り、XCUIScreen の生画像を STORE_SHOT_DIR に 01〜04.png で保存する。
    //   01 … ハーフコート 5 対 5 にパス・カット・ドリブル・スクリーンの線を描いた画面（移動モード）
    //   02 … ハーフコート初期配置（ボールは 1 番が持っている）
    //   03 … 描画モードで線の種類・色のツールが見えている画面
    //   04 … オールコートでプレス（2-2-1）の配置にした画面
    // コートの位置は画面の床の色から求める（端末ごとに座標を書かない）。
    func testStoreShots() throws {
        let env = ProcessInfo.processInfo.environment
        let dir = env["STORE_SHOT_DIR"] ?? "/tmp/bp_store_shots"
        try? FileManager.default.createDirectory(atPath: dir, withIntermediateDirectories: true)
        app.terminate()
        app.launchArguments = ["-AppleLanguages", "(ja)", "-AppleLocale", "ja_JP"]
        app.launch()
        XCUIDevice.shared.orientation = .portrait
        sleep(3)

        func save(_ name: String) {
            let shot = XCUIScreen.main.screenshot()
            try? shot.pngRepresentation.write(to: URL(fileURLWithPath: dir).appendingPathComponent(name))
            let a = XCTAttachment(screenshot: shot)
            a.name = name
            a.lifetime = .keepAlways
            add(a)
        }

        // 02: 初期配置（ボールを持った 1 番）
        save("02.png")

        guard let half = courtRect() else { return XCTFail("コートが見つかりません") }
        func pt(_ x: CGFloat, _ y: CGFloat, in r: CGRect) -> XCUICoordinate {
            app.coordinate(withNormalizedOffset: .zero)
                .withOffset(CGVector(dx: r.minX + x * r.width, dy: r.minY + (1 - y) * r.height))
        }

        // 描画モード
        let pencil = app.buttons.matching(identifier: "pencil.tip").firstMatch
        XCTAssertTrue(pencil.waitForExistence(timeout: 5), "描画ボタンが見つかりません")
        pencil.tap()
        sleep(1)

        // 下のツールバー：コートより下のボタンを左から（移動・描画・消しゴム・線の種類 5 つ）
        let bottomButtons = app.buttons.allElementsBoundByIndex
            .filter { $0.exists && $0.frame.minY > half.maxY && $0.frame.width > 0 }
            .sorted { $0.frame.minX < $1.frame.minX }
        XCTAssertGreaterThanOrEqual(bottomButtons.count, 8, "ツールバーのボタンが足りません: \(bottomButtons.count)")
        let typeButtons = Array(bottomButtons[3..<8]) // plain, cut, pass, dribble, screen
        let btn = typeButtons[0].frame.width
        let colorSize = btn * 0.58
        let lastType = typeButtons[4].frame
        func colorPoint(_ j: Int) -> XCUICoordinate {
            let x = lastType.maxX + 4 + 1 + 4 + CGFloat(j) * (colorSize + 4) + colorSize / 2
            return app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: x, dy: lastType.midY))
        }
        // colors: 0 black, 1 red, 2 blue（3 green・4 orange は横スクロールの先）
        func draw(type: Int, color: Int, from a: (CGFloat, CGFloat), to b: (CGFloat, CGFloat)) {
            typeButtons[type].tap()
            colorPoint(color).tap()
            pt(a.0, a.1, in: half).press(forDuration: 0.1, thenDragTo: pt(b.0, b.1, in: half),
                                         withVelocity: 250, thenHoldForDuration: 0.1)
            usleep(400_000)
        }
        draw(type: 2, color: 0, from: (0.57, 0.69), to: (0.77, 0.56))   // パス 1 → 2
        draw(type: 1, color: 1, from: (0.21, 0.49), to: (0.42, 0.20))   // カット 3 → ゴール下
        draw(type: 3, color: 0, from: (0.79, 0.47), to: (0.66, 0.26))   // ドリブル 2 の突破
        draw(type: 4, color: 2, from: (0.12, 0.26), to: (0.21, 0.40))   // スクリーン 5 → 3 番の守備
        // 描画ツールが見えるよう、線の種類は「パス」を選んだ状態にしておく
        typeButtons[2].tap()
        colorPoint(0).tap()
        sleep(1)
        save("03.png")

        // 01: 移動モードに戻して線と 5 対 5
        bottomButtons[0].tap()
        sleep(1)
        save("01.png")

        // 04: オールコート →プレス（2-2-1）の配置
        let toggle = app.buttons.matching(NSPredicate(format: "label IN %@", ["ハーフ", "Half"])).firstMatch
        XCTAssertTrue(toggle.waitForExistence(timeout: 5), "ハーフ／オールの切り替えが見つかりません")
        toggle.tap()
        sleep(2)
        guard let full = courtRect() else { return XCTFail("オールコートが見つかりません") }
        // Formation.fullCourtPlayers の位置（offense / defense）→ プレスの位置
        let moves: [((CGFloat, CGFloat), (CGFloat, CGFloat))] = [
            // defense 2-2-1（重なっている守備側が手前なので先に動かす）
            ((0.50, 0.30), (0.56, 0.90)),   // X1 スローインを守る
            ((0.75, 0.225), (0.72, 0.80)),  // X2
            ((0.25, 0.225), (0.30, 0.78)),  // X3
            ((0.84, 0.09), (0.78, 0.62)),   // X4
            ((0.12, 0.09), (0.50, 0.40)),   // X5 最後尾
            // offense
            ((0.50, 0.35), (0.64, 0.975)),  // 1 エンドからスローイン（ボール）
            ((0.82, 0.26), (0.84, 0.83)),   // 2
            ((0.18, 0.26), (0.20, 0.86)),   // 3
            ((0.90, 0.11), (0.50, 0.70)),   // 4 ミドル
            ((0.10, 0.11), (0.26, 0.47)),   // 5 セーフティ
        ]
        for (from, to) in moves {
            pt(from.0, from.1, in: full).press(forDuration: 0.15, thenDragTo: pt(to.0, to.1, in: full),
                                               withVelocity: 600, thenHoldForDuration: 0.1)
            usleep(300_000)
        }
        sleep(1)
        save("04.png")
    }

    /// 画面の床の色（Theme.floor ≒ RGB 245,230,201）の範囲（pt）
    private func courtRect() -> CGRect? {
        let shot = XCUIScreen.main.screenshot()
        guard let cg = shot.image.cgImage else { return nil }
        let w = cg.width, h = cg.height
        var data = [UInt8](repeating: 0, count: w * h * 4)
        guard let ctx = CGContext(data: &data, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4,
                                  space: CGColorSpaceCreateDeviceRGB(),
                                  bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return nil }
        ctx.draw(cg, in: CGRect(x: 0, y: 0, width: w, height: h))
        var minX = w, minY = h, maxX = -1, maxY = -1
        for y in stride(from: 0, to: h, by: 2) {
            for x in stride(from: 0, to: w, by: 2) {
                let i = (y * w + x) * 4
                if abs(Int(data[i]) - 245) <= 6 && abs(Int(data[i + 1]) - 230) <= 6 && abs(Int(data[i + 2]) - 201) <= 6 {
                    minX = min(minX, x); maxX = max(maxX, x); minY = min(minY, y); maxY = max(maxY, y)
                }
            }
        }
        guard maxX > minX, maxY > minY else { return nil }
        let scale = CGFloat(w) / app.windows.firstMatch.frame.width
        let r = CGRect(x: CGFloat(minX) / scale, y: CGFloat(minY) / scale,
                       width: CGFloat(maxX - minX + 2) / scale, height: CGFloat(maxY - minY + 2) / scale)
        print("[StoreShots] court rect: \(r)")
        return r
    }

    private func saveScreenshot(_ data: Data, name: String) {
        let dir = ProcessInfo.processInfo.environment["SCREENSHOT_DIR"] ?? "/tmp/appstore_screenshots"
        let url = URL(fileURLWithPath: dir).appendingPathComponent(name)
        try? FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try? data.write(to: url)
    }
}
