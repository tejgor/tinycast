# This fork

A personal fork of [abue-ammar/tinycast](https://github.com/abue-ammar/tinycast), built and installed
locally on one Mac. Everything in `AGENTS.md` still applies; this file only adds what is different here.

## Branches and remotes

- `origin` is `tejgor/tinycast`, `upstream` is `abue-ammar/tinycast`.
- `personal` is the working branch: every fork change is committed there. `main` stays a plain copy
  of upstream and is never committed to.
- See what the fork changes: `git log --oneline upstream/main..personal`.

## Building, installing, updating

`Scripts/update-fork.sh` is the only install path. It merges and builds in `build/update-worktree`
(a scratch git worktree), so a failure never touches `personal` or the installed app.

| Command | Does |
| --- | --- |
| `Scripts/update-fork.sh` | Fetches upstream, shows the new commits in a dialog, and on confirm merges into `personal`, builds Release, installs to `/Applications/Tinycast.app` and relaunches |
| `Scripts/update-fork.sh --rebuild` | Builds and installs what is **committed** on `personal`, without fetching. Use after committing a fork change |
| `Scripts/update-fork.sh --rollback` | Swaps the installed app with the previous build (`build/Tinycast-previous.app`) |

- Logs go to `build/update.log`.
- A notification says when an update or rebuild starts (after the confirm dialog), when it hands
  off to Claude Code and when that session finishes, and when the update ends.
- Notifications come from `build/Tinycast Update.app`, a helper the script builds from
  `Scripts/update-notifier.swift` on first use (and rebuilds when that file changes) so they carry
  Tinycast's icon; clicking one opens the log. It falls back to AppleScript's notification if the
  helper can't post.
- Upstream dropped `project.yml` for native Xcode folders and Swift packages, so nothing here runs
  XcodeGen any more: `Tinycast.xcodeproj` is edited by hand and finds Swift files by folder.
- A conflict, and a Release build the merge broke, go to a headless Claude Code session
  (`claude -p`) running in the scratch worktree, on the user's own subscription login:
  - `--restricted` confines its file tools to the worktree and ignores every settings file, so the
    merged code's hooks, MCP servers or permission rules never apply; `--strict-mcp-config` too.
  - Bash is limited to named commands: specific git subcommands (no `git *`, which would allow
    `git -c` and so anything), `xcodebuild`, and the repo's test, lint and check scripts.
    `git push` and git's `--output` are denied outright.
  - It is capped at `TINYCAST_UPDATE_CLAUDE_MAX_TURNS` turns (150) and stopped, with everything it
    started, after `TINYCAST_UPDATE_CLAUDE_TIMEOUT` seconds (1800).
  - It must end with `RESULT: resolved`, and the script then checks for itself that the merge is
    committed, no conflict markers remain, the tree is clean and the build passes. Anything less
    stops with nothing installed, the reason in the notification, and the attempt left in
    `build/update-worktree`. Transcripts are `build/update-claude-*.json`.
  - A session that can't sign in gets its own message, and how to authenticate is the user's call.
    An expired login is fixed by `/login` again or a long-lived token from `claude setup-token`.
    A future Claude Code that makes `--bare` the `-p` default is different: bare mode reads only
    `ANTHROPIC_API_KEY` or an `apiKeyHelper` from `--settings`, never the subscription login or its
    tokens, so it would need an API key, which bills at API rates.
  - `TINYCAST_UPDATE_CLAUDE=0` turns all of this off.
- If you are that session: you are resolving an upstream merge, so the instructions in your prompt
  and the rules in this file and `AGENTS.md` are the whole job. Keep upstream's change and re-apply
  the fork's intent on top of it.
- `lint.sh` needs Node. The script adds the newest nvm version to its own `PATH`, because nvm only loads in
  interactive shells.
- Each successful run pushes `personal` to `origin`.

## Identity

- Release builds use bundle id `com.tinycast.app.personal` (`TINYCAST_BUNDLE_IDENTIFIER` in
  the project-level Release configuration of `Tinycast.xcodeproj/project.pbxproj`, the fork's only
  change to that file, so put it back after taking upstream's copy). Any id other than
  upstream's stable or beta one resolves to `ReleaseChannel.development`, which is what keeps the
  built-in updater from replacing this fork with an upstream release. Do not change it back.
- Upstream moved to `com.abueammar.tinycast`; its one-off `BundleIdentifierMigration`, since removed,
  only touched ids under upstream's old prefix and left this one alone. Two lines keep the old id working: one in
  `AppPaths.configFolderName` keeps the `tinycast-personal` settings folder, and one in
  `AppIndex.suggestions` keeps the running app out of its own suggestions.
- Signed with the self-signed `Tinycast Self-Signed` identity in the login keychain (`docs/signing.md`).
  Keeping the identity and bundle id fixed keeps macOS permissions across rebuilds.
- Data lives under `~/Library/Application Support/com.tinycast.app.personal/` (notes in `Notes/`),
  and the settings file is `~/.config/tinycast-personal/settings.json`.

## Fork changes so far

- Personal bundle id and `Scripts/update-fork.sh`.
- `CLAUDE.md` stays although upstream deleted it, because it is what loads this file.
- ⌘↑ / ⌘↓ jump between sections in ⌘K action menus (`RootPaletteView.moveMenuSection`).
- Markdown tables in Notes render as a grid (`NoteMarkdown.Table`, `NoteTableGrid`, notes docs).
- Claude models (the Claude Code route) search the web while Settings → AI → Web Search is on,
  with Claude Code's own WebSearch and WebFetch and no other built-in tool (`InstalledCLIProvider`,
  `InstalledAIStreamDecoder`, `AIModelCapabilities.claudeCommand`).
- Notes lays out the whole note rather than letting TextKit 2 estimate off-screen heights, which
  made a long note's height (and the scroller) jump while scrolling (`NoteTextView.setFrameSize`,
  `NoteMarkdownRenderer.invalidateLayout`).
