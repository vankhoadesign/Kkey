import AppKit
import KkeyCore

/// Hỏi GitHub Releases xem có bản mới không. Chỉ thông báo và mở trang tải,
/// không tự tải hay thay app. Nơi phát hành lấy từ Info.plist (xem build.sh).
final class Updater: ObservableObject {
    static let shared = Updater()

    enum State: Equatable {
        case idle, checking, upToDate, failed
        case available(version: String, page: URL)
    }

    @Published private(set) var state = State.idle
    let repository = Bundle.main.object(forInfoDictionaryKey: "KkeyUpdateRepo") as? String ?? ""
    let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "0"

    var configured: Bool { !repository.isEmpty }

    var automatic: Bool {
        get { UserDefaults.standard.object(forKey: "autoUpdateCheck") as? Bool ?? true }
        set { objectWillChange.send(); UserDefaults.standard.set(newValue, forKey: "autoUpdateCheck") }
    }

    /// Gọi định kỳ; tự kiểm tra tối đa mỗi ngày một lần.
    func checkIfDue() {
        let last = UserDefaults.standard.double(forKey: "lastUpdateCheck")
        if automatic && Date().timeIntervalSince1970 - last > 86_400 { check() }
    }

    func check() {
        guard configured, state != .checking,
              let url = URL(string: "https://api.github.com/repos/\(repository)/releases/latest") else { return }
        state = .checking
        UserDefaults.standard.set(Date().timeIntervalSince1970, forKey: "lastUpdateCheck")
        var request = URLRequest(url: url, timeoutInterval: 15)
        request.setValue("Kkey", forHTTPHeaderField: "User-Agent")
        URLSession(configuration: .ephemeral).dataTask(with: request) { [self] data, response, _ in
            struct Release: Decodable { let tag_name: String; let html_url: URL }
            var result = State.failed
            if (response as? HTTPURLResponse)?.statusCode == 200, let data,
               let release = try? JSONDecoder().decode(Release.self, from: data) {
                let safe = release.html_url.scheme == "https" && release.html_url.host == "github.com"
                result = safe && Version.isNewer(release.tag_name, than: version)
                    ? .available(version: release.tag_name, page: release.html_url) : .upToDate
            }
            DispatchQueue.main.async { self.state = result }
        }.resume()
    }
}
