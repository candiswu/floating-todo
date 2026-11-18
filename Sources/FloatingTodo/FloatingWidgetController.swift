import AppKit
import SwiftUI
import FloatingTodoCore

/// The floating window. One window does both jobs: it is bubble-sized when collapsed
/// and panel-sized when expanded. All hover behavior lives in `tick()`.
@MainActor
final class FloatingWidgetController {
    static let bubbleSize = NSSize(width: 46, height: 46)
    static let panelSize = NSSize(width: 390, height: 480)

    // Timings and fade levels (see docs/SPEC.md).
    private let openDelay: TimeInterval = 0.25
    private let leaveGrace: TimeInterval = 0.25 // same as openDelay, so closing feels as quick as opening
    private let dimBubbleAlpha: CGFloat = 0.45
    private let fadedPanelAlpha: CGFloat = 0.12

    private let panel = FloatingPanel()
    private let store: TaskStore
    private let state: WidgetState

    private var bubbleOrigin: NSPoint       // remembered bubble position (screen coordinates)
    private var bubbleOffsetInPanel = NSPoint.zero // where the bubble sits inside the open panel
    private var hoverStart: Date?
    private var leaveStart: Date?
    private var waitForPointerToLeave = false // after a drag or collapse, don't reopen until the pointer leaves
    private var menuOpen = false
    private var isFaded = false
    private var timer: Timer?
    private var hotKey: QuickCaptureHotKey?

    init(store: TaskStore, state: WidgetState) {
        self.store = store
        self.state = state
        let saved = UserDefaults.standard.string(forKey: "bubbleOrigin").map(NSPointFromString)
        bubbleOrigin = saved ?? .zero

        let host = FirstClickHostingView(rootView: RootView(store: store, state: state))
        host.sizingOptions = [] // the controller decides the window size, not SwiftUI
        host.appearance = NSAppearance(named: .aqua) // light look regardless of Dark Mode
        panel.contentView = host
        state.expandNow = { [weak self] in self?.expand() }
        state.dismiss = { [weak self] in self?.dismiss() }
        hotKey = QuickCaptureHotKey { [weak self] in self?.quickCapture() }

        if saved == nil || !Self.isVisible(bubbleRect) { bubbleOrigin = Self.defaultOrigin() }
        observeSystemEvents()
    }

