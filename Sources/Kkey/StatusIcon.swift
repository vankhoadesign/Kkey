import AppKit

/// Icon trên menu bar: ô vuông bo góc đục chữ VI, hoặc viền với chữ EN.
/// Là ảnh template nên tự đổi màu theo nền sáng/tối.
enum StatusIcon {
    static var blocked: NSImage? {
        NSImage(systemSymbolName: "lock.fill", accessibilityDescription: "macOS đang chặn bộ gõ")
    }

    static func image(vietnamese: Bool) -> NSImage {
        let size = NSSize(width: 22, height: 16)
        let image = NSImage(size: size, flipped: false) { rect in
            let box = NSBezierPath(roundedRect: rect.insetBy(dx: 0.75, dy: 0.75), xRadius: 4, yRadius: 4)
            NSColor.black.set()
            if vietnamese { box.fill() } else { box.lineWidth = 1.5; box.stroke() }

            let text = NSAttributedString(string: vietnamese ? "VI" : "EN", attributes: [
                .font: NSFont.systemFont(ofSize: 9.5, weight: .heavy),
                .foregroundColor: NSColor.black,
            ])
            let s = text.size()
            if vietnamese { NSGraphicsContext.current?.compositingOperation = .destinationOut }
            text.draw(at: NSPoint(x: (rect.width - s.width) / 2, y: (rect.height - s.height) / 2))
            return true
        }
        image.isTemplate = true
        image.accessibilityDescription = vietnamese ? "Đang gõ tiếng Việt" : "Đang gõ tiếng Anh"
        return image
    }
}
