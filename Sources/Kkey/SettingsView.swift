import AppKit
import ApplicationServices
import Combine
import KkeyCore
import ServiceManagement
import SwiftUI
import UniformTypeIdentifiers

final class SettingsModel: ObservableObject {
    @Published private(set) var config = Settings.shared.snapshot
    private var observer: NSObjectProtocol?

    init() {
        observer = NotificationCenter.default.addObserver(
            forName: Settings.didChange, object: nil, queue: .main) { [weak self] _ in
            self?.config = Settings.shared.snapshot
        }
    }

    func bind<T>(_ key: WritableKeyPath<Config, T>) -> Binding<T> {
        Binding(get: { self.config[keyPath: key] }, set: { value in self.change { $0[keyPath: key] = value } })
    }

    func change(_ edit: (inout Config) -> Void) {
        Settings.shared.update(edit)
        config = Settings.shared.snapshot
    }
}

struct GeneralTab: View {
    @ObservedObject var model: SettingsModel
    @State private var login = SMAppService.mainApp.status == .enabled
    @State private var trusted = AXIsProcessTrusted()
    @State private var logging = DebugLog.shared.enabled
    @State private var error: String?
    @ObservedObject private var updater = Updater.shared
    private let timer = Timer.publish(every: 2, on: .main, in: .common).autoconnect()

    var body: some View {
        Form {
            Section {
                Toggle("Gõ tiếng Việt", isOn: model.bind(\.enabled))
                LabeledContent("Phím chuyển Việt/Anh") { HotkeyRecorder(model: model) }
                Toggle("Nhớ Việt/Anh theo từng ứng dụng", isOn: model.bind(\.smartSwitch))
                Picker("Kiểu gõ", selection: model.bind(\.method)) {
                    Text("Telex").tag(InputMethod.telex)
                    Text("VNI").tag(InputMethod.vni)
                }
                .pickerStyle(.segmented)
                Toggle("Đặt dấu kiểu mới (hoà, thuý)", isOn: model.bind(\.modernTone))
                Toggle(isOn: model.bind(\.spellCheck)) {
                    Text("Kiểm tra chính tả")
                    Text("Tự trả lại chữ gốc khi không phải từ tiếng Việt")
                }
            }
            Section {
                Toggle("Mở cùng máy", isOn: Binding(get: { login }, set: setLogin))
                if let error { Text(error).foregroundStyle(.red).font(.caption) }
                LabeledContent("Quyền Trợ năng") {
                    if trusted {
                        Label("Đã cấp", systemImage: "checkmark.circle.fill").foregroundStyle(.green)
                    } else {
                        Button("Mở Cài đặt…") { AppInfo.openAccessibilitySettings() }
                    }
                }
                Toggle("Ghi nhật ký gỡ lỗi (có lưu phím gõ, tự tắt sau 10 phút)", isOn: Binding(
                    get: { logging }, set: { DebugLog.shared.enabled = $0; logging = $0 }))
            }
            Section {
                LabeledContent("Phiên bản \(updater.version)") {
                    switch updater.state {
                    case .checking: Text("Đang kiểm tra…")
                    case .available(let version, let page):
                        Button("Tải bản \(version)…") { NSWorkspace.shared.open(page) }
                    default:
                        HStack {
                            if updater.state == .upToDate { Text("Đang là bản mới nhất") }
                            if updater.state == .failed { Text("Không kiểm tra được") }
                            Button("Kiểm tra bản mới") { updater.check() }.disabled(!updater.configured)
                        }
                    }
                }
                if updater.configured {
                    Toggle("Tự kiểm tra bản mới mỗi ngày",
                           isOn: Binding(get: { updater.automatic }, set: { updater.automatic = $0 }))
                } else {
                    Text("Bản build này chưa được cấu hình nơi phát hành.")
                        .font(.caption).foregroundStyle(.secondary)
                }
            }
        }
        .formStyle(.grouped)
        .onReceive(timer) { _ in
            trusted = AXIsProcessTrusted()
            login = SMAppService.mainApp.status == .enabled
            logging = DebugLog.shared.enabled
        }
    }

