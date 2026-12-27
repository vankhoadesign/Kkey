import XCTest
@testable import KkeyCore

final class CharsetTests: XCTestCase {
    func testTCVN3() {
        XCTAssertEqual(Charset.tcvn3.toUnicode("TiÕng ViÖt"), "Tiếng Việt")
        XCTAssertEqual(Charset.tcvn3.toUnicode("Céng hßa x· héi chñ nghÜa"), "Cộng hòa xã hội chủ nghĩa")
        XCTAssertEqual(Charset.tcvn3.toUnicode("§éc lËp"), "Độc lập")
    }

    func testVNI() {
        XCTAssertEqual(Charset.vni.toUnicode("Tieáng Vieät"), "Tiếng Việt")
        XCTAssertEqual(Charset.vni.toUnicode("Coäng hoøa xaõ hoäi chuû nghóa"), "Cộng hòa xã hội chủ nghĩa")
        XCTAssertEqual(Charset.vni.toUnicode("Ñoäc laäp, töï do, haïnh phuùc"), "Độc lập, tự do, hạnh phúc")
        XCTAssertEqual(Charset.vni.toUnicode("TRÖÔØNG ÑAÏI HOÏC"), "TRƯỜNG ĐẠI HỌC")
    }

    func testCompoundAndDetection() {
        let decomposed = "Việt Nam".decomposedStringWithCanonicalMapping
        XCTAssertEqual(Array(Charset.compound.toUnicode(decomposed).unicodeScalars), Array("Việt Nam".unicodeScalars))
        XCTAssertTrue(Charset.looksLikeUnicode("được"))
        XCTAssertFalse(Charset.looksLikeUnicode("Tieáng Vieät"))
    }

    func testVersions() {
        XCTAssertTrue(Version.isNewer("v0.10.0", than: "0.9.1"))
        XCTAssertTrue(Version.isNewer("1.0", than: "0.4.0"))
        XCTAssertFalse(Version.isNewer("v0.4", than: "0.4.0"))
        XCTAssertFalse(Version.isNewer("beta", than: "0.4.0"))
    }
}
