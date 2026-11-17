# v1 Acceptance checklist

✅ = tested automatically or by launching the app · ⬜ = needs a hands-on check on the Mac (requires a real mouse, eyes, or keyboard)

## Tested automatically (`swift run LogicChecks`, 23 checks)
- ✅ New tasks go to To-do (today); blank titles ignored
- ✅ Bubble count = To-do + Pending (Later, Completed and Cancelled not counted)
- ✅ Completed tab shows only the chosen day; earlier days stay in history
- ✅ Unfinished tasks carry over to the next day with no duplicates
- ✅ Edit, category change, all status moves, delete
- ✅ Everything survives quitting and reopening
- ✅ A corrupted data file is kept aside, not destroyed

## Tested by launching the app
- ✅ App builds into `FloatingTodo.app` and launches without errors
- ✅ Bubble appears as a 46 pt floating window (above normal windows) at the top-right of the screen
- ✅ Bubble shows the correct count from saved data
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
- ⬜ After typing a task and moving away, keyboard focus returns to your previous app
- ⬜ Check / uncheck, double-click rename, right-click moves between tabs
- ⬜ Completed tab ‹ › history works
- ⬜ Right-click the bubble → Quit

Note anything that feels off. Timings (open delay 0.25 s, close delay 0.4 s, fade levels) are one-line changes at the top of `FloatingWidgetController.swift`.
