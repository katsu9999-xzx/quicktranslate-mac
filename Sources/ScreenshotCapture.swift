import Foundation
import AppKit
import CoreGraphics

/// macOS 標準の `screencapture -i` を呼び出して、ユーザーに範囲選択させ
/// PNG ファイルとして取得するユーティリティ。
/// マルチモニタ・Retina スケール対応は OS 側に委譲される。
enum ScreenshotCapture {

    enum CaptureError: Error {
        case userCancelled
        case captureFailed(String)
        case fileNotFound
        case decodingFailed
    }

    /// 範囲選択 → CGImage 返却。キャンセル時は userCancelled をスロー。
    /// メインスレッドから呼ぶこと（screencapture プロセスを同期待機する）。
    static func captureInteractive() throws -> CGImage {
        let tmpPath = NSTemporaryDirectory().appending("qt-shot-\(UUID().uuidString).png")
        let tmpURL = URL(fileURLWithPath: tmpPath)
        defer { try? FileManager.default.removeItem(at: tmpURL) }

        let proc = Process()
        proc.executableURL = URL(fileURLWithPath: "/usr/sbin/screencapture")
        // -i: interactive (drag to select / Esc to cancel)
        // -x: no shutter sound
        // -t png: format
        // -o: don't include window shadow (when window capture is used)
        proc.arguments = ["-i", "-x", "-t", "png", "-o", tmpPath]

        do {
            try proc.run()
            proc.waitUntilExit()
        } catch {
            throw CaptureError.captureFailed("screencapture launch failed: \(error.localizedDescription)")
        }

        // ユーザーがキャンセルした場合は exit 0 でファイルが作られない
        guard FileManager.default.fileExists(atPath: tmpPath) else {
            throw CaptureError.userCancelled
        }

        let attrs = try? FileManager.default.attributesOfItem(atPath: tmpPath)
        if let size = attrs?[.size] as? NSNumber, size.intValue == 0 {
            throw CaptureError.userCancelled
        }

        guard let dataProvider = CGDataProvider(filename: tmpPath) else {
            throw CaptureError.decodingFailed
        }
        guard let cgImage = CGImage(
            pngDataProviderSource: dataProvider,
            decode: nil,
            shouldInterpolate: true,
            intent: .defaultIntent
        ) else {
            throw CaptureError.decodingFailed
        }

        return cgImage
    }
}
