import AppKit
import Carbon.HIToolbox
import KkeyCore
import SwiftUI

extension Modifiers {
    init(_ flags: NSEvent.ModifierFlags) {
        self = []
        if flags.contains(.control) { insert(.control) }
        if flags.contains(.option) { insert(.option) }
        if flags.contains(.shift) { insert(.shift) }
        if flags.contains(.command) { insert(.command) }
    }

    init(_ flags: CGEventFlags) {
        self = []
        if flags.contains(.maskControl) { insert(.control) }
        if flags.contains(.maskAlternate) { insert(.option) }
        if flags.contains(.maskShift) { insert(.shift) }
        if flags.contains(.maskCommand) { insert(.command) }
    }
}

/// Nút ghi phím chuyển: bấm vào rồi nhấn tổ hợp mong muốn, Esc để huỷ.
struct HotkeyRecorder: View {
    @ObservedObject var model: SettingsModel
    @State private var monitor: Any?
    @State private var tap = ModifierTap()

    var body: some View {
        HStack {
            Button(monitor == nil ? model.config.hotkey.label : "Nhấn phím mới… (Esc: huỷ)") {
                monitor == nil ? start() : stop()
            }
            if model.config.hotkey != .standard {
                Button("Mặc định") { model.change { $0.hotkey = .standard } }
            }
        }
        .onDisappear(perform: stop)
        .onReceive(NotificationCenter.default.publisher(for: NSWindow.didResignKeyNotification)) { _ in stop() }
    }

    private func start() {
        tap = ModifierTap()
        model.change { $0.recordingHotkey = true }
        monitor = NSEvent.addLocalMonitorForEvents(matching: [.keyDown, .flagsChanged]) { event in
            let modifiers = Modifiers(event.modifierFlags)
            if event.type == .flagsChanged {
                if let done = tap.update(modifiers) { finish(Hotkey(modifiers: done)) }
                return event
            }
            tap.interrupt()
            if Int(event.keyCode) == kVK_Escape { stop(); return nil }
            let name = Int(event.keyCode) == kVK_Space
                ? "Space" : (event.charactersIgnoringModifiers ?? "").uppercased()
            finish(Hotkey(modifiers: modifiers, keyCode: Int(event.keyCode), keyName: name))
            return nil
        }
    }

    private func finish(_ hotkey: Hotkey) {
        guard hotkey.isUsable else { return }
        model.change { $0.hotkey = hotkey }
        stop()
    }

    private func stop() {
        guard let monitor else { return }
        NSEvent.removeMonitor(monitor)
        self.monitor = nil
        model.change { $0.recordingHotkey = false }
    }
}
