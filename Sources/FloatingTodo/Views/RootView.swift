import SwiftUI
import FloatingTodoCore

/// Shows the bubble or the panel, filling whatever size the window currently is.
struct RootView: View {
    @ObservedObject var store: TaskStore
    @ObservedObject var state: WidgetState

    var body: some View {
        Group {
            if state.isExpanded {
                TaskPanelView(store: store, state: state)
            } else {
                BubbleView(store: store, state: state)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .environment(\.colorScheme, .light)
    }
}

/// The collapsed widget: a frosted circle showing today's unfinished count.
struct BubbleView: View {
    @ObservedObject var store: TaskStore
    @ObservedObject var state: WidgetState

    var body: some View {
        ZStack {
            FrostedBackground(cornerRadius: FloatingWidgetController.bubbleSize.width / 2)
            Circle().fill(Color.white.opacity(0.35))
            Circle().strokeBorder(Color.white.opacity(0.7), lineWidth: 0.5)
            Text("\(TaskQueries.badgeCount(store.tasks))")
                .font(Theme.font(15, .medium))
                .foregroundStyle(Theme.ink)
            WindowDragArea(onClick: { state.expandNow() }) // on top: catches click, drag, right-click
        }
    }
}
