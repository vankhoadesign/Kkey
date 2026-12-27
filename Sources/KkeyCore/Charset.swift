import Foundation

/// Chuyển văn bản dùng bảng mã cũ sang Unicode dựng sẵn.
public enum Charset: String, CaseIterable, Sendable {
    case tcvn3 = "TCVN3 (ABC)"
    case vni = "VNI Windows"
    case compound = "Unicode tổ hợp"

    public func toUnicode(_ text: String) -> String {
        let table: [String: String]
        switch self {
        case .compound: return text.normalizedNFC
        case .tcvn3: table = CharsetTables.tcvn3
        case .vni: table = CharsetTables.vni
        }
        // Tra theo mã điểm, không theo Character, để không bị gộp chữ.
        let scalars = Array(text.normalizedNFC.unicodeScalars)
        var out = ""
        var i = 0
        while i < scalars.count {
            var key = String(scalars[i])
            if i + 1 < scalars.count {
                var two = key.unicodeScalars
                two.append(scalars[i + 1])
                if let hit = table[String(two)] { out += hit; i += 2; continue }
            }
            key = table[key] ?? key
            out += key
            i += 1
        }
        return out
    }

    /// Văn bản đã có chữ đặc trưng của Unicode tiếng Việt thì chuyển mã sẽ làm hỏng.
    public static func looksLikeUnicode(_ text: String) -> Bool {
        text.normalizedNFC.unicodeScalars.contains {
            (0x1EA0...0x1EF9).contains($0.value) || "ăĂđĐơƠưƯ".unicodeScalars.contains($0)
        }
    }
}

private extension String {
    var normalizedNFC: String { precomposedStringWithCanonicalMapping }
}
