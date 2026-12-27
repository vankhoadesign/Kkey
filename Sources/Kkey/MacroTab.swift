import AppKit
import KkeyCore
import SwiftUI
import UniformTypeIdentifiers

struct MacroTab: View {
    @ObservedObject var model: SettingsModel
    @State private var key = ""
    @State private var value = ""
    @State private var selection: String?

    private var trimmedKey: String { key.trimmingCharacters(in: .whitespaces) }
    /// Từ viết tắt chỉ gồm chữ cái không dấu, vì đó là thứ bộ gõ theo dõi được.
    private var canAdd: Bool {
        !trimmedKey.isEmpty && !value.isEmpty && trimmedKey.allSatisfy { $0.isASCII && $0.isLetter }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Toggle("Bật gõ tắt", isOn: model.bind(\.macrosEnabled))
            List(model.config.macros.keys.sorted(), id: \.self, selection: $selection) { k in
                HStack {
                    Text(k).bold().frame(width: 90, alignment: .leading)
                    Text(model.config.macros[k] ?? "").lineLimit(1)
                    Spacer()
                    Button { model.change { $0.macros[k] = nil } } label: { Image(systemName: "minus.circle") }
                        .buttonStyle(.borderless)
                        .help("Xoá")
                }
                .tag(k)
            }
            .listStyle(.bordered(alternatesRowBackgrounds: true))
            .onChange(of: selection) { k in
                if let k, let v = model.config.macros[k] { key = k; value = v }
            }
            HStack {
                TextField("Viết tắt", text: $key).frame(width: 90)
                TextField("Nội dung", text: $value).onSubmit(add)
                Button(model.config.macros[trimmedKey] == nil ? "Thêm" : "Sửa", action: add)
                    .disabled(!canAdd)
            }
            HStack {
                Button("Nhập từ tệp…", action: importFile)
                Button("Xuất ra tệp…", action: exportFile)
                Spacer()
                Text("Thay khi gõ dấu cách, dấu câu hoặc Enter").font(.caption).foregroundStyle(.secondary)
            }
        }
        .padding(20)
    }

    private func add() {
        guard canAdd else { return }
        model.change { $0.macros[trimmedKey] = value }
        key = ""; value = ""; selection = nil
    }

    private func importFile() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.text]
        guard panel.runModal() == .OK, let url = panel.url else { return }
        do {
            let text = try String(contentsOf: url)
            let table = Macros.parse(text)
            model.change { $0.macros.merge(table) { _, new in new } }
        } catch {
            NSAlert(error: error).runModal()
        }
    }

    private func exportFile() {
        let panel = NSSavePanel()
        panel.allowedContentTypes = [.plainText]
        panel.nameFieldStringValue = "go-tat.txt"
        guard panel.runModal() == .OK, let url = panel.url else { return }
        do {
            try Macros.export(model.config.macros).write(to: url, atomically: true, encoding: .utf8)
        } catch {
            NSAlert(error: error).runModal()
        }
    }
}
