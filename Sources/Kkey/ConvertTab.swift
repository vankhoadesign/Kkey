import AppKit
import KkeyCore
import SwiftUI

struct ConvertTab: View {
    @State private var charset = Charset.tcvn3
    @State private var input = ""
    @State private var upper = false

    private var output: String {
        let text = charset.toUnicode(input)
        return charset == .tcvn3 && upper ? text.uppercased() : text
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Picker("Bảng mã gốc", selection: $charset) {
                    ForEach(Charset.allCases, id: \.self) { Text($0.rawValue).tag($0) }
                }
                .fixedSize()
                if charset == .tcvn3 {
                    Toggle("Viết hoa (phông .Vn…H)", isOn: $upper)
                }
            }
            TextEditor(text: $input).border(.separator)
            HStack {
                Button("Dán vào") { input = NSPasteboard.general.string(forType: .string) ?? input }
                Button("Xoá") { input = "" }.disabled(input.isEmpty)
                Spacer()
                if charset != .compound && Charset.looksLikeUnicode(input) {
                    Text("Văn bản này có vẻ đã là Unicode").font(.caption).foregroundStyle(.orange)
                }
            }
            Text("Kết quả (Unicode)").foregroundStyle(.secondary)
            ScrollView {
                Text(output).textSelection(.enabled).frame(maxWidth: .infinity, alignment: .leading).padding(6)
            }
            .border(.separator)
            Button("Sao chép kết quả") {
                NSPasteboard.general.clearContents()
                NSPasteboard.general.setString(output, forType: .string)
            }
            .disabled(input.isEmpty)
        }
        .padding(20)
    }
}
