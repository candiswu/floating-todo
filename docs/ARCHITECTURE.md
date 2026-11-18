# Architecture

A guide for coming back to this code later. Read top to bottom; it's short.

## The big picture

```
FloatingTodoCore (no UI)            FloatingTodo (the app)
┌──────────────────────┐            ┌──────────────────────────────────┐
│ TaskModel  – the data│            │ FloatingWidgetController         │
│ TaskStore  – changes │◄───────────│  one floating window + hover loop│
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
| `TaskModel.swift` | `TaskItem` (one task), `TaskStatus` (the 5 tabs), `TaskCategory` (the 5 categories). |
| `TaskStore.swift` | The list of tasks. Every change (`add`, `setStatus`, `rename`, `setCategory`, `delete`) saves to disk immediately. Also handles a broken data file safely. |
| `TaskQueries.swift` | Pure functions: which tasks each tab shows, the bubble count, grouping by category in your priority order, and the drag-to-reorder rule. |

### `Sources/FloatingTodo/`
| File | What it holds |
|---|---|
| `main.swift` | Starts the app with no Dock icon. |
| `AppDelegate.swift` | Creates the store, the state, and the controller. Also a developer snapshot switch. |
| `WidgetState.swift` | Expanded? Pinned? Which tab? The half-typed new task. Today's date. Category priority order. |
| `QuickCaptureHotKey.swift` | The ⌃⌥N shortcut that works from any app. |
| `FloatingWidgetController.swift` | **The heart of the floating behavior.** The window, hover/collapse/fade, dragging, screen edges, multiple displays. |
| `Views/RootView.swift` | Shows the bubble or the panel. Also contains `BubbleView`. |
| `Views/TaskPanelView.swift` | Header, tabs (`TabBar`), task list, day stepper, add bar. |
| `Views/TaskRow.swift` | One task: checkbox, title, double-click edit, right-click menu. |
| `Views/Components.swift` | Fonts/colors (`Theme`), the frosted glass background, and the drag area. |

### Other
- `Sources/LogicChecks/main.swift` — 23 automated checks of the Core rules.
- `scripts/build-app.sh` — wraps the program into `FloatingTodo.app` and optionally installs it.

## Key design decisions (and why)

1. **One window that changes size.** The bubble and panel are the same window. When it opens, the panel grows from the bubble's corner. The panel must stay above the Dock's strip, so with the bubble in the bottom-right corner there's a small gap; the hover check counts the bubble's spot and that gap as part of the widget.

2. **Hover is checked by polling.** `tick()` runs 20 times a second and asks "is the pointer inside the window?" The usual approach (tracking areas) stops working when the faded panel ignores clicks. Polling also keeps all the timing rules in one function. It costs almost nothing.

3. **Non-activating panel.** `FloatingPanel` uses `.nonactivatingPanel` and `becomesKeyOnlyIfNeeded`. The app never comes to the front; it only takes the keyboard when you click a text field. When the panel closes, `giveFocusBack()` re-activates the app you were using.

4. **Not over full-screen apps.** `collectionBehavior` includes `.canJoinAllSpaces` (every desktop) but deliberately not `.fullScreenAuxiliary`.

5. **Tasks have no date, only a status.** "Carry over" needs no code: a To-do task just stays To-do. Only Completed is filtered by day (using `completedAt`), which also provides history.

6. **Sync-ready data.** Every task has a permanent `id`, an `updatedAt` time, and an empty `notionPageID`. Notion sync (v2) can match tasks and resolve conflicts without changing the file format.

7. **Always light.** Your Mac is in Dark Mode; the frosted glass is forced to the light appearance (`.aqua`) in `FrostedBackground` and the window, otherwise it turns grey and the faint labels vanish.

8. **Stays open while typing.** `tick()` keeps the panel open while it holds the keyboard (`panel.isKeyWindow`), so quick capture works without the mouse.

9. **Global shortcut without permissions.** Carbon's `RegisterEventHotKey` is old but still the standard way; unlike listening to all key presses, it needs no Accessibility permission.

10. **Safe saving.** Writes are atomic: a crash can't leave a half-written file. An unreadable file is renamed aside, never overwritten.

## Where things are saved
- Tasks: `~/Library/Application Support/FloatingTodo/tasks.json`
- Bubble position, last category, category order: macOS user defaults (`defaults read com.candiswu.floatingtodo`)
