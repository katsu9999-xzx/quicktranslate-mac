import Foundation
import Carbon
import AppKit

/// Carbon RegisterEventHotKey によるグローバルホットキー管理。
/// テキスト翻訳 / スクショ翻訳の 2 種類を独立して管理する。
final class HotkeyManager {

    enum HotkeyKind: UInt32 {
        case text       = 1
        case screenshot = 2
    }

    /// 各ホットキー押下時に呼ばれる
    var onTextHotkey: (() -> Void)?
    var onScreenshotHotkey: (() -> Void)?

    private var textRef: EventHotKeyRef?
    private var shotRef: EventHotKeyRef?
    private var eventHandlerRef: EventHandlerRef?

    init() {
        installEventHandler()
    }

    deinit {
        unregisterAll()
        if let h = eventHandlerRef { RemoveEventHandler(h) }
    }

    // MARK: - Public API

    /// 設定を読み込んで 2 つのホットキーを登録する
    /// - returns: 登録できなかった種類の配列（空 = 全成功）
    @discardableResult
    func reloadFromSettings(_ s: SettingsStore = .shared) -> [HotkeyKind] {
        var failed: [HotkeyKind] = []

        unregister(kind: .text)
        if !register(kind: .text, keyCode: s.textKeyCode, modifiers: s.textModifiers) {
            failed.append(.text)
        }

        unregister(kind: .screenshot)
        if !register(kind: .screenshot, keyCode: s.shotKeyCode, modifiers: s.shotModifiers) {
            failed.append(.screenshot)
        }

        return failed
    }

    /// 単一ホットキーの登録（既存があれば解除してから）
    @discardableResult
    func register(kind: HotkeyKind, keyCode: Int, modifiers: Int) -> Bool {
        unregister(kind: kind)

        let hotKeyID = EventHotKeyID(
            signature: OSType(0x51545254),  // 'QTRT' = QuickTRanslateT
            id: kind.rawValue
        )

        var ref: EventHotKeyRef?
        let status = RegisterEventHotKey(
            UInt32(keyCode),
            UInt32(modifiers),
            hotKeyID,
            GetApplicationEventTarget(),
            0,
            &ref
        )

        guard status == noErr, let ref else {
            NSLog("[HotkeyManager] RegisterEventHotKey failed (kind=\(kind), status=\(status))")
            return false
        }

        switch kind {
        case .text:       textRef = ref
        case .screenshot: shotRef = ref
        }
        return true
    }

    func unregister(kind: HotkeyKind) {
        switch kind {
        case .text:
            if let r = textRef { UnregisterEventHotKey(r); textRef = nil }
        case .screenshot:
            if let r = shotRef { UnregisterEventHotKey(r); shotRef = nil }
        }
    }

    func unregisterAll() {
        unregister(kind: .text)
        unregister(kind: .screenshot)
    }

    // MARK: - Event handler

    private func installEventHandler() {
        var spec = EventTypeSpec(eventClass: OSType(kEventClassKeyboard),
                                 eventKind: UInt32(kEventHotKeyPressed))

        let userData = Unmanaged.passUnretained(self).toOpaque()

        InstallEventHandler(
            GetApplicationEventTarget(),
            { _, eventRef, userData in
                guard let eventRef, let userData else { return noErr }
                let mgr = Unmanaged<HotkeyManager>.fromOpaque(userData).takeUnretainedValue()

                var hkID = EventHotKeyID()
                let st = GetEventParameter(
                    eventRef,
                    UInt32(kEventParamDirectObject),
                    UInt32(typeEventHotKeyID),
                    nil,
                    MemoryLayout<EventHotKeyID>.size,
                    nil,
                    &hkID
                )
                guard st == noErr else { return noErr }

                DispatchQueue.main.async {
                    switch hkID.id {
                    case HotkeyKind.text.rawValue:
                        mgr.onTextHotkey?()
                    case HotkeyKind.screenshot.rawValue:
                        mgr.onScreenshotHotkey?()
                    default:
                        break
                    }
                }
                return noErr
            },
            1,
            &spec,
            userData,
            &eventHandlerRef
        )
    }
}
