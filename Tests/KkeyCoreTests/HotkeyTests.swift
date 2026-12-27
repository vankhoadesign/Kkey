import XCTest
@testable import KkeyCore

final class HotkeyTests: XCTestCase {
    func testPressAndReleaseModifiers() {
        var t = ModifierTap()
        XCTAssertNil(t.update(.control))
        XCTAssertNil(t.update([.control, .shift]))
        XCTAssertNil(t.update(.shift))
        XCTAssertEqual(t.update([]), [.control, .shift])
    }

    func testOtherKeyCancels() {
        var t = ModifierTap()
        _ = t.update([.control, .shift])
        t.interrupt()
        XCTAssertNil(t.update([]))
        // Lần sau lại bình thường, kể cả khi trước đó có gõ phím không giữ gì.
        t.interrupt()
        _ = t.update([.control, .shift])
        XCTAssertEqual(t.update([]), [.control, .shift])
    }

    func testUsable() {
        XCTAssertTrue(Hotkey.standard.isUsable)
        XCTAssertFalse(Hotkey(modifiers: .shift).isUsable)
        XCTAssertFalse(Hotkey(modifiers: .shift, keyCode: 6, keyName: "Z").isUsable)
        XCTAssertEqual(Hotkey(modifiers: [.shift, .control]).label, "⌃⇧")
    }
}
