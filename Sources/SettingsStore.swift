import Foundation
import AppKit
import Carbon

/// アプリ設定の永続化 (UserDefaults)。
/// テキスト翻訳・スクショ翻訳の 2 種類のホットキーを保持する。
final class SettingsStore: ObservableObject {
    static let shared = SettingsStore()

    private let defaults = UserDefaults.standard

    // UserDefaults キー名（後方互換のため絶対に変えない）
    private enum Key {
        static let textKeyCode      = "textHotkey.keyCode"
        static let textModifiers    = "textHotkey.modifiers"
        static let shotKeyCode      = "screenshotHotkey.keyCode"
        static let shotModifiers    = "screenshotHotkey.modifiers"
        static let ocrLanguages     = "ocr.languages"
    }

    // デフォルト値
    enum Default {
        /// テキスト翻訳: ⌃T (Control + T)
        static let textKeyCode: Int       = kVK_ANSI_T
        static let textModifiers: Int     = Int(controlKey)
        /// スクショ翻訳: ⌃⇧T (Control + Shift + T)
        static let shotKeyCode: Int       = kVK_ANSI_T
        static let shotModifiers: Int     = Int(controlKey | shiftKey)
        /// OCR 言語（複数指定可。Vision が自動判定）
        static let ocrLanguages: [String] = ["ja-JP", "en-US"]
    }

    @Published var textKeyCode: Int {
        didSet { defaults.set(textKeyCode, forKey: Key.textKeyCode) }
    }
    @Published var textModifiers: Int {
        didSet { defaults.set(textModifiers, forKey: Key.textModifiers) }
    }
    @Published var shotKeyCode: Int {
        didSet { defaults.set(shotKeyCode, forKey: Key.shotKeyCode) }
    }
    @Published var shotModifiers: Int {
        didSet { defaults.set(shotModifiers, forKey: Key.shotModifiers) }
    }
    @Published var ocrLanguages: [String] {
        didSet { defaults.set(ocrLanguages, forKey: Key.ocrLanguages) }
    }

    private init() {
        // 既存値がなければデフォルトを採用
        if defaults.object(forKey: Key.textKeyCode) == nil {
            defaults.set(Default.textKeyCode, forKey: Key.textKeyCode)
        }
        if defaults.object(forKey: Key.textModifiers) == nil {
            defaults.set(Default.textModifiers, forKey: Key.textModifiers)
        }
        if defaults.object(forKey: Key.shotKeyCode) == nil {
            defaults.set(Default.shotKeyCode, forKey: Key.shotKeyCode)
        }
        if defaults.object(forKey: Key.shotModifiers) == nil {
            defaults.set(Default.shotModifiers, forKey: Key.shotModifiers)
        }
        if defaults.object(forKey: Key.ocrLanguages) == nil {
            defaults.set(Default.ocrLanguages, forKey: Key.ocrLanguages)
        }

        self.textKeyCode    = defaults.integer(forKey: Key.textKeyCode)
        self.textModifiers  = defaults.integer(forKey: Key.textModifiers)
        self.shotKeyCode    = defaults.integer(forKey: Key.shotKeyCode)
        self.shotModifiers  = defaults.integer(forKey: Key.shotModifiers)
        self.ocrLanguages   = (defaults.array(forKey: Key.ocrLanguages) as? [String]) ?? Default.ocrLanguages
    }

    func resetTextHotkeyToDefault() {
        textKeyCode = Default.textKeyCode
        textModifiers = Default.textModifiers
    }

    func resetShotHotkeyToDefault() {
        shotKeyCode = Default.shotKeyCode
        shotModifiers = Default.shotModifiers
    }

    // MARK: - Display helpers

    /// (keyCode, modifiers) → "⌃T" / "⌃⇧T" などの表示文字列
    static func displayString(keyCode: Int, modifiers: Int) -> String {
        var parts = ""
        if modifiers & Int(controlKey) != 0 { parts += "⌃" }
        if modifiers & Int(optionKey)  != 0 { parts += "⌥" }
        if modifiers & Int(shiftKey)   != 0 { parts += "⇧" }
        if modifiers & Int(cmdKey)     != 0 { parts += "⌘" }
        parts += keyName(for: keyCode)
        return parts
    }

    /// 主要な keyCode → 表示名
    static func keyName(for keyCode: Int) -> String {
        switch keyCode {
        case kVK_ANSI_A: return "A"
        case kVK_ANSI_B: return "B"
        case kVK_ANSI_C: return "C"
        case kVK_ANSI_D: return "D"
        case kVK_ANSI_E: return "E"
        case kVK_ANSI_F: return "F"
        case kVK_ANSI_G: return "G"
        case kVK_ANSI_H: return "H"
        case kVK_ANSI_I: return "I"
        case kVK_ANSI_J: return "J"
        case kVK_ANSI_K: return "K"
        case kVK_ANSI_L: return "L"
        case kVK_ANSI_M: return "M"
        case kVK_ANSI_N: return "N"
        case kVK_ANSI_O: return "O"
        case kVK_ANSI_P: return "P"
        case kVK_ANSI_Q: return "Q"
        case kVK_ANSI_R: return "R"
        case kVK_ANSI_S: return "S"
        case kVK_ANSI_T: return "T"
        case kVK_ANSI_U: return "U"
        case kVK_ANSI_V: return "V"
        case kVK_ANSI_W: return "W"
        case kVK_ANSI_X: return "X"
        case kVK_ANSI_Y: return "Y"
        case kVK_ANSI_Z: return "Z"
        case kVK_ANSI_0: return "0"
        case kVK_ANSI_1: return "1"
        case kVK_ANSI_2: return "2"
        case kVK_ANSI_3: return "3"
        case kVK_ANSI_4: return "4"
        case kVK_ANSI_5: return "5"
        case kVK_ANSI_6: return "6"
        case kVK_ANSI_7: return "7"
        case kVK_ANSI_8: return "8"
        case kVK_ANSI_9: return "9"
        case kVK_Space:   return "Space"
        case kVK_Return:  return "↩︎"
        case kVK_Tab:     return "⇥"
        case kVK_Escape:  return "⎋"
        case kVK_F1:  return "F1"
        case kVK_F2:  return "F2"
        case kVK_F3:  return "F3"
        case kVK_F4:  return "F4"
        case kVK_F5:  return "F5"
        case kVK_F6:  return "F6"
        case kVK_F7:  return "F7"
        case kVK_F8:  return "F8"
        case kVK_F9:  return "F9"
        case kVK_F10: return "F10"
        case kVK_F11: return "F11"
        case kVK_F12: return "F12"
        default: return "Key(\(keyCode))"
        }
    }

    /// NSEvent.modifierFlags → Carbon の modifier ビット
    static func carbonModifiers(from event: NSEvent) -> Int {
        var m = 0
        let f = event.modifierFlags
        if f.contains(.control)  { m |= Int(controlKey) }
        if f.contains(.option)   { m |= Int(optionKey)  }
        if f.contains(.shift)    { m |= Int(shiftKey)   }
        if f.contains(.command)  { m |= Int(cmdKey)     }
        return m
    }
}
