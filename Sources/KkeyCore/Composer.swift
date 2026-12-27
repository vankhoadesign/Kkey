public enum InputMethod: String { case telex, vni }

/// Ghép một từ từ các phím đã gõ. Kết quả luôn được tính lại từ đầu,
/// nên trạng thái không thể lệch dần theo thời gian.
public struct Composer {
    public var method: InputMethod
    public var modernTone: Bool
    /// Tắt đi thì mọi phím dấu đều có tác dụng, kể cả khi từ không đúng tiếng Việt.
    public var spellCheck = true
    public private(set) var raw: [Character] = []

    public init(method: InputMethod = .telex, modernTone: Bool = false) {
        self.method = method
        self.modernTone = modernTone
    }

    public var isEmpty: Bool { raw.isEmpty }
    public var text: String { compose().text }

    public mutating func reset() { raw.removeAll() }

    /// Phím có thuộc một từ đang gõ hay không.
    public func accepts(_ key: Character) -> Bool {
        if key.isASCII && key.isLetter { return true }
        return method == .vni && !raw.isEmpty && key.isASCII && key.isNumber
    }

    public mutating func type(_ key: Character) {
        raw.append(key)
        if raw.count > 32 { raw.removeFirst(raw.count - 32) }
    }

    /// Chữ cần để lại trên màn hình khi kết thúc từ: từ sai chính tả thì trả về phím gốc.
    public var committed: String {
        let result = compose()
        if !spellCheck || result.escaped || result.letters.isEmpty { return result.text }
        let changed = result.text != String(raw)
        if changed && !Vietnamese.isValid(result.letters, tone: result.tone, complete: true) {
            return String(raw)
        }
        return result.text
    }

    /// Xoá một ký tự đang hiển thị.
    public mutating func backspace() {
        var shown = text
        guard !shown.isEmpty else { return reset() }
        shown.removeLast()
        raw = encode(shown)
        // Nếu không mã hoá lại được chính xác thì bỏ từ này, tránh xoá nhầm chữ.
        if text != shown { reset() }
    }

    // MARK: - Ghép

    private struct State {
        var letters: [Letter] = []
        var tone: Tone = .none
        var escaped = false       // người dùng đã bỏ dấu bằng cách gõ lặp phím
        var lastW = false         // chữ "ư" vừa sinh ra từ một mình phím w
    }

    private func compose() -> (text: String, letters: [Letter], tone: Tone, escaped: Bool) {
        var s = State()
        for key in raw { apply(key, to: &s) }
        // Từ bắt đầu bằng phím w thường là tiếng Anh ("wrong"), không tự thêm móc.
        if !s.escaped && raw.first?.lowercased() != "w" { completeHorn(&s.letters) }

        if !s.escaped && !s.letters.isEmpty
            && !allowed(s.letters, s.tone)
            && !s.letters.allSatisfy({ !$0.isVowel }) {
            return (String(raw), s.letters, s.tone, false)
        }
        return (render(s), s.letters, s.tone, s.escaped)
    }

    /// "ưo" có thêm chữ phía sau chỉ có thể là "ươ": truwong -> trương, nguwoi -> ngươi.
    private func completeHorn(_ letters: inout [Letter]) {
        let parts = Vietnamese.split(letters)
        let i = parts.nucleus.lowerBound
        guard parts.nucleus.count >= 2, letters[i].shaped == "ư", letters[i + 1].shaped == "o",
              parts.nucleus.count == 3 || !parts.coda.isEmpty else { return }
        letters[i + 1].mark = .horn
    }

    private func render(_ s: State) -> String {
        var letters = s.letters
        // thuơ, huơ: chưa có phụ âm cuối thì "u" không mang móc.
        let parts = Vietnamese.split(letters)
        if parts.coda.isEmpty, parts.nucleus.count == 2 {
            let i = parts.nucleus.lowerBound
            let initial = String(letters[parts.initial].map(\.shaped))
            if ["th", "h", "kh"].contains(initial), letters[i].shaped == "ư", letters[i + 1].shaped == "ơ" {
                letters[i].mark = .none
            }
        }
        let at = s.tone == .none ? nil : Vietnamese.toneIndex(letters, modern: modernTone)
        return letters.indices.map { letters[$0].rendered(tone: $0 == at ? s.tone : .none) }.joined()
    }

    private func allowed(_ letters: [Letter], _ tone: Tone) -> Bool {
        !spellCheck || Vietnamese.isValid(letters, tone: tone, complete: false)
    }

    private enum Command {
        case tone(Tone), clear, circumflex(Set<Character>), horn(Set<Character>), breve, telexW, stroke
    }

    private func command(for key: Character) -> Command? {
        let k = Character(key.lowercased())
        switch method {
        case .telex:
            switch k {
            case "s": return .tone(.acute)
            case "f": return .tone(.grave)
            case "r": return .tone(.hook)
            case "x": return .tone(.tilde)
            case "j": return .tone(.dot)
            case "z": return .clear
            case "a", "e", "o": return .circumflex([k])
            case "w": return .telexW
            case "d": return .stroke
            default: return nil
            }
        case .vni:
            switch k {
            case "1": return .tone(.acute)
            case "2": return .tone(.grave)
            case "3": return .tone(.hook)
            case "4": return .tone(.tilde)
            case "5": return .tone(.dot)
            case "0": return .clear
            case "6": return .circumflex(["a", "e", "o"])
            case "7": return .horn(["o", "u"])
            case "8": return .breve
            case "9": return .stroke
            default: return nil
            }
        }
    }

