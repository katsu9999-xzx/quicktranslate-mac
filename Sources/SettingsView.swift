import SwiftUI
import AppKit
import Carbon

/// 設定ウィンドウ。テキスト翻訳・スクショ翻訳の 2 つのホットキーを記録で設定できる。
struct SettingsView: View {
    @ObservedObject private var settings = SettingsStore.shared
    var onSaved: (() -> Void)?

    @State private var recordingTarget: HotkeyManager.HotkeyKind? = nil
    @State private var keyMonitor: Any? = nil
    @State private var errorMessage: String? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            Text("QuickTranslate 設定")
                .font(.title2.weight(.semibold))

            // テキスト翻訳ホットキー
            hotkeyRow(
                title: "テキスト翻訳",
                description: "選択中のテキストを翻訳",
                kind: .text,
                current: SettingsStore.displayString(
                    keyCode: settings.textKeyCode,
                    modifiers: settings.textModifiers
                )
            )

            Divider()

            // スクショ翻訳ホットキー
            hotkeyRow(
                title: "スクショ翻訳",
                description: "範囲選択 → OCR → 翻訳",
                kind: .screenshot,
                current: SettingsStore.displayString(
                    keyCode: settings.shotKeyCode,
                    modifiers: settings.shotModifiers
                )
            )

            Divider()

            // OCR 言語
            VStack(alignment: .leading, spacing: 6) {
                Text("OCR 言語")
                    .font(.headline)
                Text(settings.ocrLanguages.joined(separator: ", "))
                    .font(.system(.body, design: .monospaced))
                    .padding(8)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color(NSColor.controlBackgroundColor))
                    .clipShape(RoundedRectangle(cornerRadius: 6))
                Text("Apple Vision framework が自動判定します。言語パックの追加 DL は不要です。")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            if let err = errorMessage {
                Text("⚠️ \(err)")
                    .font(.caption)
                    .foregroundStyle(.red)
            }

            HStack {
                Spacer()
                Button("閉じる") {
                    NSApp.keyWindow?.close()
                }
                .keyboardShortcut(.cancelAction)
            }
        }
        .padding(20)
        .frame(width: 480)
        .onDisappear {
            stopRecording()
            onSaved?()
        }
    }

    // MARK: - Components

    @ViewBuilder
    private func hotkeyRow(title: String, description: String,
                           kind: HotkeyManager.HotkeyKind, current: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title).font(.headline)
            Text(description).font(.caption).foregroundStyle(.secondary)
            HStack(spacing: 10) {
                Text(recordingTarget == kind ? "（キーを押してください…Esc でキャンセル）" : current)
                    .font(.system(.body, design: .monospaced))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .frame(minWidth: 220, alignment: .leading)
                    .background(
                        RoundedRectangle(cornerRadius: 6)
                            .fill(recordingTarget == kind ? Color.accentColor.opacity(0.15)
                                                          : Color(NSColor.controlBackgroundColor))
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 6)
                            .strokeBorder(recordingTarget == kind ? Color.accentColor : .clear,
                                          lineWidth: 1)
                    )

                if recordingTarget == kind {
                    Button("キャンセル") { stopRecording() }
                } else {
                    Button("キーを記録") { startRecording(kind: kind) }
                    Button("デフォルト") {
                        switch kind {
                        case .text:       settings.resetTextHotkeyToDefault()
                        case .screenshot: settings.resetShotHotkeyToDefault()
                        }
                        errorMessage = nil
                    }
                }
            }
        }
    }

    // MARK: - Hotkey recording

    private func startRecording(kind: HotkeyManager.HotkeyKind) {
        stopRecording()
        recordingTarget = kind
        errorMessage = nil

        keyMonitor = NSEvent.addLocalMonitorForEvents(matching: [.keyDown]) { event in
            if event.keyCode == kVK_Escape {
                self.stopRecording()
                return nil
            }

            let mods = SettingsStore.carbonModifiers(from: event)
            // 修飾キー必須（最低 Ctrl/Option/Cmd のいずれか）
            let requiredMask = Int(controlKey | optionKey | cmdKey)
            guard mods & requiredMask != 0 else {
                self.errorMessage = "Ctrl / Option / Command のいずれかを含めてください"
                return nil
            }

            let kc = Int(event.keyCode)

            switch kind {
            case .text:
                self.settings.textKeyCode = kc
                self.settings.textModifiers = mods
            case .screenshot:
                self.settings.shotKeyCode = kc
                self.settings.shotModifiers = mods
            }
            self.stopRecording()
            return nil
        }
    }

    private func stopRecording() {
        if let m = keyMonitor {
            NSEvent.removeMonitor(m)
            keyMonitor = nil
        }
        recordingTarget = nil
    }
}
