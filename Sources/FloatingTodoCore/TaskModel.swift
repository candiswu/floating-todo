import Foundation

/// Which tab a task lives in.
public enum TaskStatus: String, Codable, CaseIterable, Sendable {
    case todo        // not started, counts for today
    case pending     // in progress, counts for today
    case completed   // finished (shown on the day it was completed)
    case cancelled   // dropped
    case later       // not for today, not counted

    public var label: String {
        switch self {
        case .todo: "To-do"
        case .pending: "Pending"
        case .completed: "Completed"
        case .cancelled: "Cancelled"
        case .later: "Later"
        }
    }
}

public enum TaskCategory: String, Codable, CaseIterable, Sendable {
    case school, recruiting, research, swe, personal

    /// Lowercase, matching the reference design.
    public var label: String { rawValue }
}

/// One task. Fields marked "sync" exist so Notion sync can be added later
/// without changing the saved file format.
public struct TaskItem: Codable, Identifiable, Equatable, Sendable {
    public let id: UUID              // sync: permanent identity, never reused
    public var title: String
    public var category: TaskCategory
    public var status: TaskStatus
    public let createdAt: Date
    public var updatedAt: Date       // sync: newest edit wins
    public var completedAt: Date?    // set while status == .completed
    public var cancelledAt: Date?    // set while status == .cancelled
    public var notionPageID: String? // sync: unused in v1
    /// Position within its tab + category (smaller = higher). Missing in older saved files.
    public var sortIndex: Double?

    /// Order used for display: your drag position, else when it was created.
    public var sortKey: Double { sortIndex ?? createdAt.timeIntervalSince1970 }

    public init(id: UUID = UUID(), title: String, category: TaskCategory,
                status: TaskStatus = .todo, now: Date = Date()) {
        self.sortIndex = now.timeIntervalSince1970 // newest at the bottom
        self.id = id
        self.title = title
        self.category = category
        self.status = status
        self.createdAt = now
        self.updatedAt = now
        self.completedAt = status == .completed ? now : nil
        self.cancelledAt = status == .cancelled ? now : nil
        self.notionPageID = nil
    }
}