    private func apply(_ key: Character, to s: inout State) {
        let literal = Letter(base: Character(key.lowercased()), upper: key.isUppercase)
        let wasLoneW = s.lastW
        s.lastW = false
        guard !s.escaped, let cmd = command(for: key) else {
            s.letters.append(literal)
            return
        }

        var next = s
        var undone = false
        switch cmd {
        case .tone(let tone):
            guard s.letters.contains(where: \.isVowel) else { break }
            if s.tone == tone { next.tone = .none; undone = true } else { next.tone = tone }

        case .clear:
            if s.tone != .none { s.tone = .none; return }

        case .stroke:
            guard let first = s.letters.first, first.base == "d" else { break }
            if first.mark == .stroke { next.letters[0].mark = .none; undone = true }
            else { next.letters[0].mark = .stroke }

        case .circumflex(let bases):
            guard let i = s.letters.lastIndex(where: { bases.contains($0.base) }) else { break }
            if s.letters[i].mark == .circumflex { next.letters[i].mark = .none; undone = true }
            else { next.letters[i].mark = .circumflex }

        case .breve:
            guard let i = s.letters.lastIndex(where: { $0.base == "a" }) else { break }
            if s.letters[i].mark == .breve { next.letters[i].mark = .none; undone = true }
            else { next.letters[i].mark = .breve }

        case .horn:
            guard let changed = horned(s.letters, allowBreve: false) else { break }
            next.letters = changed.letters
            undone = changed.undone

        case .telexW:
            if wasLoneW {
                // "ww" -> "w"
                s.letters[s.letters.count - 1] = literal
                s.escaped = true
                return
            }
            if let changed = horned(s.letters, allowBreve: true) {
                next.letters = changed.letters
                undone = changed.undone
                if allowed(next.letters, next.tone) { break }
                next = s
                undone = false
            }
            next.letters.append(Letter(base: "u", mark: .horn, upper: key.isUppercase))
            next.lastW = true
        }

        if undone {
            next.letters.append(literal)
            next.escaped = true
            s = next
        } else if next.letters != s.letters || next.tone != s.tone,
                  allowed(next.letters, next.tone) {
            s = next
        } else {
            s.letters.append(literal)
        }
    }

    /// Gắn móc (và trăng với Telex) vào vần hiện tại.
    private func horned(_ letters: [Letter], allowBreve: Bool) -> (letters: [Letter], undone: Bool)? {
        var out = letters
        let parts = Vietnamese.split(letters)
        let n = parts.nucleus
        if n.isEmpty { return nil }

        let marked = n.filter { [.horn, .breve].contains(letters[$0].mark) }
        for i in n.dropLast() where letters[i].base == "u" && letters[i + 1].base == "o" {
            if letters[i].mark == .horn && letters[i + 1].mark == .horn { break }
            out[i].mark = .horn
            out[i + 1].mark = .horn
            return (out, false)
        }
        if !marked.isEmpty {
            for i in marked { out[i].mark = .none }
            return (out, true)
        }
        let bases = String(letters[n].map(\.base))
        if allowBreve, bases.hasPrefix("oa") {
            out[n.lowerBound + 1].mark = .breve
        } else if bases.hasPrefix("u"), !bases.hasPrefix("uu") || n.count >= 2 {
            out[n.lowerBound].mark = .horn
        } else if let i = n.last(where: { letters[$0].base == "o" }) {
            out[i].mark = .horn
        } else if allowBreve, let i = n.last(where: { letters[$0].base == "a" }) {
            out[i].mark = .breve
        } else {
            return nil
        }
        return (out, false)
    }

    // MARK: - Mã hoá ngược (dùng cho backspace)

    private func encode(_ shown: String) -> [Character] {
        var keys: [Character] = []
        var tone: Tone = .none
        for ch in shown {
            let upper = ch.isUppercase
            var c = Character(ch.lowercased())
            for (plain, row) in Vietnamese.toned {
                if let t = row.firstIndex(of: c) { tone = Tone(rawValue: t + 1)!; c = plain; break }
            }
            let telex = method == .telex
            let seq: String
            switch c {
            case "â": seq = telex ? "aa" : "a6"
            case "ă": seq = telex ? "aw" : "a8"
            case "ê": seq = telex ? "ee" : "e6"
            case "ô": seq = telex ? "oo" : "o6"
            case "ơ": seq = telex ? "ow" : "o7"
            case "ư": seq = telex ? "uw" : "u7"
            case "đ": seq = telex ? "dd" : "d9"
            default: seq = String(c)
            }
            keys += upper ? [Character(seq.prefix(1).uppercased())] + Array(seq.dropFirst()) : Array(seq)
        }
        if tone != .none {
            let toneKeys: [Character] = method == .telex ? Array("sfrxj") : Array("12345")
            keys.append(toneKeys[tone.rawValue - 1])
        }
        return keys
    }
}
