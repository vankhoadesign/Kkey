import Carbon.HIToolbox
import CoreGraphics
import Foundation
import KkeyCore

/// Bắt phím trên một luồng riêng. Trong callback không được gọi AppKit, Accessibility
/// hay bất cứ thứ gì có thể chờ app khác, nếu không bàn phím cả máy sẽ đứng.
final class KeyTap: @unchecked Sendable {
    /// Đánh dấu sự kiện do chính Kkey tạo ra để không xử lý lại.
    private static let marker: Int64 = 0x4B4B4559

    private var thread: Thread?
    private let lock = NSLock()
    private var runLoop: CFRunLoop?
    private var tap: CFMachPort?

    // Chỉ truy cập từ luồng bắt phím.
    private var composer = Composer()
    private var modifierTap = ModifierTap()
    private var shown = ""
    private var lastApp = ""
    private var autocompleteFix = AutocompleteFix.none
    private let focus = FocusWatcher()
    private let source = CGEventSource(stateID: .privateState)

    var isRunning: Bool {
        lock.lock(); defer { lock.unlock() }
        return tap != nil
    }

    @discardableResult
    func start() -> Bool {
        if isRunning { return true }
        let types: [CGEventType] = [.keyDown, .flagsChanged, .leftMouseDown, .rightMouseDown, .otherMouseDown]
        let mask = types.reduce(CGEventMask(0)) { $0 | (1 << $1.rawValue) }
        let callback: CGEventTapCallBack = { proxy, type, event, info in
            let me = Unmanaged<KeyTap>.fromOpaque(info!).takeUnretainedValue()
            return me.handle(proxy, type, event)
        }
        guard let port = CGEvent.tapCreate(
            tap: .cgSessionEventTap, place: .headInsertEventTap, options: .defaultTap,
            eventsOfInterest: mask, callback: callback,
            userInfo: Unmanaged.passUnretained(self).toOpaque())
        else { return false }

        lock.lock(); tap = port; lock.unlock()
        let ready = DispatchSemaphore(value: 0)
        let t = Thread { [self] in
            let loop = CFRunLoopGetCurrent()!
            lock.lock(); runLoop = loop; lock.unlock()
            let src = CFMachPortCreateRunLoopSource(nil, port, 0)
            CFRunLoopAddSource(loop, src, .commonModes)
            CGEvent.tapEnable(tap: port, enable: true)
            ready.signal()
            CFRunLoopRun()
        }
        t.name = "Kkey.tap"
        t.qualityOfService = .userInteractive
        thread = t
        t.start()
        ready.wait()
        return true
    }

    func stop() {
        lock.lock()
        let port = tap, loop = runLoop
        tap = nil; runLoop = nil
        lock.unlock()
        if let port { CGEvent.tapEnable(tap: port, enable: false); CFMachPortInvalidate(port) }
        if let loop { CFRunLoopStop(loop) }
        thread = nil
    }

    /// Bật lại nếu macOS đã ngắt (ví dụ sau khi máy ngủ).
    func ensureEnabled() {
        lock.lock(); let port = tap; lock.unlock()
        if let port, !CGEvent.tapIsEnabled(tap: port) { CGEvent.tapEnable(tap: port, enable: true) }
    }

    private func toggleLanguage() {
        Settings.shared.update { $0.enabled.toggle() }
        resetWord()
    }

    private func resetWord() {
        composer.reset()
        shown = ""
    }

    private func handle(_ proxy: CGEventTapProxy, _ type: CGEventType,
                        _ event: CGEvent) -> Unmanaged<CGEvent>? {
        let pass = Unmanaged.passUnretained(event)

        if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
            resetWord()
            ensureEnabled()
            return pass
        }
        // Phím bổ trợ đổi (kể cả Shift để viết hoa) không kết thúc từ đang gõ.
        if type == .flagsChanged {
            if let pressed = modifierTap.update(Modifiers(event.flags)) {
                let config = Settings.shared.snapshot
                if !config.recordingHotkey && config.hotkey.keyCode == nil && config.hotkey.modifiers == pressed {
                    toggleLanguage()
                }
            }
            return pass
        }
        if type != .keyDown { modifierTap.interrupt(); resetWord(); return pass }
        if event.getIntegerValueField(.eventSourceUserData) == Self.marker { return pass }

        modifierTap.interrupt()
        let code = Int(event.getIntegerValueField(.keyboardEventKeycode))
        let flags = event.flags
        let config = Settings.shared.snapshot

        if config.recordingHotkey { resetWord(); return pass }
        if code == config.hotkey.keyCode && Modifiers(flags) == config.hotkey.modifiers {
            if event.getIntegerValueField(.keyboardEventAutorepeat) == 0 { toggleLanguage() }
            resetWord()
            return nil
        }

        if config.frontApp != lastApp { lastApp = config.frontApp; resetWord() }
        if composer.method != config.method { composer.method = config.method; resetWord() }
        composer.modernTone = config.modernTone
        if composer.spellCheck != config.spellCheck { composer.spellCheck = config.spellCheck; resetWord() }
        autocompleteFix = config.autocompleteFix(focus: focus.current)

