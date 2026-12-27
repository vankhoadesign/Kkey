import Foundation
import KkeyCore

/// Cách bỏ phần gợi ý đang bôi đen trước khi xoá chữ.
enum AutocompleteFix {
    case none
    /// Gõ một ký tự tạm đè lên gợi ý rồi xoá nó.
    case placeholder
    /// Bấm xoá xuôi (⌦). Dành cho Spotlight, nơi gợi ý hiện lại sau mọi ký tự mới, kể cả
    /// ký tự tạm. Con trỏ ở cuối thì vô hại, ở giữa chữ mà không có gợi ý thì mất một ký tự.
    case forwardDelete
}

/// Cấu hình dùng chung giữa luồng giao diện và luồng bắt phím.
struct Config {
    var enabled = true
    var spellCheck = true
    var hotkey = Hotkey.standard
    /// Đang ghi phím chuyển mới trong Cài đặt (không lưu).
    var recordingHotkey = false
    /// Nhớ Việt/Anh riêng cho từng app.
    var smartSwitch = true
    var appStates: [String: Bool] = [:]
    var method = InputMethod.telex
    var modernTone = false
    var excluded: Set<String> = []
    var frontApp = ""
    var macrosEnabled = true
    var macros: [String: String] = [:]
    /// Các app người dùng đã đổi cách sửa lỗi gợi ý tự điền so với mặc định.
    var autocompleteToggled: Set<String> = []

    /// Trình duyệt và Excel bôi đen phần gợi ý, khiến phím xoá đầu tiên chỉ xoá gợi ý.
    static let autocompleteApps: Set<String> = [
        "com.apple.Safari", "com.google.Chrome", "com.microsoft.edgemac", "com.brave.Browser",
        "org.mozilla.firefox", "company.thebrowser.Browser", "com.coccoc.Coccoc",
        "com.microsoft.Excel",
    ]

    /// Spotlight; từ macOS 27 giao diện này có thể do Siri AI hiển thị.
    static let spotlightApps: Set<String> = ["com.apple.Spotlight", "com.apple.campo"]

    /// `focus`: các app đang giữ tiêu điểm theo FocusWatcher.
    func autocompleteFix(focus: [String]) -> AutocompleteFix {
        if Self.spotlightApps.contains(frontApp) || !Self.spotlightApps.isDisjoint(with: focus) {
            return .forwardDelete
        }
        // Cửa sổ nổi kiểu Spotlight: app nhận phím khác app đang dùng.
        if let focused = focus.first, focused != frontApp, !frontApp.isEmpty { return .placeholder }
        return fixesAutocomplete(frontApp) ? .placeholder : .none
    }

    func fixesAutocomplete(_ app: String) -> Bool {
        Self.autocompleteApps.contains(app) != autocompleteToggled.contains(app)
    }

    mutating func setAutocompleteFix(_ on: Bool, for app: String) {
        if on == Self.autocompleteApps.contains(app) { autocompleteToggled.remove(app) }
        else { autocompleteToggled.insert(app) }
    }
    /// Đang chọn một bộ gõ khác của hệ thống (không phải bàn phím Latin thường).
    var foreignInput = false

    mutating func switchApp(to app: String) {
        if smartSwitch && app != frontApp {
            if !frontApp.isEmpty { appStates[frontApp] = enabled }
            enabled = appStates[app] ?? enabled
        }
        frontApp = app
    }

    var active: Bool { enabled && !foreignInput && !excluded.contains(frontApp) }
}

final class Settings: @unchecked Sendable {
    static let shared = Settings()
    static let didChange = Notification.Name("KkeySettingsDidChange")

    private let lock = NSLock()
    private var config = Config()
    private let defaults = UserDefaults.standard

    private init() {
        config.enabled = defaults.object(forKey: "enabled") as? Bool ?? true
        config.method = InputMethod(rawValue: defaults.string(forKey: "method") ?? "") ?? .telex
        config.modernTone = defaults.bool(forKey: "modernTone")
        config.spellCheck = defaults.object(forKey: "spellCheck") as? Bool ?? true
        config.smartSwitch = defaults.object(forKey: "smartSwitch") as? Bool ?? true
        config.appStates = defaults.dictionary(forKey: "appStates") as? [String: Bool] ?? [:]
        if let mods = defaults.object(forKey: "hotkeyModifiers") as? Int {
            config.hotkey = Hotkey(modifiers: Modifiers(rawValue: mods),
                                   keyCode: defaults.object(forKey: "hotkeyCode") as? Int,
                                   keyName: defaults.string(forKey: "hotkeyName") ?? "")
        }
        config.macrosEnabled = defaults.object(forKey: "macrosEnabled") as? Bool ?? true
        config.macros = defaults.dictionary(forKey: "macros") as? [String: String] ?? [:]
        config.autocompleteToggled = Set(defaults.stringArray(forKey: "autocompleteToggled") ?? [])
        config.excluded = Set(defaults.stringArray(forKey: "excluded") ?? [])
    }

    var snapshot: Config {
        lock.lock(); defer { lock.unlock() }
        return config
    }

    func update(_ change: (inout Config) -> Void) {
        lock.lock()
        change(&config)
        lock.unlock()
        // Có thể đang ở luồng bắt phím, nên việc lưu để luồng chính làm.
        DispatchQueue.main.async {
            self.save()
            NotificationCenter.default.post(name: Self.didChange, object: nil)
        }
    }

    func save() {
        let c = snapshot
        defaults.set(c.enabled, forKey: "enabled")
        defaults.set(c.method.rawValue, forKey: "method")
        defaults.set(c.modernTone, forKey: "modernTone")
        defaults.set(Array(c.excluded), forKey: "excluded")
        defaults.set(Array(c.autocompleteToggled), forKey: "autocompleteToggled")
        defaults.set(c.macrosEnabled, forKey: "macrosEnabled")
        defaults.set(c.macros, forKey: "macros")
        defaults.set(c.spellCheck, forKey: "spellCheck")
        defaults.set(c.smartSwitch, forKey: "smartSwitch")
        defaults.set(c.appStates, forKey: "appStates")
        defaults.set(c.hotkey.modifiers.rawValue, forKey: "hotkeyModifiers")
        defaults.set(c.hotkey.keyCode, forKey: "hotkeyCode")
        defaults.set(c.hotkey.keyName, forKey: "hotkeyName")
    }
}
