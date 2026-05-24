import AppKit
import SwiftUI

/// 翻訳結果ポップアップウィンドウのコントローラ。
/// マウスカーソル近くに表示し、Esc / クリック / 別ホットキー で閉じる。
final class PopupWindowController {

    static let shared = PopupWindowController()

    private var window: NSPanel?

    private init() {}

    /// ポップアップを表示。既に開いていれば閉じてから新規表示。
    func show(originalText: String, sourceLabel: String) {
        close()

        let view = TranslationPopupView(
            originalText: originalText,
            sourceLabel: sourceLabel,
            onClose: { [weak self] in self?.close() }
        )

        let hosting = NSHostingController(rootView: view)
        let panel = NSPanel(
            contentRect: NSRect(x: 0, y: 0, width: 420, height: 340),
            styleMask: [.borderless, .nonactivatingPanel, .fullSizeContentView],
            backing: .buffered,
            defer: false
        )
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = true
        panel.level = .floating
        panel.isMovableByWindowBackground = true
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary]
        panel.contentView = hosting.view
        panel.contentViewController = hosting

        // 位置: マウスカーソルの少し右下、画面外にはみ出さないように
        let mouse = NSEvent.mouseLocation
        let screenFrame = NSScreen.main?.visibleFrame ?? NSRect(x: 0, y: 0, width: 1440, height: 900)
        var x = mouse.x + 12
        var y = mouse.y - 340 - 12
        if x + 420 > screenFrame.maxX { x = screenFrame.maxX - 420 - 8 }
        if y < screenFrame.minY { y = mouse.y + 12 }
        if y + 340 > screenFrame.maxY { y = screenFrame.maxY - 340 - 8 }
        panel.setFrameOrigin(NSPoint(x: x, y: y))

        panel.orderFrontRegardless()
        self.window = panel
    }

    func close() {
        window?.orderOut(nil)
        window = nil
    }

    var isShowing: Bool {
        window != nil
    }
}
