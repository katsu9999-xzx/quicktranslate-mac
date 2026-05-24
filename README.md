# QuickTranslate (macOS)

> 選択中のテキスト・画面範囲をホットキー一発で日本語訳する常駐アプリ。**Apple 純正 Translation + Vision** で完結。オフライン動作・無料・依存ゼロ。

| 機能 | デフォルトホットキー | 説明 |
|---|---|---|
| **テキスト翻訳** | `⌃T` (Control + T) | 任意のアプリで文字を選択 → 押下 → 日本語訳ポップアップ |
| **スクショ翻訳** | `⌃⇧T` (Control + Shift + T) | 押下 → ドラッグで範囲選択 → OCR → 翻訳 |

両ホットキーともメニューバーの 💬 アイコン → 「ショートカット設定…」から自由に変更できます（UserDefaults に永続化）。

---

## ダウンロード（一般ユーザー向け）

1. [Releases](https://github.com/katsu9999-xzx/quicktranslate-mac/releases) から **`QuickTranslate-v1.2.0.zip`** をダウンロード
2. ZIP を解凍
3. **`install.command`** をダブルクリック（管理者パスワードを求められます）
4. 「インストールが完了しました」ダイアログが出れば完了
5. 初回 `⌃T` 押下時に Accessibility 権限ダイアログが出るので **「許可」** をクリック

メニューバー右上に 💬 アイコンが出れば常駐成功。Launchpad / Spotlight からも「QuickTranslate」で起動できます。

### システム要件

- macOS 15.0 以上（Translation framework 要件）
- Apple Silicon (M1 以降)
- 翻訳言語パック（初回 `⌃T` 時に macOS が自動 DL 要求）

---

## 使い方

### テキスト翻訳

1. 任意のアプリ（ブラウザ・PDF・Slack・ターミナル等）でテキストを選択
2. **`⌃T`** を押す
3. マウスカーソル付近に「原文 / 訳文」ポップアップ
4. `Esc` または右上の × で閉じる、`訳文をコピー` ボタンでクリップボードへ

### スクショ翻訳

1. **`⌃⇧T`** を押す
2. macOS 標準の範囲選択 UI（十字カーソル）が出る → ドラッグで範囲選択
3. キャンセルは `Esc`
4. OCR → 翻訳 → ポップアップ

#### スクショ翻訳が便利な場面

- 画像内の文字・PDF のスキャン部分・ゲーム画面・YouTube サムネ
- Web の `user-select: none` で選択不可な文字
- スクリーンショット中の文字

---

## 開発者向け（ソースからビルド）

```bash
git clone https://github.com/katsu9999-xzx/quicktranslate-mac.git
cd quicktranslate-mac
./build.sh           # build/QuickTranslate.app を生成
./install.sh         # /Applications/ に配置 + LaunchAgent 登録
```

### 環境要件

- macOS 15+
- Xcode 16+ (Swift 6 同梱)

### ファイル構成

```
Sources/
├── main.swift                    @main / SwiftUI App / MenuBarExtra
├── AppDelegate.swift             ホットキー / ポップアップ / 設定の統合管理
├── HotkeyManager.swift           Carbon RegisterEventHotKey（2ホットキー対応）
├── SettingsStore.swift           UserDefaults 永続化
├── SettingsView.swift            設定ウィンドウ（キー記録 UI）
├── TextCapture.swift             ⌘C 合成送出 + クリップボード退避/復元
├── ScreenshotCapture.swift       screencapture -i ラッパ
├── OCRService.swift              Vision framework ラッパ
├── PopupWindowController.swift   フローティング NSPanel
└── TranslationPopupView.swift    Apple Translation framework + SwiftUI
Resources/
└── Info.plist                    LSUIElement=true 等
build.sh / install.sh / install.command / uninstall.sh / reset-permissions.sh
```

---

## トラブル対処

| 症状 | 対処 |
|---|---|
| `⌃T` を押しても無反応 / 「Accessibility 権限が必要です」が消えない | 再ビルドで ad-hoc 署名ハッシュが変わると TCC が旧バイナリのまま無効化される。`./reset-permissions.sh` を実行 → System Settings の Accessibility 一覧から古い QuickTranslate を「-」削除 → `⌃T` で再プロンプト → 許可 |
| ホットキーが他アプリと衝突 | メニューバー 💬 → 「ショートカット設定…」→ 該当ホットキーで「キーを記録」→ 別キー押下 → 適用 |
| 翻訳結果が空 / エラー | 言語パック未 DL。`System Settings → 一般 → 言語と地域 → 翻訳言語` で事前 DL |
| OCR が文字を拾わない | 範囲を狭めて再試行 / 拡大して再試行 / `recognition_languages` を増やす（`SettingsStore.swift`） |
| スクショ翻訳の範囲選択 UI が出ない | `/usr/sbin/screencapture` の権限（macOS 15+ では「画面録画」権限ではなく「スクリーンキャプチャ」相当）を確認 |
| プロセスが落ちて再起動しない | `launchctl kickstart -k gui/$(id -u)/com.my-home.quicktranslate` で強制再起動 |
| Gatekeeper で起動拒否 | `xattr -dr com.apple.quarantine /Applications/QuickTranslate.app` |

### 状態確認コマンド

```bash
launchctl list | grep quicktranslate    # 常駐確認 (PID と Label 表示)
pgrep -lf QuickTranslate                 # プロセス存在確認
tail -f /tmp/quicktranslate.err.log      # エラーログ
tail -f /tmp/quicktranslate.log          # stdout
```

### アンインストール

```bash
./uninstall.sh
```

または手動で:
```bash
launchctl bootout "gui/$(id -u)/com.my-home.quicktranslate"
sudo rm -rf /Applications/QuickTranslate.app
rm -f ~/Library/LaunchAgents/com.my-home.quicktranslate.plist
```

---

## 設計上の特徴

| 項目 | 実装 | 備考 |
|---|---|---|
| 翻訳エンジン | Apple **Translation framework** | API キー不要・公式・オフライン可 |
| OCR エンジン | Apple **Vision framework** | OS 標準・言語パック追加 DL 不要 |
| ホットキー | Carbon **`RegisterEventHotKey`** | キーを消費するので他アプリへの誤伝達なし。Accessibility 権限不要（テキスト翻訳の ⌘C 合成のみ Accessibility 必要） |
| テキスト取得 | クリップボード退避 → ⌘C 合成 → 180ms 待機 → 読取 → 復元 | ユーザーのコピー履歴を壊さない |
| 範囲選択 | `/usr/sbin/screencapture -i` | macOS 標準 UI / マルチモニタ・Retina 自動対応 |
| 常駐 | LaunchAgent (`KeepAlive=true`) | ログイン時自動起動 + クラッシュ自動復帰 |
| Dock 非表示 | `Info.plist` の `LSUIElement=true` | メニューバーのみ |
| 署名 | ad-hoc (`codesign --sign -`) | 開発者証明書なしで Accessibility / Translation の権限付与可能 |

---

## ライセンス

[MIT](LICENSE)

## 関連

- Windows 版: [katsu9999-xzx/quick-translate](https://github.com/katsu9999-xzx/quick-translate) (Python + winocr + Google 翻訳)
