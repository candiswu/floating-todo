import AppKit
import SwiftUI

/// Fonts and colors in one place.
enum Theme {
    static func font(_ size: CGFloat, _ weight: Font.Weight = .regular) -> Font {
        .system(size: size, weight: weight, design: .monospaced) // typewriter-style
    }
    static let ink = Color(white: 0.22)
    static let faint = Color(white: 0.32)          // secondary text: date, finished/cancelled tasks, icons
    static let tabIdle = Color(white: 0.25)       // unselected tab labels: darker so they stay readable
    static let well = Color.black.opacity(0.045)   // tab track, add bar
    static let cornerRadius: CGFloat = 14
}

/// macOS frosted glass (blurs what's behind the window), clipped to a rounded shape.
struct FrostedBackground: NSViewRepresentable {
    var cornerRadius: CGFloat

    func makeNSView(context: Context) -> NSVisualEffectView {
        let view = NSVisualEffectView()
        view.material = .popover
        view.blendingMode = .behindWindow
        view.state = .active // stay frosted even though the app is never active
        view.maskImage = Self.roundedMask(cornerRadius)
        view.appearance = NSAppearance(named: .aqua) // always light glass, even in Dark Mode
        return view
    }

    func updateNSView(_ view: NSVisualEffectView, context: Context) {
        view.appearance = NSAppearance(named: .aqua)
    }

    private static func roundedMask(_ r: CGFloat) -> NSImage {
        let edge = r * 2 + 1
        let image = NSImage(size: NSSize(width: edge, height: edge), flipped: false) { rect in
            NSColor.black.setFill()
            NSBezierPath(roundedRect: rect, xRadius: r, yRadius: r).fill()
            return true
        }
        image.capInsets = NSEdgeInsets(top: r, left: r, bottom: r, right: r)
        image.resizingMode = .stretch
        return image
    }
}

/// Invisible layer that turns a mouse drag into moving the window, a plain click into
/// `onClick`, and a right-click into a menu. Used on the bubble and the panel header.
struct WindowDragArea: NSViewRepresentable {
    var onClick: (() -> Void)? = nil

    func makeNSView(context: Context) -> DragView { DragView() }
    func updateNSView(_ view: DragView, context: Context) { view.onClick = onClick }

    final class DragView: NSView {
        var onClick: (() -> Void)?
        private var dragged = false

        override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
        override func mouseDown(with event: NSEvent) { dragged = false }
        override func mouseDragged(with event: NSEvent) {
            guard !dragged else { return }
            dragged = true
            window?.performDrag(with: event)
        }
        override func mouseUp(with event: NSEvent) {
            if !dragged { onClick?() }
        }
        override func menu(for event: NSEvent) -> NSMenu? {
            let menu = NSMenu()
            menu.addItem(withTitle: "Quit Floating Todo",
                         action: #selector(NSApplication.terminate(_:)), keyEquivalent: "")
            return menu
        }
    }
}

extension View {
    /// Light grey band behind a row or header while something can be dropped on it.
    func dropHighlight(_ isOn: Bool) -> some View {
        background(
            RoundedRectangle(cornerRadius: 5)
                .fill(isOn ? Color.black.opacity(0.06) : .clear)
                .padding(.horizontal, -6)
        )
    }
}
