import AppKit
import SwiftUI

struct AboutTab: View {
    private let email = "vankhoadesign@gmail.com"

    var body: some View {
        VStack(spacing: 14) {
            Image(nsImage: NSApp.applicationIconImage).resizable().frame(width: 88, height: 88)
            VStack(spacing: 4) {
                Text("Kkey").font(.title.bold())
                Text("Bộ gõ tiếng Việt cho macOS, không gạch chân")
                Text("Phiên bản \(Updater.shared.version)").foregroundStyle(.secondary)
            }

            GroupBox {
                Grid(alignment: .leadingFirstTextBaseline, horizontalSpacing: 12, verticalSpacing: 8) {
                    GridRow {
                        Text("Tác giả:").foregroundStyle(.secondary)
                        Text("Nguyễn Văn Khoa")
                    }
                    GridRow {
                        Text("Email:").foregroundStyle(.secondary)
                        Link(email, destination: URL(string: "mailto:\(email)")!)
                    }
                }
                .padding(6)
            }

            GroupBox("Tính năng") {
                Text("Gõ Telex và VNI · Kiểm tra chính tả · Gõ tắt · Loại trừ ứng dụng · "
                     + "Nhớ Việt/Anh theo ứng dụng · Tuỳ chọn phím chuyển · "
                     + "Chuyển mã TCVN3, VNI Windows sang Unicode")
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(6)
            }

            GroupBox("Mã nguồn mở") {
                VStack(alignment: .leading, spacing: 4) {
                    Link("OpenKey của Mai Vũ Tuyên (GPL v3)",
                         destination: URL(string: "https://github.com/tuyenvm/OpenKey")!)
                    Text("Bảng mã TCVN3 và VNI Windows được lấy từ mã nguồn OpenKey. "
                         + "Kkey không dùng thư viện bên thứ ba nào khác.")
                        .font(.caption).foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(6)
            }

            Text("Kkey không thu thập dữ liệu. Phím bạn gõ được xử lý ngay trên máy; "
                 + "chỉ lưu vào tệp khi bạn tự bật nhật ký gỡ lỗi.")
                .font(.caption).foregroundStyle(.secondary).multilineTextAlignment(.center)
            Text("© 2026 Nguyễn Văn Khoa").font(.caption).foregroundStyle(.secondary)
        }
        .padding(16)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
    }
}
