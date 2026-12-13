# v1 Acceptance checklist

✅ = tested automatically or by launching the app · ⬜ = needs a hands-on check on the Mac (requires a real mouse, eyes, or keyboard)

## Tested automatically (`swift run LogicChecks`, 35 checks)
- ✅ New tasks go to To-do (today); blank titles ignored
- ✅ Bubble count = To-do + Pending (Later, Completed and Cancelled not counted)
- ✅ Completed tab shows only the chosen day; earlier days stay in history
- ✅ Unfinished tasks carry over to the next day with no duplicates
- ✅ Edit, category change, all status moves, delete
- ✅ Everything survives quitting and reopening
- ✅ A corrupted data file is kept aside, not destroyed
- ✅ Category reorder rule (drag up, drag down, drop on itself, saved order)
- ✅ Task reorder rule within a category (up, down, other category ignored, new tasks at bottom, saved, old files still load)

## Tested by launching the app
- ✅ App builds into `FloatingTodo.app` and launches without errors
- ✅ Bubble appears as a 46 pt floating window (above normal windows) at its home position
- ✅ Bubble shows the correct count from saved data
- ✅ In-app self-test (`FLOATINGTODO_SELFTEST=1`): bubble stays 46 pt through open/close, panel keeps its size, ⌃⌥N puts the cursor in Add new todo, ⌘V ⌘A ⌘C ⌘X work
- ✅ Installed (release) app contains no developer test code
- ✅ Panel layout renders: header date, 5 tabs, grouped tasks, add bar (checked from a snapshot image)

## Needs you (≈15 minutes)
**Floating**
- ⬜ Bubble looks frosted and dims when the pointer is away
- ⬜ Resting on the bubble opens the panel; passing over it quickly does not
- ⬜ While typing in another app, hovering the bubble does **not** interrupt your typing
- ⬜ Moving the pointer away closes it (after a short pause)
- ⬜ Drag the bubble somewhere else, quit, reopen: it remembers the spot
- ⬜ Drag the panel by its date header
- ⬜ Put the bubble near each screen edge/corner: the panel opens fully on screen
- ⬜ Pin: panel stays open, fades when the pointer leaves, and you can click the window **underneath** the faded panel; hovering it brings it back
- ⬜ Not visible over a full-screen app; visible on every normal desktop
- ⬜ (If you have a second display) works on it, and the bubble comes back if that display is unplugged

**Tasks**
- ⬜ Add a task with Return, change its category in the add bar
- ⬜ After typing a task, pressing Esc (or clicking another app) returns keyboard focus to your previous app
- ⬜ Check / uncheck, double-click rename, right-click moves between tabs
- ⬜ Completed tab ‹ › history works
- ⬜ Right-click the bubble → Quit

**Added in round 5**
- ⬜ Dropping a dragged task onto Add new todo (or another app) gives its title, not a long code
- ⬜ Dragging tasks and categories still reorders them; a task can't be dropped into a different category

**Added in round 4**
- ⬜ Switching desktops / full-screen apps with the panel open or closed: the bubble never appears enlarged
- ⬜ Copy/paste while adding and while renaming a task; ⌘Z undo (not yet confirmed)
- ⬜ Drag a task onto another in the same category: it takes that spot, and the order survives a restart

**Added in round 3**
- ⬜ Bubble sits in the bottom-right corner, not hidden by the Dock
- ⬜ Moving the pointer from the corner bubble up into the panel keeps it open

**Added in round 2**
- ⬜ Hovering always shows the light panel (never the dark grey one), in Dark Mode
- ⬜ Drag a category header onto another: sections reorder, and the order survives a restart
- ⬜ Right-click a category header → Move to top
- ⬜ From another app press ⌃⌥N: panel opens with the cursor in Add new todo; type + Return adds it; Esc closes and you can keep typing in your app
- ⬜ While typing in the add field, moving the pointer away does not close the panel

Note anything that feels off. Timings (open delay 0.25 s, close delay 0.25 s, fade levels) are one-line changes at the top of `FloatingWidgetController.swift`.
