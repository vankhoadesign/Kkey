/// Bảng chữ và luật âm tiết tiếng Việt.
enum Mark { case none, circumflex, horn, breve, stroke }

enum Tone: Int { case none, acute, grave, hook, tilde, dot }

struct Letter: Equatable {
    var base: Character          // chữ thường, không dấu
    var mark: Mark = .none
    var upper: Bool = false

    var isVowel: Bool { "aeiouy".contains(base) }

    /// Ký tự chữ thường đã gắn dấu mũ/móc (chưa có thanh).
    var shaped: Character {
        switch (base, mark) {
        case ("a", .circumflex): return "â"
        case ("a", .breve): return "ă"
        case ("e", .circumflex): return "ê"
        case ("o", .circumflex): return "ô"
        case ("o", .horn): return "ơ"
        case ("u", .horn): return "ư"
        case ("d", .stroke): return "đ"
        default: return base
        }
    }

    func rendered(tone: Tone = .none) -> String {
        var c = shaped
        if tone != .none, let row = Vietnamese.toned[c] { c = row[tone.rawValue - 1] }
        return upper ? String(c).uppercased() : String(c)
    }
}

enum Vietnamese {
    static let toned: [Character: [Character]] = [
        "a": Array("áàảãạ"), "ă": Array("ắằẳẵặ"), "â": Array("ấầẩẫậ"),
        "e": Array("éèẻẽẹ"), "ê": Array("ếềểễệ"), "i": Array("íìỉĩị"),
        "o": Array("óòỏõọ"), "ô": Array("ốồổỗộ"), "ơ": Array("ớờởỡợ"),
        "u": Array("úùủũụ"), "ư": Array("ứừửữự"), "y": Array("ýỳỷỹỵ"),
    ]

    static let initials: Set<String> = [
        "", "b", "c", "ch", "d", "đ", "g", "gh", "gi", "h", "k", "kh", "l", "m", "n",
        "ng", "ngh", "nh", "p", "ph", "qu", "r", "s", "t", "th", "tr", "v", "x",
    ]
    static let finals: Set<String> = ["", "c", "ch", "m", "n", "ng", "nh", "p", "t"]

    private enum Coda { case never, optional, required }
    private static let nuclei: [String: Coda] = [
        "a": .optional, "ă": .required, "â": .required, "e": .optional, "ê": .optional,
        "i": .optional, "o": .optional, "ô": .optional, "ơ": .optional, "u": .optional,
        "ư": .optional, "y": .never,
        "ai": .never, "ao": .never, "au": .never, "ay": .never, "âu": .never, "ây": .never,
        "eo": .never, "êu": .never, "ia": .never, "iê": .required, "iêu": .never, "iu": .never,
        "oa": .optional, "oă": .required, "oai": .never, "oao": .never, "oay": .never,
        "oe": .optional, "oi": .never, "oo": .required, "ôi": .never, "ơi": .never,
        "ua": .never, "uâ": .required, "uây": .never, "uê": .optional, "ui": .never,
        "uô": .required, "uôi": .never, "uơ": .never, "uy": .optional, "uya": .never,
        "uyê": .required, "uyu": .never, "ưa": .never, "ưi": .never, "ươ": .required,
        "ươi": .never, "ươu": .never, "ưu": .never, "yê": .required, "yêu": .never,
    ]

    /// Tách âm tiết thành (phụ âm đầu, vần, phụ âm cuối) theo chỉ số.
    static func split(_ letters: [Letter]) -> (initial: Range<Int>, nucleus: Range<Int>, coda: Range<Int>) {
        var i = 0
        while i < letters.count && !letters[i].isVowel { i += 1 }
        // "qu" và "gi" (khi còn nguyên âm phía sau) thuộc phụ âm đầu.
        if i == 1, i + 1 < letters.count, letters[i + 1].isVowel {
            let first = letters[0].shaped, second = letters[i].shaped
            if (first == "q" && second == "u") || (first == "g" && second == "i") { i += 1 }
        }
        var j = i
        while j < letters.count && letters[j].isVowel { j += 1 }
        return (0..<i, i..<j, j..<letters.count)
    }

    /// `complete == false`: chấp nhận âm tiết đang gõ dở (còn có thể thành từ đúng).
    static func isValid(_ letters: [Letter], tone: Tone, complete: Bool) -> Bool {
        let parts = split(letters)
        let initial = String(letters[parts.initial].map(\.shaped))
        let nucleus = letters[parts.nucleus].map(\.shaped)
        let coda = String(letters[parts.coda].map(\.shaped))

        if nucleus.isEmpty {
            // Chỉ có phụ âm: "đ", "đc", "đt"... vẫn giữ.
            return !complete || letters.contains { $0.mark == .stroke }
        }
        if coda == "k" {
            // Chỉ có trong địa danh: Đắk, Lắk (và Đăk, Lăk).
            return ["đ", "l"].contains(initial) && [.none, .acute, .dot].contains(tone)
                && (nucleus == ["ă"] || (!complete && nucleus == ["a"]))
        }
        guard initials.contains(initial), finals.contains(coda) else { return false }
        if ["c", "ch", "p", "t"].contains(coda), ![.none, .acute, .dot].contains(tone) { return false }
        if complete, ["c", "ch", "p", "t"].contains(coda), tone == .none,
           letters.contains(where: { $0.mark != .none && $0.isVowel }) { return false }

        if complete {
            // "thuở", "huơ" được ghép nội bộ là "ươ" không có phụ âm cuối.
            if coda.isEmpty, String(nucleus) == "ươ", ["th", "h", "kh"].contains(initial) { return true }
            guard let rule = nuclei[String(nucleus)] else { return false }
            return coda.isEmpty ? rule != .required : rule != .never
        }
        return nuclei.contains { candidate, rule in
            let target = Array(candidate)
            guard target.count >= nucleus.count else { return false }
            if !coda.isEmpty && (rule == .never || target.count != nucleus.count) { return false }
            // Chữ chưa có dấu vẫn có thể được thêm dấu sau.
            return zip(nucleus, target).allSatisfy { typed, want in
                typed == want || (typed == unmarked(want))
            }
        }
    }

    private static func unmarked(_ c: Character) -> Character {
        switch c {
        case "ă", "â": return "a"
        case "ê": return "e"
        case "ô", "ơ": return "o"
        case "ư": return "u"
        default: return c
        }
    }

    /// Vị trí đặt dấu thanh. `modern`: hoà, thuý thay vì hòa, thúy.
    static func toneIndex(_ letters: [Letter], modern: Bool) -> Int? {
        let parts = split(letters)
        let range = parts.nucleus
        if range.isEmpty { return nil }
        if let i = range.last(where: { letters[$0].mark != .none }) { return i }
        if !parts.coda.isEmpty { return range.upperBound - 1 }
        switch range.count {
        case 1: return range.lowerBound
        case 2:
            let pair = String(letters[range].map(\.base))
            let onSecond = modern && ["oa", "oe", "uy"].contains(pair)
            return range.lowerBound + (onSecond ? 1 : 0)
        default: return range.lowerBound + 1
        }
    }
}
