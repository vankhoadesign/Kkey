/// Gõ tắt: thay từ viết tắt bằng nội dung đầy đủ khi kết thúc từ.
public enum Macros {
    /// `raw` là các phím đã gõ, `shown` là chữ đang hiện. "vn" khớp cả "Vn" và "VN".
    public static func expansion(raw: String, shown: String, table: [String: String]) -> String? {
        for word in [shown, raw] where !word.isEmpty {
            if let value = table[word] { return value }
            guard let value = table[word.lowercased()] else { continue }
            if word.count > 1 && word == word.uppercased() { return value.uppercased() }
            if word.first?.isUppercase == true { return value.prefix(1).uppercased() + value.dropFirst() }
            return value
        }
        return nil
    }

    /// Chia nhỏ vì một sự kiện bàn phím chỉ mang được khoảng 20 đơn vị UTF-16.
    public static func chunks(_ text: String, limit: Int = 16) -> [String] {
        var result: [String] = []
        var current = ""
        for ch in text {
            if !current.isEmpty && current.utf16.count + String(ch).utf16.count > limit {
                result.append(current)
                current = ""
            }
            current.append(ch)
        }
        if !current.isEmpty { result.append(current) }
        return result
    }

    /// Định dạng tệp: mỗi dòng "tắt:nội dung" (giống UniKey), dòng bắt đầu bằng ";" là ghi chú.
    public static func parse(_ text: String) -> [String: String] {
        var table: [String: String] = [:]
        for line in text.split(whereSeparator: \.isNewline) where !line.hasPrefix(";") {
            guard let colon = line.firstIndex(of: ":") else { continue }
            let key = String(line[..<colon].drop { $0 == "\u{FEFF}" || $0 == " " })
            let value = String(line[line.index(after: colon)...])
            if !key.isEmpty && !value.isEmpty { table[key] = value }
        }
        return table
    }

    public static func export(_ table: [String: String]) -> String {
        table.sorted { $0.key < $1.key }.map { "\($0.key):\($0.value)\n" }.joined()
    }
}