- File Search phase 1: `.gitignore` / `.ignore` / `.rayignore` obeyed (Use ignore files in its
  settings), more default exclusions, and ranking that weighs personal folders, recency, files opened
  from Tinycast and depth, for name hits and upstream's through-folder hits alike
  (`FileSearchIgnoreRules`, `FileSearchUsage`, `FileSearchQuery`, `FileIndex.Lift`; the crawl and
  ranking parts live in upstream's `Sources/FileIndexing/`). The fork's Include hidden files gave way to upstream's
  (`fileSearchIncludesHiddenFiles`); `FileSearchHiddenFilesMigration` carries the old toggle over and
  is deleted after one release.
- A Table button in the Notes formatting bar inserts an empty three-column table
  (`NoteEditAction.insertTable`); the minimum note window grew from 440 to 470 points to fit it.
- Notes behaves more like Raycast Notes (see `docs/features/notes.md`):
  - the ⌘K panel toggles upstream's window fitting (`NotesCoordinator.fitsWindowToNote`, which
    replaced the fork's own hand-sized-window flag), and planned edits such as
    Return in a list scroll the caret into view;
  - ⌘L link, ⇧⌘S strikethrough, ⌘↵ checkbox, ⌘[ / ⌘] history (`NoteHistory`), ⌘+ / ⌘− / ⌘0 zoom,
    Duplicate Note, Delete All Notes (the fork's click-to-toggle count gave way to upstream's
    footer, which shows words and characters together);
  - Settings → Notes → Escape Key Loses Focus (fork-only, not in backups). The fork's Show Notes
    Button in Menu Bar gave way to upstream's Show in Menu Bar; `NotesMenuBarButtonMigration` carries
    the old toggle over and is deleted after one release.
  - pins (⇧⌘P, ⌘1–⌘9), a browser with Pinned/Notes sections and "Opened … • N characters" rows, and a
    ⌘K action panel (`NoteActionsWindowController`) with copy/export as Markdown, HTML or plain text
    (`NoteExport`), deeplinks (`NoteDeepLink`, `tinycast://notes/open?id=…`, routed by one branch in
    `DeepLinkCoordinator.open` beside upstream's `tinycast://note/…`), duplicate and delete all.
  - Device-local Notes state lives in `NotesLocalState` (one `AppCore` line), not in `AppSettings`.
- Calculator date phrases Raycast answers (`CalcDatePhrases`, see `docs/features/calculator.md`):
  holidays, `time until`, workday counts, spans like `3 march to 30 may`, `what day is`, week numbers,
  `days in`, `in 45 days`, `2h 30m`. In `Packages/CalculatorEngine`, tested by its
  `DatePhrasesTests`. Upstream's own date grammar now overlaps it: `CalcDateFacts` answers first, `CalcHolidays` keeps the holidays it knows,
  and a span of up to 31 days reads in days as upstream's does.
- Pinned Calculator History entries that are answered live (`CalculatorPinStore`, `CalculatorPinning`,
  ⌘. on a card or entry). Pins live in `calculator-pins.json` and are not in backups.
- Settings → General → Transparency thins upstream's `Theme.Colors.panelScrim` over the launcher's
  (compact bar included) and the note window's glass: 0% (default) is upstream's full tint, 100% bare
  glass (`AppSettings.paletteTransparency`, `appearance.transparency` in `settings.json`; not in
  backups).
- Caffeinate, Caffeinate For and Decaffeinate (`Features/KeepAwake/`, `docs/features/keep-awake.md`)
  replace the Raycast Coffee extension, which upstream's removal of Raycast extensions ended.

## Adding a feature without making merges painful

Upstream ships almost daily, so every edit to a shared file is a future merge conflict.

- Prefer new code in its own feature folder, and keep edits to shared files (`AppCore`, `AppIndex`,
  `CommandCatalog`, settings panes) to a few added lines.
- Fork tests go in files of their own beside upstream's suites (`Tests/TinycastTests/Features/<Area>/`,
  as `<Suite>+<Topic>.swift` extending one, or a package's own `Tests/`), so upstream's rewrites of its own test files rarely conflict.
- Never commit a re-sort or reformat of an upstream file. `Scripts/sync-strings.sh` re-sorts all of
  `Localizable.xcstrings`; restore the file and insert only the new entries (translated into every
  language the catalog has) as text in the existing order.
- A new setting can go in `SettingsBackupCoverage.deliberatelyExcluded` instead of `SettingsBackup`
  when it is fork-only, which keeps it out of upstream's backup code.
- Docs and tests follow `AGENTS.md`: update the feature doc, run the suites
  (`xcodebuild test`, see `docs/testing.md`), `./Scripts/lint.sh`, and build Debug with no new
  warnings before committing.

## Known quirks

- `IconCacheTests` can fail under the full parallel suite and passes alone; it is not a regression.
- The machine has Xcode 27 while upstream documents Xcode 26; builds are fine.
- To check drawing changes without the app, have a throwaway test in `NotesEditorTests` build an
  `EditorFixture` and save its view with `cacheDisplay` to a PNG under `temporaryDirectory`.
