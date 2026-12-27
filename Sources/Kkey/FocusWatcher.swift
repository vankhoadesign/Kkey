import AppKit
import ApplicationServices

/// Tìm app thật sự đang nhận phím. Spotlight và các cửa sổ nổi tương tự nhận phím
/// nhưng macOS vẫn báo app phía sau là app đang dùng.
///
/// Accessibility có thể phải chờ app khác trả lời, nên chỉ hỏi trên luồng nền;
/// luồng bắt phím chỉ đọc kết quả gần nhất.
final class FocusWatcher: @unchecked Sendable {
    private let queue = DispatchQueue(label: "Kkey.focus", qos: .userInteractive)
    private let lock = NSLock()
    private var pending = false
    private var owners: [String] = []
    private let system = AXUIElementCreateSystemWide()

    init() { AXUIElementSetMessagingTimeout(system, 0.25) }

    /// Mã các app đang giữ tiêu điểm: app được focus, rồi tới app chứa ô nhập.
    var current: [String] {
        lock.lock(); defer { lock.unlock() }
        return owners
    }

    func refresh() {
        lock.lock()
        let skip = pending
        pending = true
        lock.unlock()
        if skip { return }
        queue.async { [self] in
            lock.lock(); pending = false; lock.unlock()
            let found = [kAXFocusedApplicationAttribute, kAXFocusedUIElementAttribute].compactMap(owner)
            lock.lock(); owners = found; lock.unlock()
            DebugLog.shared.write("tiêu điểm: \(found)")
        }
    }

    private func owner(_ attribute: String) -> String? {
        var value: CFTypeRef?
        guard AXUIElementCopyAttributeValue(system, attribute as CFString, &value) == .success,
              let value, CFGetTypeID(value) == AXUIElementGetTypeID() else { return nil }
        var pid: pid_t = 0
        guard AXUIElementGetPid(value as! AXUIElement, &pid) == .success else { return nil }
        return NSRunningApplication(processIdentifier: pid)?.bundleIdentifier
    }
}
