# Keep awake

Fork-only. **Caffeinate**, **Caffeinate For** and **Decaffeinate** keep the Mac and its display from
idling to sleep. They replace the Raycast Coffee extension, which stopped running when upstream
removed Raycast extension support.

## Invariants

- **One activity at a time, owned by `KeepAwakeCoordinator`.** Every start ends the previous one, so
  Decaffeinate always stops everything these commands started.
- **It never outlives Tinycast.** The hold is a `ProcessInfo` activity inside the app, not a
  `caffeinate` process, so quitting, crashing or updating Tinycast lets the Mac sleep again. Nothing
  is saved or resumed at launch.
- **A timer counts time asleep.** It runs on the continuous clock, so closing the lid midway doesn't
  push the end back.
- **A misread time never starts a timer.** `KeepAwakeDuration` answers only when Hours and Minutes add
  up to between a second and 366 days; anything else puts the caret back in Hours.

## How it is put together

| Piece                               | Holds                                                                     |
| ----------------------------------- | ------------------------------------------------------------------------- |
| `Model/KeepAwakeState.swift`        | the state, how it is worded, and how the two fields are read              |
| `KeepAwakeCoordinator.swift`        | the activity, its timer, the HUD and the launcher status                  |
| `KeepAwakeArgumentsAccessory.swift` | the inline Hours and Minutes fields in root search                        |

The status is the Caffeinate row's subtitle (`AppIndex.setSubtitle(_:for:)`): "Caffeinated" or
"Caffeinated until 17:30". It states the end rather than a countdown, so nothing ticks.

The commands are plain `CommandID`s in Settings › Commands, so they take aliases and shortcuts.
Caffeinate For's shortcut opens root search on its fields. Its deeplink takes the same two by name:
`?arguments={"hours":"1","minutes":"30"}`.