    private func setLogin(_ on: Bool) {
        do {
            if on { try SMAppService.mainApp.register() } else { try SMAppService.mainApp.unregister() }
            error = nil
        } catch {
            self.error = error.localizedDescription
        }
        login = SMAppService.mainApp.status == .enabled
    }
}

struct AppList: View {
    @ObservedObject var model: SettingsModel
    let title: String
    let apps: (Config) -> Set<String>
    let add: (String) -> Void
    let remove: (String) -> Void
    @State private var selection: String?

    private var sorted: [String] {
        apps(model.config).sorted { AppInfo.name($0).localizedCaseInsensitiveCompare(AppInfo.name($1)) == .orderedAscending }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title).foregroundStyle(.secondary)
            List(sorted, id: \.self, selection: $selection) { id in
                HStack {
                    Image(nsImage: AppInfo.icon(id)).resizable().frame(width: 20, height: 20)
                    Text(AppInfo.name(id))
                    Spacer()
                    Button { remove(id) } label: { Image(systemName: "minus.circle") }
                        .buttonStyle(.borderless)
                        .help("Bỏ khỏi danh sách")
                }
                .tag(id)
            }
            .listStyle(.bordered(alternatesRowBackgrounds: true))
            HStack {
                Menu("Thêm ứng dụng đang mở") {
                    ForEach(AppInfo.running(excluding: apps(model.config)), id: \.self) { id in
                        Button(AppInfo.name(id)) { add(id) }
                    }
                }
                .fixedSize()
                Button("Chọn từ máy…", action: choose)
                Spacer()
            }
        }
        .padding(20)
    }

    private func choose() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.application]
        panel.allowsMultipleSelection = true
        panel.directoryURL = URL(fileURLWithPath: "/Applications")
        guard panel.runModal() == .OK else { return }
        for url in panel.urls {
            if let id = Bundle(url: url)?.bundleIdentifier { add(id) }
        }
    }
}

extension AppList {
    static func excluded(_ model: SettingsModel) -> AppList {
        AppList(model: model,
                title: "Không gõ tiếng Việt trong các ứng dụng này.",
                apps: { $0.excluded },
                add: { id in model.change { $0.excluded.insert(id) } },
                remove: { id in model.change { _ = $0.excluded.remove(id) } })
    }

    static func autocomplete(_ model: SettingsModel) -> AppList {
        AppList(model: model,
                title: "Bật cho ứng dụng có gợi ý tự điền (trình duyệt, Excel) nếu gõ bị dư chữ.",
                apps: { c in
                    Config.autocompleteApps.symmetricDifference(c.autocompleteToggled)
                        .filter { AppInfo.url($0) != nil }
                },
                add: { id in model.change { $0.setAutocompleteFix(true, for: id) } },
                remove: { id in model.change { $0.setAutocompleteFix(false, for: id) } })
    }
}

enum AppInfo {
    static func url(_ id: String) -> URL? { NSWorkspace.shared.urlForApplication(withBundleIdentifier: id) }

    static func name(_ id: String) -> String {
        guard let url = url(id) else { return id }
        let name = FileManager.default.displayName(atPath: url.path)
        return name.hasSuffix(".app") ? String(name.dropLast(4)) : name
    }

    static func icon(_ id: String) -> NSImage {
        url(id).map { NSWorkspace.shared.icon(forFile: $0.path) }
            ?? NSWorkspace.shared.icon(for: .application)
    }

    static func running(excluding: Set<String>) -> [String] {
        let ids = NSWorkspace.shared.runningApplications
            .filter { $0.activationPolicy == .regular && $0 != .current }
            .compactMap(\.bundleIdentifier)
        return Set(ids).subtracting(excluding)
            .sorted { name($0).localizedCaseInsensitiveCompare(name($1)) == .orderedAscending }
    }

    static func openAccessibilitySettings() {
        let url = "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility"
        NSWorkspace.shared.open(URL(string: url)!)
    }
}
