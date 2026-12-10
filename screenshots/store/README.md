# Basketball Tactix Board ストア用スクリーンショット（claude/touch-and-look のビルド）

- iphone/：iPhone 17 Pro Max シミュレータ（iOS 27.2）1320 × 2868 縦
- ipad/：iPad Pro 13-inch (M5) シミュレータ（iOS 27.2）2064 × 2752 縦
- どちらも言語・地域は日本語（ja / ja_JP）。文字入れなし、撮ったままの画像
- 撮影：UI テスト `BasketballPlayboardUITests/ScreenshotTests.testStoreShots`（実際のタップ・ドラッグで場面を作り、XCUIScreen で保存）
- ステータスバー：simctl status_bar override（9:41・電波／Wi-Fi 満タン・電池 100%）を設定済み。ただしアプリが Info.plist の
  UIStatusBarHidden = YES でステータスバーを隠しているため、画像には写りません
- 広告・デバッグ表示：アプリに広告はなく、デバッグ表示も出ていません

| ファイル | 場面 |
| --- | --- |
| 01.png | ハーフコート 5 対 5。パス（点線）・カット（赤）・ドリブル（波線）・スクリーン（青）の線を描いた画面 |
| 02.png | ハーフコート初期配置。ボールは 1 番が持っている |
| 03.png | 描画モード。線の種類（パスを選択中）と色のツールが見えている画面 |
| 04.png | オールコート。スローインに対する 2-2-1 プレスの配置（最後に動かした 5 番は選択中のオレンジ枠） |

iPhone の 03.png は、色ボタンの緑・オレンジが横スクロールの先にあり一部だけ見えています（実際の画面どおり）。
