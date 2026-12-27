import Foundation

/// Nhật ký gỡ lỗi. Ghi lại phím đã gõ nên chỉ bật khi người dùng chọn,
/// tự tắt sau 10 phút hoặc khi mở lại app, và chỉ lưu trên máy.
final class DebugLog: @unchecked Sendable {
    static let shared = DebugLog()
    let url = FileManager.default.urls(for: .libraryDirectory, in: .userDomainMask)[0]
        .appendingPathComponent("Logs/Kkey.log")

    private let queue = DispatchQueue(label: "Kkey.log")
    private let lock = NSLock()
    private var on = false
    private var session = 0

    var enabled: Bool {
        get { lock.lock(); defer { lock.unlock() }; return on }
        set {
            lock.lock()
            on = newValue
            session += 1
            let current = session
            lock.unlock()
            guard newValue else { return }
            queue.asyncAfter(deadline: .now() + 600) { [self] in
                lock.lock()
                if session == current { on = false }
                lock.unlock()
            }
            queue.async { [url] in
                try? Data().write(to: url)
                try? FileManager.default.setAttributes([.posixPermissions: 0o600], ofItemAtPath: url.path)
            }
        }
    }

    func write(_ line: @autoclosure () -> String) {
        guard enabled else { return }
        let text = String(format: "%.3f ", ProcessInfo.processInfo.systemUptime) + line() + "\n"
        queue.async { [url] in
            guard let file = try? FileHandle(forWritingTo: url) else { return }
            defer { try? file.close() }
            _ = try? file.seekToEnd()
            try? file.write(contentsOf: Data(text.utf8))
        }
    }
}
