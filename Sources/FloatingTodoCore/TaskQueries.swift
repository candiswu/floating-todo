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
            // Not tied to a date: an unfinished task simply stays here until changed,
            // which is how "carry over to the next day" works without duplicates.
            return tasks.filter { $0.status == tab }.sorted { $0.createdAt < $1.createdAt }
        }
    }

    /// Groups tasks by category in the fixed category order, skipping empty ones.
    public static func grouped(_ tasks: [TaskItem]) -> [(category: TaskCategory, tasks: [TaskItem])] {
        TaskCategory.allCases.compactMap { cat in
            let items = tasks.filter { $0.category == cat }
            return items.isEmpty ? nil : (cat, items)
        }
    }
}
