import AppKit
import FloatingTodoCore

/// Creates the three long-lived objects and wires them together.
@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var controller: FloatingWidgetController?

    func applicationDidFinishLaunching(_ notification: Notification) {
        let store = TaskStore()        // tasks + saving (FloatingTodoCore)
        let state = WidgetState()      // what the widget is showing right now
        let controller = FloatingWidgetController(store: store, state: state) // windows + hover
        self.controller = controller
        controller.show()
        #if DEBUG
        DevTools.runIfRequested(controller: controller, state: state) // only with special env vars
        #endif
    }
}
