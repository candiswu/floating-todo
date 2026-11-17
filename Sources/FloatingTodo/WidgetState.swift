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
    /// Today's date; refreshed at midnight so the header and Completed tab roll over.
    @Published var today = Date()
    /// Which day the Completed tab is showing (history stepper).
    @Published var completedDay = Date()

    /// Set by the controller: open the panel right now (bubble was clicked).
    var expandNow: () -> Void = {}

    init() {
        let saved = UserDefaults.standard.string(forKey: "draftCategory")
        draftCategory = saved.flatMap(TaskCategory.init(rawValue:)) ?? .personal
    }

    func dayDidChange() {
        let wasShowingToday = Calendar.current.isDate(completedDay, inSameDayAs: today)
        today = Date()
        if wasShowingToday { completedDay = today }
    }
}
