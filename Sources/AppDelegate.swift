import AppKit
import SwiftUI

/// AppDelegate: ホットキー登録、ポップアップ表示、設定ウィンドウ、権限管理。
final class AppDelegate: NSObject, NSApplicationDelegate {
    private let hotkey = HotkeyManager()
    private var settingsWindow: NSWindow?

    func applicationDidFinishLaunching(_ notification: Notification) {
        // Dock 非表示は Info.plist の LSUIElement=true でも済むが念のため
        NSApp.setActivationPolicy(.accessory)

        // 初回起動時に Accessibility 権限の要求（テキスト翻訳に必須）
        TextCapture.ensureAccessibilityPermission(prompt: true)

        // ホットキー登録
        hotkey.onTextHotkey = { [weak self] in self?.triggerTextTranslation() }
        hotkey.onScreenshotHotkey = { [weak self] in self?.triggerScreenshotTranslation() }
        let failed = hotkey.reloadFromSettings()
        if !failed.isEmpty {
            NSLog("[AppDelegate] hotkey registration failed: \(failed)")
        }
    }

    // MARK: - Triggers (called from MenuBar & hotkeys)

    func triggerTextTranslation() {
        // 既にポップアップ表示中なら閉じてからやり直す
        if PopupWindowController.shared.isShowing {
            PopupWindowController.shared.close()
        }

        // ⌘C 合成のため少し遅延（修飾キーが押下中の場合のリリース待ち）
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.10) {
            guard let text = TextCapture.captureSelectedText() else {
                self.showErrorPopup(
                    title: "選択テキスト",
                    body: "テキストが取得できませんでした。\n• テキストが選択されているか確認してください\n• Accessibility 権限が許可されているか確認してください（メニューバー → Accessibility 設定を開く）"
                )
                return
            }
            PopupWindowController.shared.show(originalText: text, sourceLabel: "選択テキスト")
        }
    }

    func triggerScreenshotTranslation() {
        if PopupWindowController.shared.isShowing {
            PopupWindowController.shared.close()
        }

        // screencapture プロセスはメインスレッドで同期実行（OS が範囲選択 UI を出す）
        DispatchQueue.main.async {
            do {
                let cgImage = try ScreenshotCapture.captureInteractive()
                DispatchQueue.global(qos: .userInitiated).async {
                    do {
                        let text = try OCRService.recognize(image: cgImage)
                        DispatchQueue.main.async {
                            PopupWindowController.shared.show(originalText: text, sourceLabel: "スクショ OCR")
                        }
                    } catch OCRService.OCRError.noText {
                        DispatchQueue.main.async {
                            self.showErrorPopup(
                                title: "スクショ OCR",
                                body: "文字が認識できませんでした。\n選択範囲に文字が含まれているか確認してください。"
                            )
                        }
                    } catch {
                        DispatchQueue.main.async {
                            self.showErrorPopup(title: "スクショ OCR", body: "OCR に失敗しました: \(error.localizedDescription)")
                        }
                    }
                }
            } catch ScreenshotCapture.CaptureError.userCancelled {
                // ユーザーキャンセル → 何もしない
                return
            } catch {
                self.showErrorPopup(title: "スクショ翻訳", body: "範囲選択に失敗しました: \(error.localizedDescription)")
            }
        }
    }

    // MARK: - Settings window

    func openSettings() {
        if let w = settingsWindow {
            w.makeKeyAndOrderFront(nil)
            NSApp.activate(ignoringOtherApps: true)
            return
        }

        let view = SettingsView { [weak self] in
            // 設定保存時にホットキー再登録
            let failed = self?.hotkey.reloadFromSettings() ?? []
            if !failed.isEmpty {
                let alert = NSAlert()
                alert.messageText = "ホットキー登録に失敗しました"
                alert.informativeText = "別のキーが既に他のアプリで登録されている可能性があります。別の組み合わせを試してください。"
                alert.alertStyle = .warning
                alert.runModal()
            }
            self?.settingsWindow = nil
        }
        let hosting = NSHostingController(rootView: view)

        let window = NSWindow(contentViewController: hosting)
        window.title = "QuickTranslate 設定"
        window.styleMask = [.titled, .closable]
        window.setContentSize(NSSize(width: 480, height: 480))
        window.center()
        window.isReleasedWhenClosed = false

        self.settingsWindow = window
        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    // MARK: - Misc

    func openAccessibilitySettings() {
        let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")!
        NSWorkspace.shared.open(url)
    }

    private func showErrorPopup(title: String, body: String) {
        let alert = NSAlert()
        alert.messageText = title
        alert.informativeText = body
        alert.alertStyle = .informational
        alert.runModal()
    }
}
