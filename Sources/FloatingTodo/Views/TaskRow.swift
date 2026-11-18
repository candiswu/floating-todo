import SwiftUI
import FloatingTodoCore

/// One task line: checkbox + title. Double-click to rename, right-click for everything else.
struct TaskRow: View {
    let task: TaskItem
    @ObservedObject var store: TaskStore

    @State private var editing = false
    @State private var text = ""
    @FocusState private var focused: Bool

    private var done: Bool { task.status == .completed }
    private var dimmed: Bool { task.status == .completed || task.status == .cancelled }

    @State private var isDropTarget = false

    var body: some View {
        if editing {
            row // not draggable while editing, so you can drag-select text to copy
        } else {
            row
                .draggable(task.id.uuidString) {
                    Text(task.title).font(Theme.font(12.5)).padding(6)
                }
                .dropDestination(for: String.self) { dropped, _ in
                    guard let id = dropped.first.flatMap(UUID.init(uuidString:)) else { return false }
                    store.moveTask(id, onto: task.id) // ignored if it's from another category
                    return true
                } isTargeted: { isDropTarget = $0 }
        }
    }

    /// Drag a task onto another in the same category to take its place.
    private var row: some View {
        HStack(spacing: 10) {
            if task.status == .cancelled {
                Image(systemName: "xmark").font(.system(size: 9)).foregroundStyle(Theme.faint).frame(width: 14)
            } else {
                Button {
                    store.setStatus(task.id, done ? .todo : .completed)
                } label: {
                    Checkbox(checked: done)
                }
                .buttonStyle(.plain)
            }

            if editing {
                TextField("", text: $text)
                    .textFieldStyle(.plain)
                    .font(Theme.font(12.5))
                    .focused($focused)
                    .onSubmit(commit)
                    .onExitCommand { editing = false }
                    .onChange(of: focused) { _, isFocused in if !isFocused { commit() } }
            } else {
                Text(task.title)
                    .font(Theme.font(12.5))
                    .strikethrough(dimmed, color: Theme.faint)
                    .foregroundStyle(dimmed ? Theme.faint : Theme.ink)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .contentShape(Rectangle())
                    .onTapGesture(count: 2, perform: startEditing)
            }
        }
        .padding(.vertical, 5)
        .background(
            RoundedRectangle(cornerRadius: 5)
                .fill(isDropTarget ? Color.black.opacity(0.06) : .clear)
                .padding(.horizontal, -6)
        )
        .contextMenu { menu }
    }

    @ViewBuilder private var menu: some View {
        Button("Edit", action: startEditing)
        Menu("Move to") {
            ForEach([TaskStatus.todo, .pending, .later, .cancelled].filter { $0 != task.status }, id: \.self) { status in
                Button(status.label) { store.setStatus(task.id, status) }
            }
        }
        Menu("Category") {
            ForEach(TaskCategory.allCases, id: \.self) { cat in
                Button(cat == task.category ? "✓ \(cat.label)" : cat.label) { store.setCategory(task.id, cat) }
            }
        }
        Divider()
        Button("Delete") { store.delete(task.id) }
    }

    private func startEditing() {
        text = task.title
        editing = true
        DispatchQueue.main.async { focused = true }
    }

    private func commit() {
        guard editing else { return }
        store.rename(task.id, to: text)
        editing = false
    }
}

struct Checkbox: View {
    let checked: Bool
    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 3.5)
                .fill(checked ? Theme.ink : Color.white.opacity(0.6))
            RoundedRectangle(cornerRadius: 3.5)
                .strokeBorder(checked ? Theme.ink : Theme.faint.opacity(0.7), lineWidth: 1)
            if checked {
                Image(systemName: "checkmark").font(.system(size: 8, weight: .bold)).foregroundStyle(.white)
            }
        }
        .frame(width: 14, height: 14)
        .contentShape(Rectangle())
    }
}
