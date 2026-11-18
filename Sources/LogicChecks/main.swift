// Automated checks for FloatingTodoCore. Run with: swift run LogicChecks
// Uses a temporary folder, never your real tasks.
import Foundation
import FloatingTodoCore

var failures = 0
func check(_ ok: Bool, _ name: String) {
    print(ok ? "  ✓ \(name)" : "  ✗ \(name)")
    if !ok { failures += 1 }
}

@MainActor func run() {
    let dir = FileManager.default.temporaryDirectory.appendingPathComponent("ft-checks-\(UUID())")
    let file = dir.appendingPathComponent("tasks.json")
    var clock = Date(timeIntervalSince1970: 1_800_000_000) // fixed "now" we can move forward
    let cal = Calendar.current

    print("Store")
    let store = TaskStore(fileURL: file, now: { clock })
    check(store.tasks.isEmpty, "starts empty when no file exists")
    let a = store.add(title: "  weekly report ", category: .swe)!
    check(a.title == "weekly report" && a.status == .todo, "new task trims title and defaults to To-do (today)")
    check(store.add(title: "   ", category: .school) == nil, "blank titles are ignored")
    let b = store.add(title: "apply to internship", category: .recruiting)!
    let c = store.add(title: "read paper", category: .research, status: .later)!
    check(TaskQueries.badgeCount(store.tasks) == 2, "bubble count = To-do + Pending, excludes Later")

    store.setStatus(b.id, .pending)
    check(TaskQueries.badgeCount(store.tasks) == 2, "Pending still counts")
    store.setStatus(a.id, .completed)
    check(TaskQueries.badgeCount(store.tasks) == 1, "Completed no longer counts")
    check(store.tasks.first { $0.id == a.id }?.completedAt == clock, "completion time recorded")
    check(TaskQueries.tasks(store.tasks, in: .completed, day: clock).map(\.id) == [a.id], "Completed tab shows today's completions")

    print("Day change")
    clock = cal.date(byAdding: .day, value: 1, to: clock)!
    check(TaskQueries.tasks(store.tasks, in: .completed, day: clock).isEmpty, "next day: Completed tab is empty")
    let yesterday = cal.date(byAdding: .day, value: -1, to: clock)!
    check(TaskQueries.tasks(store.tasks, in: .completed, day: yesterday).count == 1, "history: yesterday's completion still there")
    check(TaskQueries.tasks(store.tasks, in: .pending, day: clock).map(\.id) == [b.id], "unfinished task carries over")
    check(store.tasks.count == 3, "carry-over creates no duplicates")

    print("Edits")
    store.setStatus(a.id, .todo)
    check(store.tasks.first { $0.id == a.id }?.completedAt == nil, "unchecking clears completion time")
    store.setStatus(c.id, .todo)
    check(TaskQueries.badgeCount(store.tasks) == 3, "Later → To-do joins today's count")
    store.rename(a.id, to: "monthly report")
    store.setCategory(a.id, .personal)
    let edited = store.tasks.first { $0.id == a.id }!
    check(edited.title == "monthly report" && edited.category == .personal, "rename and category change")
    check(edited.updatedAt == clock, "edits bump updatedAt (needed for future sync)")
    store.rename(a.id, to: "  ")
    check(store.tasks.first { $0.id == a.id }?.title == "monthly report", "renaming to blank is ignored")
    store.setStatus(b.id, .cancelled)
    check(TaskQueries.tasks(store.tasks, in: .cancelled, day: clock).map(\.id) == [b.id], "Cancelled tab")

    print("Grouping")
    let groups = TaskQueries.grouped(store.tasks)
    check(groups.map(\.category) == [.recruiting, .research, .personal], "groups follow default category order, skip empty")

    print("Category priority")
    let base = TaskCategory.allCases // school, recruiting, research, swe, personal
    let up = TaskQueries.reorder(base, moving: .recruiting, onto: .school)
    check(up == [.recruiting, .school, .research, .swe, .personal], "drag up onto first → becomes first")
    let down = TaskQueries.reorder(base, moving: .school, onto: .personal)
    check(down == [.recruiting, .research, .swe, .personal, .school], "drag down onto last → becomes last")
    check(TaskQueries.reorder(base, moving: .swe, onto: .swe) == base, "dropping on itself changes nothing")
    check(TaskQueries.grouped(store.tasks, order: [.personal]).map(\.category) == [.personal, .recruiting, .research],
          "custom order used; missing categories filled in after")

    print("Task order within a category")
    let t1 = store.add(title: "first", category: .school)!
    clock += 1
    let t2 = store.add(title: "second", category: .school)!
    clock += 1
    let t3 = store.add(title: "third", category: .school)!
    let other = store.add(title: "other", category: .swe)!
    func schoolOrder() -> [String] {
        TaskQueries.tasks(store.tasks, in: .todo, day: clock).filter { $0.category == .school }.map(\.title)
    }
    check(schoolOrder() == ["first", "second", "third"], "new tasks go to the bottom")
    store.moveTask(t3.id, onto: t1.id)
    check(schoolOrder() == ["third", "first", "second"], "drag up onto first → becomes first")
    store.moveTask(t3.id, onto: t2.id)
    check(schoolOrder() == ["first", "second", "third"], "drag down onto last → becomes last")
    store.moveTask(t1.id, onto: other.id)
    check(schoolOrder() == ["first", "second", "third"], "dropping onto another category does nothing")
    clock += 1
    let t4 = store.add(title: "fourth", category: .school)!
    check(schoolOrder().last == "fourth", "after reordering, new tasks still go to the bottom")
    clock += 1
    store.setStatus(t2.id, .pending)
    clock += 1
    store.setStatus(t2.id, .todo)
    check(schoolOrder().last == "second", "a task moved back to To-do goes to the bottom")
    check(TaskStore(fileURL: file, now: { clock }).tasks.first { $0.id == t4.id }?.sortIndex != nil, "order is saved")

    let legacy = #"{"version":1,"tasks":[{"id":"6F1C2C1E-1111-4C59-9F57-000000000009","title":"old","category":"swe","status":"todo","createdAt":"2026-11-17T10:00:00Z","updatedAt":"2026-11-17T10:00:00Z"}]}"#
    let legacyFile = dir.appendingPathComponent("legacy.json")
    try? legacy.write(to: legacyFile, atomically: true, encoding: .utf8)
    check(TaskStore(fileURL: legacyFile).tasks.count == 1, "files saved before this feature still load")
    for t in [t1, t2, t3, t4, other] { store.delete(t.id) }

    print("Saving")
    let reloaded = TaskStore(fileURL: file, now: { clock })
    check(reloaded.tasks == store.tasks, "everything survives a restart")
    store.delete(c.id)
    check(TaskStore(fileURL: file).tasks.count == 2, "delete is saved")

    try? "not json".write(to: file, atomically: true, encoding: .utf8)
    let broken = TaskStore(fileURL: file, now: { clock })
    let kept = (try? FileManager.default.contentsOfDirectory(atPath: dir.path)) ?? []
    check(broken.tasks.isEmpty && broken.loadWarning != nil, "unreadable file → warning, starts empty")
    check(kept.contains { $0.hasPrefix("tasks.unreadable-") }, "unreadable file is kept aside, not destroyed")

    try? FileManager.default.removeItem(at: dir)
}

MainActor.assumeIsolated { run() }
print(failures == 0 ? "\nAll checks passed." : "\n\(failures) check(s) FAILED.")
exit(failures == 0 ? 0 : 1)
