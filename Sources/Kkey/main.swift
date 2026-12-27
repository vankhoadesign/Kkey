import AppKit
import ApplicationServices
import Carbon.HIToolbox

final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
    private let tap = KeyTap()
    private let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    private var frontName = ""
    private var settingsWindow: NSWindow?
    private enum IconState { case noPermission, blocked, vietnamese, english }
    private var iconState: IconState?

    func applicationDidFinishLaunching(_ notification: Notification) {
        let menu = NSMenu()
        menu.delegate = self
        item.menu = menu

        let workspace = NSWorkspace.shared.notificationCenter
        workspace.addObserver(self, selector: #selector(appChanged),
                              name: NSWorkspace.didActivateApplicationNotification, object: nil)
        workspace.addObserver(self, selector: #selector(checkPermission),
                              name: NSWorkspace.didWakeNotification, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(refreshIcon),
                                               name: Settings.didChange, object: nil)
        remember(NSWorkspace.shared.frontmostApplication)
        DistributedNotificationCenter.default().addObserver(
            self, selector: #selector(inputSourceChanged),
            name: NSNotification.Name(kTISNotifySelectedKeyboardInputSourceChanged as String),
            object: nil, suspensionBehavior: .deliverImmediately)
        inputSourceChanged()

        // Hỏi quyền Trợ năng một lần, sau đó theo dõi định kỳ.
        let prompt = kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String
        _ = AXIsProcessTrustedWithOptions([prompt: true] as CFDictionary)
        Timer.scheduledTimer(timeInterval: 2, target: self, selector: #selector(checkPermission),
                             userInfo: nil, repeats: true)
        NSApp.mainMenu = makeMainMenu()
        checkPermission()
        Updater.shared.checkIfDue()
    }

    /// App chạy nền không có thanh menu, nhưng vẫn cần menu này để ⌘C, ⌘V, ⌘W
    /// hoạt động trong cửa sổ Cài đặt.
    private func makeMainMenu() -> NSMenu {
        let edit = NSMenu(title: "Sửa")
        edit.addItem(withTitle: "Hoàn tác", action: Selector(("undo:")), keyEquivalent: "z")
        edit.addItem(withTitle: "Làm lại", action: Selector(("redo:")), keyEquivalent: "Z")
        edit.addItem(withTitle: "Cắt", action: #selector(NSText.cut(_:)), keyEquivalent: "x")
        edit.addItem(withTitle: "Sao chép", action: #selector(NSText.copy(_:)), keyEquivalent: "c")
        edit.addItem(withTitle: "Dán", action: #selector(NSText.paste(_:)), keyEquivalent: "v")
        edit.addItem(withTitle: "Chọn tất cả", action: #selector(NSText.selectAll(_:)), keyEquivalent: "a")
        edit.addItem(withTitle: "Đóng cửa sổ", action: #selector(NSWindow.performClose(_:)), keyEquivalent: "w")
        let item = NSMenuItem()
        item.submenu = edit
        let main = NSMenu()
        main.addItem(item)
        return main
    }

    /// Mất quyền mà vẫn giữ bộ bắt phím có thể làm đứng bàn phím, nên phải gỡ ngay.
    @objc private func checkPermission() {
        if !AXIsProcessTrusted() {
            tap.stop()
        } else if !tap.start() {
            tap.stop()
        } else {
            tap.ensureEnabled()
        }
        Updater.shared.checkIfDue()
        refreshIcon()
    }

    /// Kkey chỉ chạy trên bàn phím Latin. Nếu chạy chồng lên bộ gõ khác (kể cả bộ gõ
    /// tiếng Việt của macOS) thì hai bên cùng sửa chữ và làm mất ký tự.
    @objc private func inputSourceChanged() {
        guard let source = TISCopyCurrentKeyboardInputSource()?.takeRetainedValue() else { return }
        func string(_ key: CFString) -> String {
            guard let p = TISGetInputSourceProperty(source, key) else { return "" }
            return Unmanaged<CFString>.fromOpaque(p).takeUnretainedValue() as String
        }
        let isLayout = string(kTISPropertyInputSourceType) == (kTISTypeKeyboardLayout as String)
        let foreign = !isLayout || string(kTISPropertyInputSourceID).contains("Vietnamese")
        Settings.shared.update { $0.foreignInput = foreign }
    }

    @objc private func appChanged(_ note: Notification) {
        remember(note.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication)
    }

    private func remember(_ app: NSRunningApplication?) {
        guard let app, let id = app.bundleIdentifier, app != .current else { return }
        frontName = app.localizedName ?? id
        Settings.shared.update { $0.switchApp(to: id) }
    }

    @objc private func refreshIcon() {
        let active = Settings.shared.snapshot.active
        let state: IconState = !tap.isRunning ? .noPermission
            : active && IsSecureEventInputEnabled() ? .blocked
            : active ? .vietnamese : .english
        guard state != iconState else { return }
        iconState = state
        item.button?.title = state == .noPermission ? "⚠️" : ""
        switch state {
        case .noPermission: item.button?.image = nil
        case .blocked: item.button?.image = StatusIcon.blocked
        case .vietnamese, .english: item.button?.image = StatusIcon.image(vietnamese: state == .vietnamese)
        }
    }

    func applicationWillTerminate(_ notification: Notification) {
        Settings.shared.save()
    }

    @objc private func openSettings() {
        if settingsWindow == nil { settingsWindow = SettingsTabController.makeWindow() }
        NSApp.activate(ignoringOtherApps: true)
        settingsWindow?.makeKeyAndOrderFront(nil)
    }

    /// Mở Kkey lần nữa (từ Finder, Spotlight) thì hiện cửa sổ cài đặt.
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        openSettings()
        return false
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()
        let c = Settings.shared.snapshot

        func add(_ title: String, _ action: Selector?, on: Bool = false) {
            let i = NSMenuItem(title: title, action: action, keyEquivalent: "")
            i.target = self
            i.state = on ? .on : .off
            menu.addItem(i)
        }

        if !tap.isRunning {
            add("Chưa có quyền Trợ năng. Mở Cài đặt…", #selector(openAccessibility))
            menu.addItem(.separator())
        }
        if IsSecureEventInputEnabled() {
            add("macOS đang chặn bộ gõ (ô mật khẩu hoặc Secure Keyboard Entry)", nil)
            menu.addItem(.separator())
        }
        if c.foreignInput {
            add("Đang tạm ngưng: hãy chọn bàn phím ABC", nil)
            menu.addItem(.separator())
        }
        add("Gõ tiếng Việt (\(c.hotkey.label))", #selector(toggle), on: c.enabled)
        menu.addItem(.separator())
        add("Telex", #selector(useTelex), on: c.method == .telex)
        add("VNI", #selector(useVNI), on: c.method == .vni)
        add("Đặt dấu kiểu mới (hoà, thuý)", #selector(toggleModern), on: c.modernTone)
        menu.addItem(.separator())
        if !c.frontApp.isEmpty {
            add("Tắt tiếng Việt trong \(frontName)", #selector(toggleExcluded), on: c.excluded.contains(c.frontApp))
            add("Sửa lỗi gợi ý tự điền trong \(frontName)", #selector(toggleAutocompleteFix),
                on: c.fixesAutocomplete(c.frontApp))
        }
        menu.addItem(.separator())
        if case .available(let version, _) = Updater.shared.state {
            add("Có bản mới \(version). Tải về…", #selector(openUpdate))
        }
        add("Cài đặt…", #selector(openSettings))
        add("Thoát Kkey", #selector(quit))
    }

    @objc private func toggle() { Settings.shared.update { $0.enabled.toggle() } }
    @objc private func useTelex() { Settings.shared.update { $0.method = .telex } }
    @objc private func useVNI() { Settings.shared.update { $0.method = .vni } }
    @objc private func toggleModern() { Settings.shared.update { $0.modernTone.toggle() } }

    @objc private func toggleExcluded() {
        Settings.shared.update { c in
            if c.excluded.remove(c.frontApp) == nil { c.excluded.insert(c.frontApp) }
        }
    }

    @objc private func toggleAutocompleteFix() {
        Settings.shared.update { c in
            if c.autocompleteToggled.remove(c.frontApp) == nil { c.autocompleteToggled.insert(c.frontApp) }
        }
    }

    @objc private func openUpdate() {
        if case .available(_, let page) = Updater.shared.state { NSWorkspace.shared.open(page) }
    }

    @objc private func openAccessibility() { AppInfo.openAccessibilitySettings() }

    @objc private func quit() {
        tap.stop()
        NSApp.terminate(nil)
    }
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.accessory)
app.run()
