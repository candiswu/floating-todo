# Architecture

A guide for coming back to this code later. Read top to bottom; it's short.

## The big picture

```
FloatingTodoCore (no UI)            FloatingTodo (the app)
┌──────────────────────┐            ┌──────────────────────────────────┐
│ TaskModel  – the data│            │ FloatingWidgetController         │
│ TaskStore  – changes │◄───────────│  two floating windows + hover    │
│             + saving │            │ WidgetState – what's on screen   │
│ TaskQueries – what   │            │ Views/ – SwiftUI drawing          │
│   each tab shows     │            └──────────────────────────────────┘
└──────────────────────┘
        ▲
        └── LogicChecks – automated checks (swift run LogicChecks)
```

The project is split so that **the rules** (Core) can be checked automatically, while **the window behavior** (app) is the part that needs a human to try.

## Technology, in one paragraph

Swift, using **AppKit** for the window and **SwiftUI** for what's drawn inside it. AppKit is needed because only a native `NSPanel` can float above other apps without stealing keyboard focus, and stay off full-screen apps. Tasks are saved as a JSON file using Swift's `Codable`. It's a Swift Package, so it builds with the Command Line Tools; Xcode isn't required.

## Files

### `Sources/FloatingTodoCore/`
| File | What it holds |
|---|---|
| `TaskModel.swift` | `TaskItem` (one task, including its drag position `sortIndex`), `TaskStatus` (the 5 tabs), `TaskCategory` (the 5 categories). |
| `TaskStore.swift` | The list of tasks. Every change (`add`, `setStatus`, `rename`, `setCategory`, `moveTask`, `delete`) saves to disk immediately. Also handles a broken data file safely. |
| `TaskQueries.swift` | Pure functions (and the `TaskGroup` type): which tasks each tab shows, the bubble count, grouping by category in your priority order, and the drag-to-reorder rule. |

### `Sources/FloatingTodo/`
| File | What it holds |
|---|---|
| `main.swift` | Starts the app with no Dock icon. |
| `AppDelegate.swift` | Creates the store, the state, and the controller. |
| `DevTools.swift` | Developer-only: a layout snapshot and an in-app self-test (windows, quick capture, copy/paste). Compiled into debug builds only, and run only when an environment variable is set; see the file. |
| `WidgetState.swift` | Expanded? Pinned? Which tab? The half-typed new task. Today's date. Category priority order. What is being dragged. |
| `QuickCaptureHotKey.swift` | The ⌃⌥N shortcut that works from any app. |
| `FloatingWidgetController.swift` | **The heart of the floating behavior.** The bubble and panel windows, hover/collapse/fade, dragging, screen edges, multiple displays, and ⌘C/⌘V/⌘X/⌘A/⌘Z handling. |
| `Views/BubbleView.swift` | The collapsed bubble with today's count. |
| `Views/TaskPanelView.swift` | Header, tabs (`TabBar`), task list, day stepper, add bar. |
| `Views/TaskRow.swift` | One task: checkbox, title, double-click edit, drag to reorder, right-click menu. |
| `Views/Components.swift` | Fonts/colors (`Theme`), the frosted glass background, and the drag area. |

### Other
- `Sources/LogicChecks/main.swift` — 35 automated checks of the Core rules.
- `scripts/build-app.sh` — wraps the program into `FloatingTodo.app` and optionally installs it.

## Key design decisions (and why)

1. **Two fixed-size windows.** The bubble and the panel are separate windows that never resize; opening shows the panel and hides the bubble. (The first version resized one window, and macOS sometimes drew the bubble panel-sized for a moment while switching desktops.) The panel opens from the bubble's corner. The panel must stay above the Dock's strip, so with the bubble in the bottom-right corner there's a small gap; the hover check counts the bubble's spot and that gap as part of the widget.

2. **Hover is checked by polling.** `tick()` runs 20 times a second and asks "is the pointer inside the window?" The usual approach (tracking areas) stops working when the faded panel ignores clicks. Polling also keeps all the timing rules in one function. It costs almost nothing.

3. **Non-activating panel.** `FloatingPanel` uses `.nonactivatingPanel` and `becomesKeyOnlyIfNeeded`. The app never comes to the front; it only takes the keyboard when you click a text field. When the panel closes, `giveFocusBack()` re-activates the app you were using.

4. **Not over full-screen apps.** `collectionBehavior` includes `.canJoinAllSpaces` (every desktop) but deliberately not `.fullScreenAuxiliary`.

5. **Tasks have no date, only a status.** "Carry over" needs no code: a To-do task just stays To-do. Only Completed is filtered by day (using `completedAt`), which also provides history.

6. **Sync-ready data.** Every task has a permanent `id`, an `updatedAt` time, and an empty `notionPageID`. Notion sync (v2) can match tasks and resolve conflicts without changing the file format.

7. **Always light.** Your Mac is in Dark Mode; the frosted glass is forced to the light appearance (`.aqua`) in `FrostedBackground` and the window, otherwise it turns grey and the faint labels vanish.

8. **Stays open while typing.** `tick()` keeps the panel open while it holds the keyboard (`panel.isKeyWindow`), so quick capture works without the mouse.

9. **Global shortcut without permissions.** Carbon's `RegisterEventHotKey` is old but still the standard way; unlike listening to all key presses, it needs no Accessibility permission.

10. **Copy/paste without a menu bar.** Normal apps get ⌘C/⌘V from their Edit menu. This app has none, so `FloatingPanel.performKeyEquivalent` sends those keys to the text being edited, and turns on undo for it.

11. **Task order = a number per task.** `sortIndex` stores each task's position. Dragging reuses the group's existing numbers in the new order, so new tasks (numbered by creation time) still land at the bottom. Older saved files without it still load.

12. **Drag and drop reads app state, not the dragged text.** When a drag starts, `WidgetState.dragging` records which task or category it is, and drops read that. The drag itself carries only the title, so dropping onto a text field or another app gives readable text, never an internal ID.

13. **Safe saving.** Writes are atomic: a crash can't leave a half-written file. An unreadable file is renamed aside, never overwritten.

## Where things are saved
- Tasks: `~/Library/Application Support/FloatingTodo/tasks.json`
- Bubble position, last category, category order: macOS user defaults (`defaults read com.candiswu.floatingtodo`)
