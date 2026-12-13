import Foundation
import Combine
import os

/// Owns the task list: every change goes through here and is saved to disk at once.
@MainActor
public final class TaskStore: ObservableObject {
    @Published public private(set) var tasks: [TaskItem] = []
    /// Set if the data file could not be read; the bad file is kept aside, never overwritten.
    @Published public private(set) var loadWarning: String?

    public let fileURL: URL
    private static let log = Logger(subsystem: "com.candiswu.floatingtodo", category: "storage")
    private let now: () -> Date

    /// The real data file: ~/Library/Application Support/FloatingTodo/tasks.json
    /// Set the environment variable FLOATINGTODO_DATA_DIR to use another folder (for testing).
    nonisolated public static func defaultFileURL() -> URL {
        let dir: URL
        if let custom = ProcessInfo.processInfo.environment["FLOATINGTODO_DATA_DIR"] {
            dir = URL(fileURLWithPath: custom, isDirectory: true)
        } else {
            dir = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
                .appendingPathComponent("FloatingTodo", isDirectory: true)
        }
        return dir.appendingPathComponent("tasks.json")
    }

    public init(fileURL: URL = TaskStore.defaultFileURL(), now: @escaping () -> Date = Date.init) {
        self.fileURL = fileURL
        self.now = now
        load()
    }

    // MARK: - Changes

    @discardableResult
    public func add(title: String, category: TaskCategory, status: TaskStatus = .todo) -> TaskItem? {
        let clean = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !clean.isEmpty else { return nil }
        let task = TaskItem(title: clean, category: category, status: status, now: now())
        tasks.append(task)
        save()
        return task
    }

    public func setStatus(_ id: UUID, _ status: TaskStatus) {
        update(id) { task, time in
            if task.status != status { task.sortIndex = time.timeIntervalSince1970 } // joins the bottom of its new tab
            task.status = status
            task.completedAt = status == .completed ? time : nil
            task.cancelledAt = status == .cancelled ? time : nil
        }
    }

    public func rename(_ id: UUID, to title: String) {
        let clean = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !clean.isEmpty else { return }
        update(id) { task, _ in task.title = clean }
    }

    public func setCategory(_ id: UUID, _ category: TaskCategory) {
        update(id) { task, _ in task.category = category }
    }

    /// Drag-and-drop within a category: `id` takes the place of `targetID`
    /// (same rule as reordering categories). Only works inside one tab + category.
    public func moveTask(_ id: UUID, onto targetID: UUID) {
        guard id != targetID,
              let moving = tasks.first(where: { $0.id == id }),
              let target = tasks.first(where: { $0.id == targetID }),
              moving.status == target.status, moving.category == target.category else { return }
        var group = tasks.filter { $0.status == moving.status && $0.category == moving.category }
            .sorted { $0.sortKey < $1.sortKey }
        let keys = group.map(\.sortKey) // reuse the group's existing positions, in the new order
        guard let to = group.firstIndex(where: { $0.id == targetID }) else { return }
        group.removeAll { $0.id == id }
        group.insert(moving, at: to)
        let time = now()
        for (task, key) in zip(group, keys) {
            guard let i = tasks.firstIndex(where: { $0.id == task.id }), tasks[i].sortIndex != key else { continue }
            tasks[i].sortIndex = key
            tasks[i].updatedAt = time
        }
        save()
    }

    public func delete(_ id: UUID) {
        tasks.removeAll { $0.id == id }
        save()
    }

    private func update(_ id: UUID, _ change: (inout TaskItem, Date) -> Void) {
        guard let i = tasks.firstIndex(where: { $0.id == id }) else { return }
        let time = now()
        change(&tasks[i], time)
        tasks[i].updatedAt = time
        save()
    }

    // MARK: - Saving and loading

    private struct FileFormat: Codable {
        var version: Int
        var tasks: [TaskItem]
    }

    private static func encoder() -> JSONEncoder {
        let e = JSONEncoder()
        e.dateEncodingStrategy = .iso8601
        e.outputFormatting = [.prettyPrinted, .sortedKeys]
        return e
    }

    private func load() {
        guard let data = try? Data(contentsOf: fileURL) else { return } // no file yet: start empty
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        do {
            tasks = try decoder.decode(FileFormat.self, from: data).tasks
        } catch {
            // Keep the unreadable file so nothing is lost, then start fresh.
            let stamp = Int(now().timeIntervalSince1970)
            let backup = fileURL.deletingLastPathComponent()
                .appendingPathComponent("tasks.unreadable-\(stamp).json")
            try? FileManager.default.moveItem(at: fileURL, to: backup)
            loadWarning = "Couldn't read saved tasks. The old file was kept as \(backup.lastPathComponent)."
        }
    }

    private func save() {
        do {
            try FileManager.default.createDirectory(at: fileURL.deletingLastPathComponent(),
                                                    withIntermediateDirectories: true)
            let data = try Self.encoder().encode(FileFormat(version: 1, tasks: tasks))
            try data.write(to: fileURL, options: .atomic) // atomic: never leaves a half-written file
        } catch {
            Self.log.error("Saving tasks failed: \(error.localizedDescription, privacy: .public)")
        }
    }
}
