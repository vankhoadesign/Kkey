import XCTest
@testable import KkeyCore

final class MacroTests: XCTestCase {
    private let table = ["vn": "Việt Nam", "ko": "không", "dc": "được"]

    private func expand(_ word: String) -> String? {
        Macros.expansion(raw: word, shown: word, table: table)
    }

    func testCase() {
        XCTAssertEqual(expand("vn"), "Việt Nam")
        XCTAssertEqual(expand("Ko"), "Không")
        XCTAssertEqual(expand("KO"), "KHÔNG")
        XCTAssertNil(expand("abc"))
        XCTAssertNil(expand(""))
    }

    func testMatchesRawKeysWhenShownDiffers() {
        XCTAssertEqual(Macros.expansion(raw: "tw", shown: "tư", table: ["tw": "Trung ương"]), "Trung ương")
    }

    func testChunksKeepTextIntact() {
        let text = String(repeating: "Cộng hòa 🇻🇳 ", count: 10)
        let parts = Macros.chunks(text)
        XCTAssertEqual(parts.joined(), text)
        XCTAssertTrue(parts.allSatisfy { $0.utf16.count <= 16 })
    }

    func testFileRoundTrip() {
        XCTAssertEqual(Macros.parse(Macros.export(table)), table)
        XCTAssertEqual(Macros.parse("\u{FEFF};ghi chú\r\nweb:http://a.vn\r\n\r\nhỏng\n"), ["web": "http://a.vn"])
    }
}
