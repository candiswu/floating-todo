# Specification

What the app does, which decisions are settled, and what is left for later.
Status legend: ✅ confirmed by you · 🔧 default (easy to change) · ❓ open.

## Version 1 — local only (this milestone)

### Look
- ✅ Frosted-white translucent panel, rounded corners, soft shadow, typewriter-style (monospaced) text, matching the reference screenshots.
- ✅ Text is kept dark for readability: unselected tab labels, the date, and finished or cancelled tasks (which stay crossed out).
- 🔧 Panel is 390 × 480 pt. Bubble is a 46 pt frosted circle showing today's count.
- 🔧 Category headers and labels are lowercase, like the screenshots.

### Floating behavior
- ✅ Bubble lives in the very bottom-right corner of the main display, out of the way of app windows. The panel opens up and to the left from there and may cover other windows.
- ✅ Bubble can still be dragged anywhere and remembers its position across launches. To send it back to the corner: `defaults delete com.candiswu.floatingtodo bubbleOrigin`, then reopen the app.
- ✅ Floats above normal windows, visible on every desktop (Space), **not** over full-screen apps.
- ✅ Hovering the bubble opens the panel **without** taking keyboard focus from the app you're typing in.
- ✅ Clicking lets you interact. Clicking a checkbox does not take keyboard focus; clicking a text field does (you need it to type).
- ✅ Pointer leaves the whole widget → panel collapses back to the bubble, unless pinned.
- ✅ Pin button (top-right of the panel) keeps it open. A pinned panel fades to almost transparent when the pointer leaves and returns to normal on hover.
- ✅ The collapsed bubble is dimmed when not hovered.
- 🔧 Hover must rest on the bubble for 0.25 s before it opens (so passing over it doesn't). Clicking the bubble opens it immediately.
- ✅ After the pointer leaves, it collapses (or fades, if pinned) after 0.25 s, the same delay as opening. Unpinning closes it just as fast once the pointer leaves. The panel grows from the bubble's corner, so moving from bubble into panel never leaves the widget.
- 🔧 **Faded panel is click-through**: while faded, clicks go to the window underneath. Moving the pointer over it un-fades it and it becomes clickable again.
- 🔧 While you're typing in the panel it stays open even if the pointer leaves. It closes on Esc or when you click into another app, and keyboard focus goes back to the app you were using.
- ✅ The panel always uses the light frosted look, even when macOS is in Dark Mode.
- 🔧 Drag the bubble, or the panel's date header, to move the widget. Nothing opens or closes while a mouse button is held.
- 🔧 Screen edges: the panel opens toward the side of the screen with more room and is kept fully on-screen. Multiple displays: it opens on the display the bubble is on; if that display is disconnected, the bubble moves back onto a visible display.
- 🔧 No Dock icon. Right-click the bubble or the panel header for **Quit**.
- 🔧 Open at login: done manually once via System Settings (see README). Not built into the app, to keep v1 simple.

### Tasks
- ✅ Categories: School, Recruiting, Research, SWE, Personal.
- ✅ Create, edit (double-click the title), check off, and set the category.
- ✅ Tabs: **To-do** (not started), **Pending** (in progress), **Completed** (finished on the chosen day), **Cancelled** (dropped), **Later** (not for today).
- ✅ New tasks default to today (To-do). Adding while on the Later tab adds to Later.
- ✅ Bubble count = To-do + Pending.
- ✅ Unfinished tasks carry over automatically with no duplicates. Tasks are not tied to a date; a To-do or Pending task simply stays until you change it.
- ✅ Completed history is kept forever in the data file.
- 🔧 **Moving tasks between tabs**: right-click a task → Move to To-do / Pending / Later / Cancelled. The checkbox marks it Completed; unchecking in Completed sends it back to To-do.
- 🔧 **Later → today**: manual. Right-click → Move to To-do. No scheduled dates in v1.
- 🔧 **History**: the Completed tab has a ‹ day › stepper to look at earlier days.
- 🔧 Cancelled shows every cancelled task, newest first. Right-click → Move to To-do to restore, or Delete to remove permanently.
- 🔧 The day changes at local midnight.
- 🔧 The add bar remembers the last category you picked.
- ✅ **Task order**: drag a task onto another task in the same category to take its place. The order is remembered. New tasks, and tasks moved into a tab, go to the bottom. Not available while renaming (so you can drag-select text). Dropping a task outside the list (into a text field or another app) gives its title.
- ✅ Copy, cut, paste, select all and undo (⌘C ⌘X ⌘V ⌘A ⌘Z) work when adding or renaming tasks.
- ✅ **Category priority**: drag a category header onto another to reorder sections (or right-click → Move to top). The order is remembered until you change it, and applies to every tab.
- ✅ **Quick capture**: 🔧 ⌃⌥N from any app opens the panel with the cursor in Add new todo. Return adds (and stays ready for another), Esc closes.
- 🔧 No color-coding of categories; grouping under headers keeps it simple and matches the reference look.
- ✅ Saves automatically after every change and works fully offline (a JSON file on your Mac).

### Acceptance checklist — v1
See [TEST-CHECKLIST.md](TEST-CHECKLIST.md), which also tracks what I tested vs. what you still need to try.

## Later milestones (not built)

### v2 — Notion sync
- Inspect your existing Notion database first, then propose a cleaned-up schema (title, status, category, created, completed, local ID).
- Each local task already has a permanent `id`, an `updatedAt` time, and an empty `notionPageID` slot, so syncing can match tasks without making duplicates.
- Planned rules: the local app keeps working offline and queues changes; on sync, the newer `updatedAt` wins per task; deletions use a "deleted" marker instead of disappearing.
- The Notion token is stored in the macOS Keychain, never in the repo.
- ❓ Which existing Notion database, and should old messy entries be imported or left alone?

### v3 — AI adds tasks
- A chat assistant cannot reach an app running on your Mac. The realistic path: the assistant writes a row into the Notion database (through a Notion connector), and the widget picks it up on its next sync. Notion becomes the bridge, so this depends on v2.
- ❓ Which assistant(s) you want to use, and whether AI-added tasks should be marked or need approval.

### Phone
- ❓ Later. An iPhone version would reuse the same data model and need Xcode.
