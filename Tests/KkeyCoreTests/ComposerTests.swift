import XCTest
@testable import KkeyCore

final class ComposerTests: XCTestCase {
    private func word(_ keys: String, _ method: InputMethod = .telex, modern: Bool = false) -> String {
        var c = Composer(method: method, modernTone: modern)
        keys.forEach { c.type($0) }
        return c.committed
    }

    private func check(_ cases: [(String, String)], _ method: InputMethod = .telex,
                       file: StaticString = #filePath, line: UInt = #line) {
        for (keys, want) in cases {
            XCTAssertEqual(word(keys, method), want, "gõ \(keys)", file: file, line: line)
        }
    }

    func testTelexWords() {
        check([
            ("tieengs", "tiếng"), ("Vieetj", "Việt"), ("VIEETJ", "VIỆT"), ("tiengse", "tiếng"),
            ("dduowcj", "được"), ("dduwowcj", "được"), ("nguowif", "người"), ("truowngf", "trường"),
            ("khoong", "không"), ("ddang", "đang"), ("dangd", "đang"), ("toio", "tôi"),
            ("chuaw", "chưa"), ("thuowr", "thuở"), ("thuowng", "thương"), ("quowr", "quở"),
            ("quas", "quá"), ("gif", "gì"), ("gias", "giá"), ("ginf", "gìn"), ("giux", "giũ"),
            ("giuwx", "giữ"), ("hoaf", "hòa"), ("hoafn", "hoàn"), ("khuyur", "khuỷu"),
            ("ruouwj", "rượu"), ("luuw", "lưu"), ("muaf", "mùa"), ("muwaf", "mừa"),
            ("xoawn", "xoăn"), ("tuw", "tư"), ("tw", "tư"), ("yeeu", "yêu"), ("nghieeng", "nghiêng"),
            ("ddc", "đc"), ("ddi", "đi"),
        ])
    }

    func testHornCompletesItself() {
        check([
            ("truwongf", "trường"), ("nuwocs", "nước"), ("nguwoif", "người"), ("dduwocj", "được"),
            ("truwofng", "trường"), ("ruwouj", "rượu"), ("TRUWONGF", "TRƯỜNG"),
        ])
        check([("tru7ong2", "trường"), ("nu7oc1", "nước")], .vni)
        var c = Composer()
        "truwongf".forEach { c.type($0) }
        c.backspace()
        XCTAssertEqual(c.text, "trườn")
    }

    func testPlaceNamesEndingInK() {
        check([("DDawks", "Đắk"), ("Lawks", "Lắk"), ("DDawk", "Đăk"), ("ddakws", "đắk"),
               ("lake", "lake"), ("laks", "laks"), ("hawk", "hawk"), ("book", "book")])
    }

    func testEnglishIsLeftAlone() {
        check([
            ("text", "text"), ("windows", "windows"), ("class", "class"), ("fix", "fix"),
            ("swift", "swift"), ("google", "google"), ("data", "data"), ("release", "release"),
            ("wrong", "wrong"), ("zoom", "zoom"),
        ])
    }

    func testRepeatKeyCancels() {
        check([("ass", "as"), ("aaa", "aa"), ("ddd", "dd"), ("ww", "w"), ("uww", "uw"), ("hoass", "hoas")])
    }

    func testVNI() {
        check([("tie6ng1", "tiếng"), ("d9u7o7c5", "được"), ("a8n", "ăn"), ("nam2", "nàm"), ("mp3", "mp3")], .vni)
    }

    func testModernTone() {
        XCTAssertEqual(word("hoaf", modern: true), "hoà")
        XCTAssertEqual(word("thuys", modern: true), "thuý")
        XCTAssertEqual(word("thuys"), "thúy")
    }

    func testSpellCheckOff() {
        var c = Composer()
        c.spellCheck = false
        "Kruwks".forEach { c.type($0) }
        XCTAssertEqual(c.committed, "Krứk")
        c.reset()
        "tieengs".forEach { c.type($0) }
        XCTAssertEqual(c.committed, "tiếng")
    }

    func testBackspace() {
        var c = Composer()
        "tieengs".forEach { c.type($0) }
        c.backspace()
        XCTAssertEqual(c.text, "tiến")
        c.backspace()
        XCTAssertEqual(c.text, "tiế")
        c.type("t")
        XCTAssertEqual(c.text, "tiết")
    }

    /// Gõ ngẫu nhiên không được làm hỏng hay sập bộ ghép.
    func testRandomInputNeverCrashes() {
        var rng = SystemRandomNumberGenerator()
        for method in [InputMethod.telex, .vni] {
            let keys = Array(method == .telex ? "abcdeghiklmnopqrstuvxywfjzADOW" : "abcdeghiklmnopqrstuvxy0123456789")
            for _ in 0..<5000 {
                var c = Composer(method: method)
                for _ in 0..<12 {
                    if Int.random(in: 0..<8, using: &rng) == 0 { c.backspace() }
                    else { c.type(keys.randomElement(using: &rng)!) }
                    _ = c.committed
                }
            }
        }
    }
}
