import SwiftUI
import UniformTypeIdentifiers
import FloatingTodoCore

/// The expanded panel: date header, tabs, grouped task list, add bar.
struct TaskPanelView: View {
    @ObservedObject var store: TaskStore
    @ObservedObject var state: WidgetState

    @State private var dropTarget: TaskCategory?
    @FocusState private var addFieldFocused: Bool

    private var tab: TaskStatus { state.selectedTab }

    private static let headerDate: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "MMMM d, EEEE"
        return f
    }()

    var body: some View {
        VStack(spacing: 0) {
            header
            TabBar(selection: $state.selectedTab)
                .padding(.horizontal, 14)
                .padding(.top, 10)
            if tab == .completed { dayStepper }
            if let warning = store.loadWarning {
                Text(warning).font(Theme.font(10)).foregroundStyle(.red).padding(.horizontal, 14).padding(.top, 6)
            }
            taskList
            if tab == .todo || tab == .later { addBar }
        }
        .background(FrostedBackground(cornerRadius: Theme.cornerRadius))
        .background(RoundedRectangle(cornerRadius: Theme.cornerRadius).fill(Color.white.opacity(0.35)))
        .overlay(RoundedRectangle(cornerRadius: Theme.cornerRadius).strokeBorder(Color.white.opacity(0.7), lineWidth: 0.5))
    }

    // Date + pin. Drag here to move the widget; right-click for Quit.
    private var header: some View {
        ZStack {
            WindowDragArea()
            Text(Self.headerDate.string(from: state.today)) // "November 17, Tuesday"
                .font(Theme.font(12))
                .foregroundStyle(Theme.faint)
                .allowsHitTesting(false)
            HStack {
                Spacer()
                Button { state.isPinned.toggle() } label: {
                    Image(systemName: state.isPinned ? "pin.fill" : "pin")
                        .font(.system(size: 11))
                        .foregroundStyle(state.isPinned ? Theme.ink : Theme.faint)
                        .frame(width: 24, height: 24)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .help(state.isPinned ? "Unpin" : "Pin open")
            }
            .padding(.trailing, 10)
        }
        .frame(height: 38)
        .background(Color.black.opacity(0.025))
    }

    // Completed tab: step back through earlier days.
    private var dayStepper: some View {
        let cal = Calendar.current
        let isToday = cal.isDate(state.completedDay, inSameDayAs: state.today)
        return HStack(spacing: 14) {
            Button("‹") { state.stepCompletedDay(by: -1) }
            Text(isToday ? "today" : state.completedDay.formatted(.dateTime.month(.abbreviated).day()))
                .frame(minWidth: 70)
            Button("›") { state.stepCompletedDay(by: 1) }
                .disabled(isToday)
                .opacity(isToday ? 0.3 : 1)
        }
        .buttonStyle(.plain)
        .font(Theme.font(11))
        .foregroundStyle(Theme.faint)
        .padding(.top, 8)
    }

    private var taskList: some View {
        let items = TaskQueries.tasks(store.tasks, in: tab, day: state.completedDay)
        return ScrollView {
            LazyVStack(alignment: .leading, spacing: 0) {
                if items.isEmpty {
                    Text("nothing here")
                        .font(Theme.font(12))
                        .foregroundStyle(Theme.faint.opacity(0.7))
                        .frame(maxWidth: .infinity)
                        .padding(.top, 40)
                }
                ForEach(TaskQueries.grouped(items, order: state.categoryOrder)) { group in
                    categoryHeader(group.category)
                    if !state.collapsedCategories.contains(group.category) {
                        ForEach(group.tasks) { task in
                            TaskRow(task: task, store: store, state: state)
                        }
                    }
                }
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 10)
        }
    }

    /// Click to fold/unfold. Drag onto another header to change priority order.
    private func categoryHeader(_ category: TaskCategory) -> some View {
        let collapsed = state.collapsedCategories.contains(category)
        return HStack(spacing: 6) {
            Image(systemName: "triangle.fill")
                .font(.system(size: 4))
                .rotationEffect(.degrees(collapsed ? 90 : 180))
                .foregroundStyle(Theme.faint)
            Text(category.label).font(Theme.font(13, .medium)).foregroundStyle(Theme.ink)
            Spacer()
        }
        .padding(.vertical, 3)
        .contentShape(Rectangle())
        .dropHighlight(dropTarget == category)
        .onTapGesture {
            if collapsed { state.collapsedCategories.remove(category) } else { state.collapsedCategories.insert(category) }
        }
        .onDrag {
            state.dragging = .category(category)
            return NSItemProvider(object: category.label as NSString)
        } preview: {
            Text(category.label).font(Theme.font(13, .medium)).padding(6)
        }
        .onDrop(of: [.text], isTargeted: Binding(
            get: { dropTarget == category },
            set: { over in
                let isCategoryDrag = if case .category = state.dragging { true } else { false }
                if over && isCategoryDrag { dropTarget = category } else if dropTarget == category { dropTarget = nil }
            }
        )) { _ in
            guard case .category(let moving) = state.dragging else { return false }
            state.dragging = nil
            state.moveCategory(moving, onto: category)
            return true
        }
        .contextMenu {
            Button("Move to top") { state.moveCategoryToTop(category) }
        }
        .padding(.top, 7)
        .padding(.bottom, 1)
    }

    // "Add new todo" — category menu, text field, plus button.
    private var addBar: some View {
        HStack(spacing: 8) {
            Menu {
                ForEach(TaskCategory.allCases, id: \.self) { cat in
                    Button(cat.label) { state.draftCategory = cat }
                }
            } label: {
                Text(state.draftCategory.label).font(Theme.font(11))
            }
            .menuStyle(.borderlessButton)
            .menuIndicator(.hidden)
            .fixedSize()
            .foregroundStyle(Theme.ink)

            TextField("Add new todo", text: $state.draft)
                .textFieldStyle(.plain)
                .font(Theme.font(12))
                .foregroundStyle(Theme.ink)
                .focused($addFieldFocused)
                .onSubmit(addTask)                     // Return: add, stay ready for the next one
                .onExitCommand { state.dismiss() }     // Esc: close and return to what you were doing
                .onChange(of: state.focusAddRequest, initial: true) { _, request in
                    if request > 0 { DispatchQueue.main.async { addFieldFocused = true } }
                }

            Button(action: addTask) {
                Image(systemName: "plus").font(.system(size: 11)).foregroundStyle(Theme.faint)
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 9)
        .background(RoundedRectangle(cornerRadius: 9).fill(Theme.well))
        .padding(.horizontal, 14)
        .padding(.bottom, 14)
        .padding(.top, 4)
    }

    private func addTask() {
        store.add(title: state.draft, category: state.draftCategory, status: tab == .later ? .later : .todo)
        state.draft = ""
    }
}

/// The five tabs as a segmented control: grey track, white pill for the selected tab.
struct TabBar: View {
    @Binding var selection: TaskStatus

    var body: some View {
        HStack(spacing: 2) {
            ForEach(TaskStatus.allCases, id: \.self) { tab in
                let selected = tab == selection
                Button { selection = tab } label: {
                    Text(tab.label)
                        .font(Theme.font(10.5, selected ? .semibold : .regular))
                        .foregroundStyle(selected ? Theme.ink : Theme.tabIdle)
                        .lineLimit(1)
                        .fixedSize()
                        .padding(.vertical, 6)
                        .frame(maxWidth: .infinity)
                        .background(
                            RoundedRectangle(cornerRadius: 7)
                                .fill(selected ? Color.white : Color.clear)
                                .shadow(color: .black.opacity(selected ? 0.08 : 0), radius: 1.5, y: 0.5)
                        )
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(3)
        .background(RoundedRectangle(cornerRadius: 9).fill(Theme.well))
    }
}
