import AppKit
import SwiftUI

/// Cửa sổ cài đặt kiểu chuẩn macOS: các tab là icon trên thanh công cụ,
/// tiêu đề và chiều cao cửa sổ đổi theo tab đang chọn.
final class SettingsTabController: NSTabViewController {
    static let width: CGFloat = 640

    static func makeWindow() -> NSWindow {
        let controller = SettingsTabController()
        controller.tabStyle = .toolbar
        controller.addTabs()
        let window = NSWindow(contentViewController: controller)
        window.styleMask = [.titled, .closable, .miniaturizable]
        window.toolbarStyle = .preference
        window.isReleasedWhenClosed = false
        controller.fitWindow(animate: false)
        window.center()
        return window
    }

    private func addTabs() {
        let model = SettingsModel()
        add("Chung", "gearshape", height: 520, GeneralTab(model: model))
        add("Gõ tắt", "text.badge.plus", height: 420, MacroTab(model: model))
        add("Loại trừ", "nosign", height: 420, AppList.excluded(model))
        add("Gợi ý", "text.cursor", height: 420, AppList.autocomplete(model))
        add("Chuyển mã", "arrow.left.arrow.right", height: 460, ConvertTab())
        add("Thông tin", "info.circle", height: 530, AboutTab())
    }

    private func add(_ title: String, _ symbol: String, height: CGFloat, _ view: some View) {
        let size = NSSize(width: Self.width, height: height)
        let host = NSHostingController(rootView: view.frame(width: size.width, height: size.height))
        host.title = title
        host.preferredContentSize = size
        let item = NSTabViewItem(viewController: host)
        item.label = title
        item.image = NSImage(systemSymbolName: symbol, accessibilityDescription: title)
        addTabViewItem(item)
    }

    override func tabView(_ tabView: NSTabView, didSelect tabViewItem: NSTabViewItem?) {
        super.tabView(tabView, didSelect: tabViewItem)
        fitWindow(animate: view.window?.isVisible == true)
    }

    /// Giữ nguyên mép trên của cửa sổ khi đổi chiều cao.
    private func fitWindow(animate: Bool) {
        guard let window = view.window, tabViewItems.indices.contains(selectedTabViewItemIndex),
              let child = tabViewItems[selectedTabViewItemIndex].viewController else { return }
        window.title = child.title ?? "Kkey"
        var frame = window.frameRect(forContentRect: NSRect(origin: .zero, size: child.preferredContentSize))
        frame.origin = NSPoint(x: window.frame.minX, y: window.frame.maxY - frame.height)
        window.setFrame(frame, display: true, animate: animate)
    }
}
