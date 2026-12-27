public enum Version {
    /// "v0.10.1" mới hơn "0.9". Thẻ không phải số phiên bản thì coi là không mới.
    public static func isNewer(_ tag: String, than current: String) -> Bool {
        func parts(_ s: String) -> [Int]? {
            let numbers = s.drop { $0 == "v" || $0 == "V" }.split(separator: ".").map { Int($0) }
            return numbers.isEmpty || numbers.contains(nil) ? nil : numbers.compactMap { $0 }
        }
        guard let new = parts(tag), let old = parts(current) else { return false }
        for i in 0..<max(new.count, old.count) {
            let a = i < new.count ? new[i] : 0, b = i < old.count ? old[i] : 0
            if a != b { return a > b }
        }
        return false
    }
}
