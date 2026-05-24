import Foundation
import AppKit
import Carbon

/// 選択中のテキストをクリップボード経由で取得するユーティリティ。
/// ユーザーのコピー履歴を壊さないため、事前にクリップボード内容を保存→翻訳後に復元する。
enum TextCapture {

    /// ⌘C を合成送出 → 短時間待機 → pasteboard 読取 → 元に戻す
    /// - returns: 取得できたテキスト（取れなかった場合は nil）
    static func captureSelectedText() -> String? {
        let pasteboard = NSPasteboard.general

        // 1. 既存内容を退避（複数タイプ対応）
        let savedItems: [NSPasteboardItem] = (pasteboard.pasteboardItems ?? []).map { item in
            let copy = NSPasteboardItem()
            for type in item.types {
                if let data = item.data(forType: type) {
                    copy.setData(data, forType: type)
                }
            }
            return copy
        }
        let savedChangeCount = pasteboard.changeCount

        // 2. ⌘C を合成
        synthesizeCmdC()

        // 3. 短時間待機 (180ms)。アプリ側がコピーする時間を確保
        Thread.sleep(forTimeInterval: 0.18)

        // 4. pasteboard が更新されたか確認 → テキスト取得
        var captured: String? = nil
        if pasteboard.changeCount != savedChangeCount {
            captured = pasteboard.string(forType: .string)
        }

        // 5. 元に戻す（取得有無に関わらず）
        pasteboard.clearContents()
        if !savedItems.isEmpty {
            pasteboard.writeObjects(savedItems)
        }

        // 空白だけは無効扱い
        if let s = captured?.trimmingCharacters(in: .whitespacesAndNewlines), !s.isEmpty {
            return s
        }
        return nil
    }

    /// CGEvent で ⌘C をキー押下/離す合成送出
    private static func synthesizeCmdC() {
        let src = CGEventSource(stateID: .combinedSessionState)

        let down = CGEvent(keyboardEventSource: src, virtualKey: CGKeyCode(kVK_ANSI_C), keyDown: true)
        down?.flags = .maskCommand
        down?.post(tap: .cgAnnotatedSessionEventTap)

        let up = CGEvent(keyboardEventSource: src, virtualKey: CGKeyCode(kVK_ANSI_C), keyDown: false)
        up?.flags = .maskCommand
        up?.post(tap: .cgAnnotatedSessionEventTap)
    }

    /// Accessibility 権限の確認＆プロンプト表示
    @discardableResult
    static func ensureAccessibilityPermission(prompt: Bool = true) -> Bool {
        let opts = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: prompt] as CFDictionary
        return AXIsProcessTrustedWithOptions(opts)
    }
}
