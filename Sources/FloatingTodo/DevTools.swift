#if DEBUG
import AppKit
import FloatingTodoCore

/// Developer-only checks that run inside the real app, without needing a mouse.
/// Compiled into debug builds only (`swift build`), never into the installed app.
/// They do nothing unless one of these environment variables is set:
///
///   FLOATINGTODO_SNAPSHOT=/path/out.png  open the panel, save a picture of it, quit
///   FLOATINGTODO_SELFTEST=1              check windows, quick capture and copy/paste, quit
///
/// Always combine with FLOATINGTODO_DATA_DIR so your real tasks aren't touched.
@MainActor
enum DevTools {
    static func runIfRequested(controller: FloatingWidgetController, state: WidgetState) {
        let env = ProcessInfo.processInfo.environment
        if let path = env["FLOATINGTODO_SNAPSHOT"] {
            state.isPinned = true // otherwise it collapses, since the pointer isn't on it
            controller.expand()
            after(1) {
                saveSnapshot(of: controller.panelWindow, to: URL(fileURLWithPath: path))
                NSApp.terminate(nil)
            }
        } else if env["FLOATINGTODO_SELFTEST"] != nil {
            selfTest(controller, state)
        }
    }

    private static func saveSnapshot(of window: NSWindow, to url: URL) {
        guard let view = window.contentView,
              let rep = view.bitmapImageRepForCachingDisplay(in: view.bounds) else { return }
        view.cacheDisplay(in: view.bounds, to: rep)
        try? rep.representation(using: .png, properties: [:])?.write(to: url)
    }

    // MARK: - Self-test

    private static var failures = 0
    private static func check(_ ok: Bool, _ name: String) {
        print(ok ? "  ✓ \(name)" : "  ✗ \(name)")
        if !ok { failures += 1 }
    }

    private static func selfTest(_ c: FloatingWidgetController, _ state: WidgetState) {
        let bubble = c.bubbleWindow, panel = c.panelWindow
        let pasteboard = NSPasteboard.general
        let savedClipboard = saveClipboard(pasteboard) // put your clipboard back afterwards

        print("Windows")
        check(bubble.isVisible && bubble.frame.size == FloatingWidgetController.bubbleSize, "bubble shown at 46 pt")
        c.expand()
        check(panel.isVisible && !bubble.isVisible, "open: panel shown, bubble hidden")
        check(panel.frame.size == FloatingWidgetController.panelSize, "panel keeps its fixed size")
        state.dismiss() // not pinned → closes
        check(bubble.isVisible && !panel.isVisible, "closed: bubble back, panel hidden")
        check(bubble.frame.size == FloatingWidgetController.bubbleSize, "bubble never changes size")

        print("Quick capture + copy/paste")
        state.isPinned = true // keep it open while the test types
        c.quickCapture()
        after(0.6) {
            check(panel.isKeyWindow, "⌃⌥N action: panel takes the keyboard")
            check(panel.firstResponder is NSTextView, "⌃⌥N action: cursor is in Add new todo")

            pasteboard.clearContents()
            pasteboard.setString("pasted text", forType: .string)
            _ = panel.performKeyEquivalent(with: key("v", 9))
            after(0.2) {
                check(state.draft == "pasted text", "⌘V pastes")
                pasteboard.clearContents()
                _ = panel.performKeyEquivalent(with: key("a", 0))
                _ = panel.performKeyEquivalent(with: key("c", 8))
                check(pasteboard.string(forType: .string) == "pasted text", "⌘A then ⌘C copies")
                _ = panel.performKeyEquivalent(with: key("x", 7))
                after(0.2) {
                    check(state.draft.isEmpty, "⌘X cuts")
                    _ = panel.performKeyEquivalent(with: key("z", 6))
                    after(0.2) {
                        check(state.draft == "pasted text", "⌘Z undoes the cut")

                        state.draft = ""
                        restoreClipboard(pasteboard, savedClipboard)
                        print(failures == 0 ? "\nSelf-test passed." : "\n\(failures) self-test check(s) FAILED.")
                        exit(failures == 0 ? 0 : 1)
                    }
                }
            }
        }
    }

    private static func key(_ char: String, _ code: UInt16) -> NSEvent {
        NSEvent.keyEvent(with: .keyDown, location: .zero, modifierFlags: .command,
                         timestamp: ProcessInfo.processInfo.systemUptime, windowNumber: 0, context: nil,
                         characters: char, charactersIgnoringModifiers: char, isARepeat: false, keyCode: code)!
    }

    private static func saveClipboard(_ pb: NSPasteboard) -> [[NSPasteboard.PasteboardType: Data]] {
        (pb.pasteboardItems ?? []).map { item in
            Dictionary(uniqueKeysWithValues: item.types.compactMap { t in item.data(forType: t).map { (t, $0) } })
        }
    }

    private static func restoreClipboard(_ pb: NSPasteboard, _ saved: [[NSPasteboard.PasteboardType: Data]]) {
        pb.clearContents()
        let items = saved.map { entry -> NSPasteboardItem in
            let item = NSPasteboardItem()
            for (type, data) in entry { item.setData(data, forType: type) }
            return item
        }
        if !items.isEmpty { pb.writeObjects(items) }
    }

    private static func after(_ seconds: Double, _ work: @escaping @MainActor () -> Void) {
        DispatchQueue.main.asyncAfter(deadline: .now() + seconds) { MainActor.assumeIsolated { work() } }
    }
}
#endif