        if !config.active
            || !flags.isDisjoint(with: [.maskCommand, .maskControl, .maskAlternate]) {
            resetWord()
            return pass
        }

        if code == kVK_Delete {
            if !composer.isEmpty {
                composer.backspace()
                shown = composer.text
            }
            return pass
        }

        var buffer = [UniChar](repeating: 0, count: 4)
        var length = 0
        event.keyboardGetUnicodeString(maxStringLength: 4, actualStringLength: &length, unicodeString: &buffer)
        let typed = String(utf16CodeUnits: buffer, count: length)
        DebugLog.shared.write("nhận app=\(lastApp) code=\(code) chữ=\(typed.debugDescription) "
            + "từ-pid=\(event.getIntegerValueField(.eventSourceUnixProcessID)) đang-hiện=\(shown)")

        if typed.count == 1, let key = typed.first, composer.accepts(key) {
            // Chuỗi quá dài không phải một từ tiếng Việt: bắt đầu lại để không xoá nhầm.
            if composer.raw.count >= 24 { resetWord() }
            // Hỏi ở hai phím đầu của từ để kịp có kết quả trước lần sửa chữ đầu tiên.
            if composer.raw.count < 2 { focus.refresh() }
            composer.type(key)
            let next = composer.text
            if next == shown + typed { shown = next; return pass }
            replace(with: next, trigger: CGKeyCode(code), proxy: proxy)
            return nil
        }

        // Kết thúc từ. Chỉ khôi phục chữ gốc khi người dùng gõ dấu cách, dấu câu hoặc Enter.
        let isBoundary = code == kVK_Return || code == kVK_Tab
            || typed.first.map { $0 == " " || ",.;:!?)\"'".contains($0) } == true
        var final: String?
        if isBoundary && !composer.isEmpty {
            let macro = config.macrosEnabled
                ? Macros.expansion(raw: String(composer.raw), shown: shown, table: config.macros) : nil
            final = macro ?? composer.committed
        }
        if let final, final != shown {
            replace(with: final, trigger: Self.freeLetterKey(), proxy: proxy)
            resetWord()
            // Gửi lại phím vừa gõ, xếp sau phần sửa chữ.
            if let again = event.copy() {
                again.setIntegerValueField(.eventSourceUserData, value: Self.marker)
                again.tapPostEvent(proxy)
                return nil
            }
        }
        resetWord()
        return pass
    }

    /// Xoá phần khác nhau và gõ phần mới.
    ///
    /// Chữ mới được gửi bằng mã của chính phím vừa bị giữ lại (`trigger`). Electron/Chromium
    /// (VS Code...) bỏ chữ nếu mã phím không có thật, hoặc trùng một phím đang được giữ
    /// (mã 0 là phím A, gõ nhanh "hoaf" sẽ mất chữ).
    private func replace(with next: String, trigger: CGKeyCode, proxy: CGEventTapProxy) {
        let old = Array(shown), new = Array(next)
        var same = 0
        while same < old.count && same < new.count && old[same] == new[same] { same += 1 }
        var deletes = old.count - same

        if deletes > 0 {
            switch autocompleteFix {
            case .none: break
            case .placeholder:
                send(key: trigger, text: "\u{202F}", proxy: proxy)
                deletes += 1
            case .forwardDelete:
                send(key: CGKeyCode(kVK_ForwardDelete), proxy: proxy)
            }
        }
        DebugLog.shared.write("sửa \(shown) -> \(next): xoá \(deletes), gõ \(String(new[same...])), gợi ý: \(autocompleteFix)")
        for _ in 0..<deletes { send(key: CGKeyCode(kVK_Delete), proxy: proxy) }
        for part in Macros.chunks(String(new[same...])) {
            send(key: trigger, text: part, proxy: proxy)
        }
        shown = next
    }

    /// Mã của một phím chữ không đang được giữ. Dùng khi kết thúc từ, vì gửi chữ kèm mã
    /// phím Enter hay Tab có thể khiến app gửi tin nhắn hoặc nhảy ô trước khi chữ hiện ra.
    private static func freeLetterKey() -> CGKeyCode {
        let keys = [kVK_ANSI_L, kVK_ANSI_K, kVK_ANSI_J, kVK_ANSI_B, kVK_ANSI_V].map { CGKeyCode($0) }
        return keys.first { !CGEventSource.keyState(.hidSystemState, key: $0) } ?? keys[0]
    }

    private func send(key: CGKeyCode, text: String? = nil, proxy: CGEventTapProxy) {
        for down in [true, false] {
            guard let e = CGEvent(keyboardEventSource: source, virtualKey: key, keyDown: down) else { continue }
            e.flags = Int(key) == kVK_ForwardDelete ? .maskSecondaryFn : []
            if let text {
                let units = Array(text.utf16)
                e.keyboardSetUnicodeString(stringLength: units.count, unicodeString: units)
            }
            e.setIntegerValueField(.eventSourceUserData, value: Self.marker)
            e.tapPostEvent(proxy)
        }
    }
}
