import AppKit
import FloatingTodoCore

/// Creates the three long-lived objects and wires them together.
@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var controller: FloatingWidgetController?

    func applicationDidFinishLaunching(_ notification: Notification) {
        let store = TaskStore()        // tasks + saving (FloatingTodoCore)
        let state = WidgetState()      // what the widget is showing right now
        controller = FloatingWidgetController(store: store, state: state) // window + hover
        controller?.show()

        // Developer tool: FLOATINGTODO_SNAPSHOT=/path/out.png opens the panel,
        // saves a picture of it, and quits. Lets the layout be checked without a mouse.
        if let path = ProcessInfo.processInfo.environment["FLOATINGTODO_SNAPSHOT"] {
            state.isPinned = true // otherwise it collapses, since the pointer isn't on it
            state.expandNow()
            DispatchQueue.main.asyncAfter(deadline: .now() + 1) {
                self.controller?.saveSnapshot(to: URL(fileURLWithPath: path))
                NSApp.terminate(nil)
            }
        }
    }
}
