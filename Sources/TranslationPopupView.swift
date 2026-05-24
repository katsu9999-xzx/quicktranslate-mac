import SwiftUI
import Translation

/// 翻訳結果ポップアップの中身。
/// Apple 純正 Translation framework の `.translationTask` を使用。
struct TranslationPopupView: View {
    let originalText: String
    let sourceLabel: String   // "選択テキスト" or "スクショ OCR"
    var onClose: () -> Void

    @State private var translatedText: String = ""
    @State private var isTranslating: Bool = true
    @State private var configuration: TranslationSession.Configuration? = nil
    @State private var errorMessage: String? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(sourceLabel)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Spacer()
                Button(action: onClose) {
                    Image(systemName: "xmark")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
                .keyboardShortcut(.escape, modifiers: [])
            }

            // 原文 (折りたたみ風に小さく)
            ScrollView {
                Text(originalText)
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
                    .textSelection(.enabled)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .frame(maxHeight: 80)

            Divider()

            // 訳文 (メイン)
            ScrollView {
                if let err = errorMessage {
                    Text("⚠️ \(err)")
                        .font(.system(size: 13))
                        .foregroundStyle(.red)
                        .textSelection(.enabled)
                        .frame(maxWidth: .infinity, alignment: .leading)
                } else if isTranslating {
                    HStack(spacing: 8) {
                        ProgressView().controlSize(.small)
                        Text("翻訳中…")
                            .font(.system(size: 13))
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                } else {
                    Text(translatedText)
                        .font(.system(size: 15, weight: .semibold))
                        .textSelection(.enabled)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
            .frame(maxHeight: 200)

            HStack {
                Button {
                    NSPasteboard.general.clearContents()
                    NSPasteboard.general.setString(translatedText, forType: .string)
                } label: {
                    Label("訳文をコピー", systemImage: "doc.on.doc")
                        .font(.system(size: 11))
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
                .disabled(translatedText.isEmpty)

                Spacer()

                Text("Esc で閉じる")
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
            }
        }
        .padding(14)
        .frame(width: 420)
        .background(.thickMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .strokeBorder(.separator, lineWidth: 0.5)
        )
        .task {
            // 自動検出 → 日本語に翻訳
            configuration = TranslationSession.Configuration(
                source: nil,
                target: Locale.Language(identifier: "ja")
            )
        }
        .translationTask(configuration) { session in
            do {
                let response = try await session.translate(originalText)
                await MainActor.run {
                    self.translatedText = response.targetText
                    self.isTranslating = false
                }
            } catch {
                await MainActor.run {
                    self.errorMessage = "翻訳に失敗しました: \(error.localizedDescription)\n（言語パック未DLの場合: システム設定 → 一般 → 言語と地域 → 翻訳言語）"
                    self.isTranslating = false
                }
            }
        }
    }
}