    func show() {
        panel.setFrame(bubbleRect, display: true)
        panel.alphaValue = dimBubbleAlpha
        panel.orderFrontRegardless() // shows without activating the app or taking focus
        let t = Timer(timeInterval: 1.0 / 20, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.tick() }
        }
        RunLoop.main.add(t, forMode: .common) // .common keeps it running during drags and menus
        timer = t
    }

    /// Developer tool (see AppDelegate): draws the window's contents to a PNG.
    func saveSnapshot(to url: URL) {
        guard let view = panel.contentView,
              let rep = view.bitmapImageRepForCachingDisplay(in: view.bounds) else { return }
        view.cacheDisplay(in: view.bounds, to: rep)
        try? rep.representation(using: .png, properties: [:])?.write(to: url)
    }

    // MARK: - Hover loop (runs 20× a second)

    /// Polls the pointer position instead of using tracking areas: it keeps working while
    /// the panel is click-through, and it treats bubble + panel as one area.
    private func tick() {
        guard !menuOpen else { return }
        // When open, the bubble's spot and any gap up to the panel count as "inside",
        // so moving from the corner bubble up into the panel never closes it.
        let area = state.isExpanded ? panel.frame.union(bubbleRect) : panel.frame
        let inside = area.contains(NSEvent.mouseLocation)
        let buttonDown = NSEvent.pressedMouseButtons != 0
        let now = Date()

        if state.isExpanded {
            // While you're typing in the panel it stays open, wherever the pointer is.
            // It closes once you press Esc or click into another app.
            if inside || panel.isKeyWindow {
                leaveStart = nil
                setFaded(false)
            } else if !buttonDown {
                leaveStart = leaveStart ?? now
                if now.timeIntervalSince(leaveStart!) >= leaveGrace {
                    state.isPinned ? setFaded(true) : collapse()
                }
            }
        } else {
            animateAlpha(inside ? 1 : dimBubbleAlpha)
            if !inside { waitForPointerToLeave = false }
            if buttonDown { waitForPointerToLeave = true } // dragging or clicking: no hover-open
            if inside && !waitForPointerToLeave {
                hoverStart = hoverStart ?? now
                if now.timeIntervalSince(hoverStart!) >= openDelay { expand() }
            } else {
                hoverStart = nil
            }
        }
    }

    // MARK: - Quick capture (⌃⌥N from anywhere)

    /// Opens the panel with the cursor in "Add new todo", ready to type.
    private func quickCapture() {
        state.selectedTab = .todo
        expand()
        setFaded(false)
        panel.makeKey() // keyboard goes to the panel without bringing the app forward
        state.focusAddRequest += 1
    }

    /// Esc in the add field: close (or just let go of the keyboard if pinned).
    private func dismiss() {
        if state.isPinned { giveFocusBack() } else { collapse() }
    }

    // MARK: - Expand / collapse / fade

    private func expand() {
        guard !state.isExpanded else { return }
        let frame = panelFrame()
        bubbleOffsetInPanel = NSPoint(x: bubbleOrigin.x - frame.minX, y: bubbleOrigin.y - frame.minY)
        state.isExpanded = true
        hoverStart = nil
        leaveStart = nil
        isFaded = false
        panel.ignoresMouseEvents = false
        panel.alphaValue = 1
        panel.setFrame(frame, display: true)
        panel.invalidateShadow()
    }

    private func collapse() {
        guard state.isExpanded else { return }
        giveFocusBack()
        state.isExpanded = false
        isFaded = false
        panel.ignoresMouseEvents = false
        if !Self.isVisible(bubbleRect) { bubbleOrigin = Self.defaultOrigin() }
        panel.setFrame(bubbleRect, display: true)
        panel.invalidateShadow()
        waitForPointerToLeave = true
    }

    /// Pinned panel when the pointer is away: nearly invisible and click-through.
    private func setFaded(_ faded: Bool) {
        guard faded != isFaded else { return }
        isFaded = faded
        if faded { giveFocusBack() }
        panel.ignoresMouseEvents = faded
        animateAlpha(faded ? fadedPanelAlpha : 1)
    }

    private func animateAlpha(_ value: CGFloat) {
        guard abs(panel.alphaValue - value) > 0.01 else { return }
        NSAnimationContext.runAnimationGroup { ctx in
            ctx.duration = 0.2
            panel.animator().alphaValue = value
        }
    }

    /// If you were typing in the panel, hand the keyboard back to the app you were using.
    private func giveFocusBack() {
        guard panel.isKeyWindow else { return }
        panel.makeFirstResponder(nil)
        if let front = NSWorkspace.shared.frontmostApplication, front != .current {
            front.activate()
        }
    }

    // MARK: - Geometry

    private var bubbleRect: NSRect { NSRect(origin: bubbleOrigin, size: Self.bubbleSize) }

    /// Opens toward the side of the screen with more room, then keeps it fully on screen.
    private func panelFrame() -> NSRect {
        let b = bubbleRect
        let vf = Self.screen(containing: b).visibleFrame
        let size = Self.panelSize
        var x = b.midX > vf.midX ? b.maxX - size.width : b.minX
        var y = b.midY > vf.midY ? b.maxY - size.height : b.minY
        x = min(max(x, vf.minX), vf.maxX - size.width)
        y = min(max(y, vf.minY), vf.maxY - size.height)
        return NSRect(origin: NSPoint(x: x, y: y), size: size)
    }

    private static func screen(containing rect: NSRect) -> NSScreen {
        let center = NSPoint(x: rect.midX, y: rect.midY)
        return NSScreen.screens.first { $0.frame.contains(center) } ?? NSScreen.main ?? NSScreen.screens[0]
    }

    private static func isVisible(_ rect: NSRect) -> Bool {
        NSScreen.screens.contains { $0.frame.contains(NSPoint(x: rect.midX, y: rect.midY)) }
    }

    /// Home position: the very bottom-right corner of the main display, out of the way
    /// of app windows. (The Dock is centered, so it normally doesn't reach this corner.)
    private static func defaultOrigin() -> NSPoint {
        let f = (NSScreen.main ?? NSScreen.screens[0]).frame
        let margin: CGFloat = 6
        return NSPoint(x: f.maxX - bubbleSize.width - margin, y: f.minY + margin)
    }

    // MARK: - System events

    private func observeSystemEvents() {
        let nc = NotificationCenter.default
        // Remember the position whenever the window moves (dragging the bubble or the header).
        nc.addObserver(forName: NSWindow.didMoveNotification, object: panel, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.windowMoved() }
        }
        // A display was connected, disconnected or rearranged.
        nc.addObserver(forName: NSApplication.didChangeScreenParametersNotification, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.screensChanged() }
        }
        // Context menus and dropdowns: don't collapse while one is open.
        nc.addObserver(forName: NSMenu.didBeginTrackingNotification, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.menuOpen = true }
        }
        nc.addObserver(forName: NSMenu.didEndTrackingNotification, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.menuOpen = false; self?.leaveStart = nil }
        }
        // Midnight, or waking up on a new day.
        nc.addObserver(forName: .NSCalendarDayChanged, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.state.dayDidChange() }
        }
        NSWorkspace.shared.notificationCenter.addObserver(forName: NSWorkspace.didWakeNotification, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.state.dayDidChange() }
        }
    }

    private func windowMoved() {
        let origin = panel.frame.origin
        bubbleOrigin = state.isExpanded
            ? NSPoint(x: origin.x + bubbleOffsetInPanel.x, y: origin.y + bubbleOffsetInPanel.y)
            : origin
        UserDefaults.standard.set(NSStringFromPoint(bubbleOrigin), forKey: "bubbleOrigin")
    }

    private func screensChanged() {
        if !Self.isVisible(bubbleRect) { bubbleOrigin = Self.defaultOrigin() }
        panel.setFrame(state.isExpanded ? panelFrame() : bubbleRect, display: true)
    }
}

/// A borderless floating panel that never activates the app.
/// It becomes the keyboard target only when you click something that needs typing.
final class FloatingPanel: NSPanel {
    init() {
        super.init(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel],
                   backing: .buffered, defer: false)
        isFloatingPanel = true
        level = .floating                                   // above normal windows
        collectionBehavior = [.canJoinAllSpaces, .ignoresCycle] // every desktop; no .fullScreenAuxiliary, so not over full-screen apps
        becomesKeyOnlyIfNeeded = true                       // checkboxes don't steal typing focus
        hidesOnDeactivate = false
        isOpaque = false
        backgroundColor = .clear
        hasShadow = true
        appearance = NSAppearance(named: .aqua)             // always the light, frosted-white look
        isReleasedWhenClosed = false
    }
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }
}

/// Lets the first click act immediately even though the app is never "active".
final class FirstClickHostingView<Content: View>: NSHostingView<Content> {
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
}
