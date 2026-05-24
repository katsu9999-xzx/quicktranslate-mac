import SwiftUI
import AppKit

@main
struct QuickTranslateApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    @ObservedObject private var settings = SettingsStore.shared

    var body: some Scene {
        MenuBarExtra {
            Button("いま翻訳する (\(SettingsStore.displayString(keyCode: settings.textKeyCode, modifiers: settings.textModifiers)))") {
                appDelegate.triggerTextTranslation()
            }
            Button("スクショ翻訳 (\(SettingsStore.displayString(keyCode: settings.shotKeyCode, modifiers: settings.shotModifiers)))") {
                appDelegate.triggerScreenshotTranslation()
            }

            Divider()

            Button("ショートカット設定…") {
                appDelegate.openSettings()
            }
            Button("Accessibility 設定を開く") {
                appDelegate.openAccessibilitySettings()
            }

            Divider()

            Button("QuickTranslate について") {
                showAboutDialog()
            }
            Button("QuickTranslate を終了") {
                NSApp.terminate(nil)
            }
        } label: {
            Image(systemName: "bubble.left.and.text.bubble.right")
        }
    }

    private func showAboutDialog() {
        let alert = NSAlert()
        alert.messageText = "QuickTranslate"
        alert.informativeText = """
        v1.2.0

        選択中のテキスト・画面範囲を Apple 純正 Translation で日本語訳する常駐アプリ。

        • テキスト翻訳: 選択 → ⌃T
        • スクショ翻訳: ⌃⇧T → 範囲選択 → OCR → 翻訳

        オフライン動作・無料・依存ゼロ。

        Source: github.com/katsu9999-xzx/quicktranslate-mac
        """
        alert.alertStyle = .informational
        alert.runModal()
    }
}
