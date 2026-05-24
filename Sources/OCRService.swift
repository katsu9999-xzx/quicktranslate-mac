import Foundation
import Vision
import CoreGraphics

/// Apple Vision framework による OCR。
/// 言語パック追加なしで日本語/英語等を認識できる（OS 標準機能）。
enum OCRService {

    enum OCRError: Error {
        case visionFailed(String)
        case noText
    }

    /// CGImage から文字を認識。複数行は改行で結合。
    /// - parameter image: 認識対象画像
    /// - parameter languages: 認識言語タグ（例: ["ja-JP", "en-US"]）
    static func recognize(
        image: CGImage,
        languages: [String] = SettingsStore.Default.ocrLanguages
    ) throws -> String {
        let request = VNRecognizeTextRequest()
        request.recognitionLevel = .accurate
        request.usesLanguageCorrection = true
        request.recognitionLanguages = languages

        let handler = VNImageRequestHandler(cgImage: image, options: [:])
        do {
            try handler.perform([request])
        } catch {
            throw OCRError.visionFailed(error.localizedDescription)
        }

        let observations = (request.results ?? [])
        let lines = observations.compactMap { $0.topCandidates(1).first?.string }
        let text = lines.joined(separator: "\n").trimmingCharacters(in: .whitespacesAndNewlines)

        guard !text.isEmpty else { throw OCRError.noText }
        return text
    }
}
