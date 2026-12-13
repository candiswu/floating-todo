import Foundation
import Combine
import FloatingTodoCore

/// UI state shared by the window controller and the SwiftUI views.
/// Lives as long as the app, so a half-typed task survives the panel collapsing.
@MainActor
final class WidgetState: ObservableObject {
    @Published var isExpanded = false
    @Published var isPinned = false
    @Published var selectedTab: TaskStatus = .todo
    @Published var draft = ""
    @Published var draftCategory: TaskCategory {
        didSet { UserDefaults.standard.set(draftCategory.rawValue, forKey: "draftCategory") }
    }
    @Published var collapsedCategories: Set<TaskCategory> = []
    /// Your priority order for category sections (drag headers to change). Remembered.
    @Published var categoryOrder: [TaskCategory] {
        didSet { UserDefaults.standard.set(categoryOrder.map(\.rawValue), forKey: "categoryOrder") }
    }
    /// Bumped to put the cursor in "Add new todo" (quick-capture shortcut).
    @Published var focusAddRequest = 0
    /// Today's date; refreshed at midnight so the header and Completed tab roll over.
    @Published var today = Date()
    /// Which day the Completed tab is showing (history stepper).
    @Published var completedDay = Date()

    /// What is being dragged inside the panel. Drops read this instead of the dragged
    /// text, so other apps and text fields only ever receive a readable title.
    /// Not @Published: starting a drag shouldn't redraw the panel.
    var dragging: DragItem?

    enum DragItem: Equatable {
        case task(UUID)
        case category(TaskCategory)
    }

    /// Set by the controller: open the panel right now (bubble was clicked).
    var expandNow: () -> Void = {}
    /// Set by the controller: Esc in the add field (close, give the keyboard back).
    var dismiss: () -> Void = {}

    init() {
        let defaults = UserDefaults.standard
        draftCategory = defaults.string(forKey: "draftCategory").flatMap(TaskCategory.init(rawValue:)) ?? .personal
        let savedOrder = (defaults.stringArray(forKey: "categoryOrder") ?? []).compactMap(TaskCategory.init(rawValue:))
        categoryOrder = TaskQueries.completeOrder(savedOrder)
    }

    func moveCategory(_ moving: TaskCategory, onto target: TaskCategory) {
        categoryOrder = TaskQueries.reorder(categoryOrder, moving: moving, onto: target)
    }

    func moveCategoryToTop(_ category: TaskCategory) {
        categoryOrder = [category] + categoryOrder.filter { $0 != category }
    }

    /// Completed tab history stepper: -1 = previous day, +1 = next day.
    func stepCompletedDay(by days: Int) {
        if let day = Calendar.current.date(byAdding: .day, value: days, to: completedDay) {
            completedDay = day
        }
    }

    func dayDidChange() {
        let wasShowingToday = Calendar.current.isDate(completedDay, inSameDayAs: today)
        today = Date()
        if wasShowingToday { completedDay = today }
    }
}
