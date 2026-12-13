import Foundation

/// Read-only rules for what each tab shows. Pure functions, so they're easy to check.
public enum TaskQueries {
    /// Number on the bubble: everything still to do today.
    public static func badgeCount(_ tasks: [TaskItem]) -> Int {
        tasks.filter { $0.status == .todo || $0.status == .pending }.count
    }

    /// Tasks for one tab. `day` only matters for Completed (which day's history to show).
    public static func tasks(_ tasks: [TaskItem], in tab: TaskStatus, day: Date,
                             calendar: Calendar = .current) -> [TaskItem] {
        switch tab {
        case .completed:
            return tasks
                .filter { $0.status == .completed && $0.completedAt.map { calendar.isDate($0, inSameDayAs: day) } == true }
                .sorted { ($0.completedAt ?? .distantPast) < ($1.completedAt ?? .distantPast) }
        case .cancelled:
            return tasks
                .filter { $0.status == .cancelled }
                .sorted { ($0.cancelledAt ?? .distantPast) > ($1.cancelledAt ?? .distantPast) }
        case .todo, .pending, .later:
            // Not tied to a date, so unfinished tasks carry over by simply staying here.
            // Shown in your drag-and-drop order; new tasks go to the bottom.
            return tasks.filter { $0.status == tab }.sorted { $0.sortKey < $1.sortKey }
        }
    }

    /// Groups tasks by category in your priority order, skipping empty ones.
    public static func grouped(_ tasks: [TaskItem], order: [TaskCategory] = TaskCategory.allCases) -> [TaskGroup] {
        completeOrder(order).compactMap { category in
            let items = tasks.filter { $0.category == category }
            return items.isEmpty ? nil : TaskGroup(category: category, tasks: items)
        }
    }

    /// Drag-and-drop rule: `moving` takes the place of `onto`.
    /// Dropping on a category above moves it up; dropping on one below moves it down.
    public static func reorder(_ order: [TaskCategory], moving: TaskCategory, onto: TaskCategory) -> [TaskCategory] {
        var result = completeOrder(order)
        guard moving != onto, let to = result.firstIndex(of: onto) else { return result }
        result.removeAll { $0 == moving }
        result.insert(moving, at: to)
        return result
    }

    /// Makes sure every category appears exactly once (e.g. if a category is added later).
    public static func completeOrder(_ order: [TaskCategory]) -> [TaskCategory] {
        var seen = Set<TaskCategory>()
        let known = order.filter { seen.insert($0).inserted }
        return known + TaskCategory.allCases.filter { !seen.contains($0) }
    }
}

/// One category section of a tab.
public struct TaskGroup: Identifiable, Sendable {
    public let category: TaskCategory
    public let tasks: [TaskItem]
    public var id: TaskCategory { category }
}
