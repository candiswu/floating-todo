# Floating Todo

A small floating to-do bubble for macOS. Hover it to see today's tasks without leaving what you're doing.

## Use it

| To… | Do this |
|---|---|
| Open the panel | Rest the pointer on the bubble (or click it) |
| Close it | Move the pointer away (unless pinned). While you're typing in it, it stays open until Esc or you click another app |
| Keep it open | Click the pin, top-right. When the pointer leaves, it fades and clicks pass through to the window below |
| Move it | Drag the bubble, or drag the date header |
| Add a task | Type in **Add new todo** and press Return. The word on the left is the category; click it to change |
| Jot something down from any app | Press **⌃⌥N** (Control-Option-N), type, Return. Esc closes and puts you back where you were |
| Put a category first today | Drag its header (e.g. **recruiting**) onto another header, or right-click it → Move to top |
| Reorder tasks in a category | Drag a task onto another task in the same category |
| Finish a task | Click its checkbox |
| Rename | Double-click the title (Return saves, Esc cancels). ⌘C ⌘V ⌘X ⌘A ⌘Z work while typing |
| Move to Pending / Later / Cancelled, change category, delete | Right-click the task |
| See earlier days' completed tasks | Completed tab → ‹ › |
| Quit | Right-click the bubble or the date header |

The number on the bubble is today's To-do + Pending tasks. Unfinished tasks stay put day to day; nothing is duplicated.

## Install / update

Needs macOS 14+ and Apple's Command Line Tools (`xcode-select --install`). Full Xcode is not required.

```bash
./scripts/build-app.sh --install
```

This builds the app, copies it to `~/Applications/FloatingTodo.app`, and launches it. Run the same command again after changing code.

**Start at login (optional):** System Settings → General → Login Items → **+** → `~/Applications/FloatingTodo.app`.

## Your data

Saved automatically after every change to `~/Library/Application Support/FloatingTodo/tasks.json`. Everything stays on your Mac; it works offline.

## For development

```bash
swift run LogicChecks      # automated checks of the task rules (no Xcode needed)
swift run FloatingTodo     # run without packaging (Ctrl-C to quit)
```

Set `FLOATINGTODO_DATA_DIR=/some/folder` to run against test data instead of your real tasks.

## Docs

- [docs/SPEC.md](docs/SPEC.md) — what it does, the decisions made, and future plans (Notion, AI)
- [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) — how the code works, file by file
- [docs/TEST-CHECKLIST.md](docs/TEST-CHECKLIST.md) — what's been tested and what still needs a human
