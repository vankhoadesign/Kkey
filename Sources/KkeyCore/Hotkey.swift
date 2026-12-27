/// Phím chuyển Việt/Anh: tổ hợp "phím bổ trợ + phím", hoặc chỉ gồm các phím bổ trợ.
public struct Modifiers: OptionSet, Hashable, Sendable {
    public let rawValue: Int
    public init(rawValue: Int) { self.rawValue = rawValue }
    public static let control = Modifiers(rawValue: 1)
    public static let option = Modifiers(rawValue: 2)
    public static let shift = Modifiers(rawValue: 4)
    public static let command = Modifiers(rawValue: 8)

    public var symbols: String {
        [(Modifiers.control, "⌃"), (.option, "⌥"), (.shift, "⇧"), (.command, "⌘")]
            .filter { contains($0.0) }.map(\.1).joined()
    }
    public var count: Int { rawValue.nonzeroBitCount }
}

public struct Hotkey: Equatable, Sendable {
    public var modifiers: Modifiers
    /// `nil`: chỉ cần nhấn rồi thả các phím bổ trợ.
    public var keyCode: Int?
    public var keyName: String

    public init(modifiers: Modifiers, keyCode: Int? = nil, keyName: String = "") {
        self.modifiers = modifiers
        self.keyCode = keyCode
        self.keyName = keyName
    }

    public static let standard = Hotkey(modifiers: .option, keyCode: 6, keyName: "Z")
    public var label: String { modifiers.symbols + keyName }

    /// Tránh đặt phím khiến không gõ được chữ bình thường.
    public var isUsable: Bool {
        keyCode == nil ? modifiers.count >= 2 : !modifiers.isDisjoint(with: [.control, .option, .command])
    }
}

/// Nhận ra thao tác "nhấn rồi thả" chỉ với phím bổ trợ. Bấm thêm phím khác hay
/// bấm chuột trong lúc giữ (ví dụ ⌃⇧T) thì không tính.
public struct ModifierTap {
    private var peak: Modifiers = []
    private var spoiled = false

    public init() {}

    public mutating func interrupt() {
        if !peak.isEmpty { spoiled = true }
    }

    /// Gọi mỗi khi phím bổ trợ thay đổi. Trả về tổ hợp vừa được nhấn thả trọn vẹn.
    public mutating func update(_ current: Modifiers) -> Modifiers? {
        guard current.isEmpty else {
            peak.formUnion(current)
            return nil
        }
        defer { peak = []; spoiled = false }
        return spoiled || peak.isEmpty ? nil : peak
    }
}
