# Changelog

What changed in each release. Releases before 1.0 are previews.

## 0.5.1, 25 December 2026, preview

### Changed

- macontrol looks for a new version every time it opens, not only once a day. While it stays open it still looks once a day. The switch in Settings, or under `U` in the terminal, turns both off.

### New

- [A demo in the browser](https://macontrol.vercel.app/demo/): a desktop with a made-up disk, where every removal scene can be watched without touching a file.
- `Macontrol --demo` opens the Mac app on sample data. Everything can be pressed, and no removal reaches a real file.

## Android 0.6.0, 25 December 2026, preview

What you move to the Trash leaves Cosmos in style on the phone too.

### New

- macontrol looks for a new version every time you open it, not only once a day. The switch at the foot of the Overview turns that off.
- In Cosmos, what you move to the Trash gets the same last scenes as on the Mac: a press for a box, movers for a room, wreckers for a building, a laser for a city, a country or a continent, a fleet for a planet, a machine moon for a sun, a visitor for a star system and a cat for a galaxy. What is left then takes the free space.
- The scene starts when the review sheet is closed and at least half of the map is on the screen, so one that begins far down the list waits for you to scroll up. A tap ends it. With animations turned off in Android's settings there is none.

### Fixed

- A screen reader said the folder's old size on the map after a removal.

## 0.5.0, 25 December 2026, preview

What you move to the Trash leaves the Disk Map's galaxy view in style, and that view no longer crashes at its edge.

### New

- In Cosmos, everything you move to the Trash has a last scene, in the size of the place it is. A hydraulic press crushes a box. Movers empty a room before its walls fall in. A wrecking ball and a saw bring down a building, and a vacuum cleaner takes the rubble. A laser from your ship hits a city, a country or a continent. A fleet surrounds a planet, a machine moon blows up a sun, an old visitor folds up a star system, and a cat pushes a galaxy off the screen. What is left then takes the free space.
- The scene starts when you close the review sheet. A click ends it, and so does any key in the terminal. With Reduce Motion on there is none. It is the same in the Mac app, in the terminal and in `mctl.exe`.

### Fixed

- The Mac app crashed when the pointer touched the right or lower edge of the Disk Map's galaxy view, at every level from galaxies to rooms. It depended on the size of the window, and was so since that view came in 0.2.0.

### Known limits

- The same as in 0.4.0. The phone app has no scenes yet.

## 0.4.0, 25 December 2026, preview

macontrol updates itself, on a Mac and on Windows. Install this version by hand once more; the next one comes on its own.

### New

- When a new version is out, the Mac app says so at the foot of its sidebar. "Update and Reopen" downloads it, checks that it is signed with the certificate of the running app and is the version the release names, swaps the app and opens it again. If anything does not match, nothing changes.
- `mctl.exe`: the same on the Overview, under `U`, after a `y`. The files it replaces stay in a folder `previous` beside it.
- macontrol used no network until now. It now reads the public list of its releases on GitHub once a day. The request names macontrol and nothing else. A switch in Settings (`U` in `mctl.exe`) turns it off, and nothing is downloaded before you press the button. No command and no agent can start an update.
- `mctl.exe` knows its own version (`mctl version`).

### How it was tested

- A signed test build that called itself 0.2.9 found 0.3.0 on GitHub, downloaded it and put it in its place in Applications, on one Mac. The result was the published 0.3.0 with a valid signature. The step from this version to the next one can only be seen when there is a next one.
- Packages with a false signature, changed contents or an older version under a new name are refused, on a Mac and on Windows Server 2025.

### Known limits

- The same as in 0.3.0. Updating `mctl.exe` has been tested by programs on Windows Server 2025, not by a person on Windows 10 or 11.

## Android 0.5.0, 25 December 2026, preview

### New

- The Overview says when a new version is out. "Update" downloads it and hands it to Android, which takes it only with the signature of the installed app and asks you before it installs. The first time, Android also asks whether macontrol may install apps.
- For this the app now has the internet permission. It reads the public list of its releases on GitHub once a day, and the request says nothing about you or the phone. A test fails if any other part of the app uses the network. The switch is at the foot of the Overview.

### How it was tested

- On an emulator with Android 16, a signed build that called itself 0.3.9 found 0.4.0 on GitHub and updated itself to it. Saying no in Android's question changes nothing.

## 0.3.1, 25 December 2026, preview

### Fixed

- A click on a section in the sidebar of the Mac app did nothing, seen on macOS 27.2. It was so in 0.2.0 too. The View menu and its keys (⌘1 to ⌘0) were not affected.

### Known limits

- The same as in 0.3.0. The terminal and `mctl.exe` have not changed.

## 0.3.0, 25 December 2026, preview

Three new sections for the Mac app, the terminal and Windows: Duplicates, Startup and Memory. They come after the sections you know, so every key stays where it was.

### New

- Duplicates (⌘8): finds files that hold exactly the same bytes, in your home folder or a folder you pick (`f` in the terminal, then type or paste its path). Nothing starts ticked, and the last copy of a file can't be ticked. Right before a copy moves it is compared, byte for byte, with the one that stays; if that one changed or went away, nothing moves. A file in the Trash, or in the recycle bin of a network disk, never counts as the copy that stays. If that copy goes while the other one moves, the other one is put back. Two macontrols at the same time can't take one copy each. Stop ends a long comparison, and what has not moved yet stays. What could not be read is counted and said. Files that are only in the cloud, apps and their parts, caches, hidden folders, folders with a Git repository and your Library are left out: reading the first would download them, and a missing file breaks something in the others.
- Startup (⌘9): the programs that start on their own, with a switch. On a Mac the switch is launchd's own, on Windows it is the one Task Manager uses, so nothing is deleted and either system can turn it back on. What needs an administrator is listed and left to System Settings or Task Manager.
- Memory (⌘0): what holds the memory, and a way to quit the apps you tick. Apps are asked to quit, never forced. There is no "free up memory" button: emptying what the system keeps ready makes a computer slower, not faster.
- `mctl duplicates`, `mctl startup` and `mctl memory`, also over MCP. They only look: an agent can put a copy in a plan and name the file that stays (`--copy-of`), and the two are compared again right before the copy moves. It can't switch a startup item or quit an app.

### Fixed

- Terminal: after a second scan in Clean, the footer went on "working out what this frees" for ever.
- Terminal: a double click on "Remove from iCloud Drive on every device", in the Disk Map's question, could also answer it: "Move to Trash" appeared right under the pointer. The button now has its place from the start, and is off until the box is ticked.
- The second half of a double click on "Move to Trash" could close the result before anyone read it, and in the terminal press Stop. In the terminal, `y` counts only once the question was drawn, and in a window too small to show anything no key but `q` does something.
- The result of a removal with thousands of items no longer freezes the window.
- Terminal: when nothing moved, the result no longer says to empty the Trash.
- Clean, after a permanent deletion: the note on space that snapshots still hold went away while the result was still open.
- Undo works on disks with ExFAT or FAT, such as most USB sticks. It used to fail there and leave the files in that disk's Trash.
- An approval of a plan counts for exactly the items on the screen. A program that changed the plan's file without raising its revision could get another item approved.
- A plan that opened by itself put its "Move to Trash" where Clean has its own button, so a click meant for Clean could approve it unread. The button now waits a moment for each plan.
- A plan that takes longer than ten minutes to carry out is no longer taken for an abandoned one, which a second approval could start again.

### How it was tested

- 747 automated tests on a Mac, with temporary folders and made-up programs. The new sections have only read a real Mac's startup items and memory: no real item was switched and no real app was quit.
- 26 automated tests on Windows Server 2025. They switch startup entries off and on in a registry key of their own, find copies, and read the real startup list and memory.
- The release build was signed and checked with `codesign`. Nobody has clicked through the new sections in the real window yet.

### Known limits

- Duplicates has not been tried on network shares or with files in a real iCloud Drive.
- The administrator helper has not run as root yet (T-0078). Treat administrator removals as the least tested part of this preview.
- Of the Debloat profiles only Xcode's was checked against a real install. The content of the others does not start ticked.
- `mctl.exe` has not been used by hand on a Windows 10 or 11 desktop yet, and it is not signed.
- The Mac app is Apple Silicon only. Requires macOS 14 or later. Not notarized: the first launch needs Open Anyway.

## Android 0.4.0, 25 December 2026, preview

Duplicates, Startup and Memory on the phone. If you use 0.3.0, please update: there, a double tap could confirm a removal nobody had read.

### New

- Duplicates, in Clean: finds files of 100 KB and more that hold exactly the same bytes. Nothing starts ticked, and the last copy of a file can't be ticked. Right before a copy moves it is compared, byte for byte, with the one that stays.
- Startup and Memory, in Apps: which apps start with the phone, and what holds the memory. Android lets no app switch off the start of another one or close it, so macontrol opens the page where you can. See `docs/ANDROID.md`.

### Fixed

- On a phone held sideways, with a short screen or large display size, a double tap on "Review…" could also press "Move to Trash" or, in hardcore mode, "Delete Permanently", because that button came up under the finger. Every such button now waits a moment.
- A file that changed at the last moment and could not go back to its place was called partly deleted, without Undo. It lies whole in the Trash, and Undo puts it back. An empty Trash no longer shows "35 B".
- Two fingers on Cancel and on "Delete Permanently" (or "Empty Trash") at the same moment deleted after the Cancel. Cancel now wins.
- In a low window, such as half of a small phone's screen with larger text, the question showed none of the items and its buttons had no words. It scrolls with the list now. In half a screen the list beside the Disk Map had no room for names; it is below the map there. The size in the middle of a small Sunburst was cut off before its unit.
- When Empty Trash was interrupted, History offered to put back half a folder as if it were whole. It says "Partly deleted" now. Files on a memory card that was taken out meanwhile are no longer called deleted.
- An agent's plan could offer the photos you received in WhatsApp, by naming their folder or one around it.
- Clean ticked folders named "cache" and called them Safe, also outside `Android/media`, where apps have their own folders. One can be part of a backup of yours, so those wait for you now.
- With two apps of the same name, "Show App" on the Disk Map could open the other one.
- A finger held on the Disk Map while it flies to another folder put something from the folder before into the Discard Pile.
- The second half of a double tap on "Move to Trash" could press Stop, or close the result before anyone read it.

### How it was tested

- 66 automated tests, and the screens on an emulator with Android 16. An app that was force stopped did not start with the phone; one with its background use turned off still did, and macontrol says so.
- Nobody has tried it on a real phone yet.

## Android 0.3.0, 25 December 2026, preview

The first version for phones, with a version number of its own. The Mac and Windows downloads stay at 0.2.0.

### New

- macontrol on Android 11 and later: Overview, Disk Map with Sunburst, Treemap and Cosmos, Clean, Uninstall, Debloat, History with undo, hardcore mode, and plans from an agent on your computer over USB. It keeps a Trash of its own, because Android has none that apps share. See `docs/ANDROID.md`.

## 0.2.0, 24 December 2026, preview

macontrol can now fly through your disk, work with coding agents, run in a terminal (on Windows too), delete permanently, remove what belongs to the system, and take Apple's optional apps off your Mac. Everything still goes to the Trash unless you turn on hardcore mode.

### New

- Cosmos, a third view on the Disk Map beside Sunburst and Treemap: folders are places, from galaxies, star systems and planets down to cities, buildings, flats and rooms. What you see from outside is what you find inside. A click goes in, and a button on the label adds a thing to the Discard Pile.
- Opening or leaving a folder on the Disk Map now flies there in every view: what you clicked grows until it fills the map, and going up plays the same way back. With Reduce Motion on, the map just changes.
- `mctl`, a command line tool inside the app, for coding agents and terminals: find what fills the disk, plan a cleanup with a reason for every item, move Safe items to the Trash, undo. `--json` on every command, and `mctl mcp` for MCP clients. See `docs/AGENT-ACCESS.md`.
- Agent, a new section (⌘7): plans agents prepared, with why each item was chosen, what changes without it, how to put it back, and the disk before and after. Only you can approve Review items and anything outside the catalog.
- A rules file for agents, opened from Settings: `never`, `ask` and `allow` lines, and an optional line that lets agents ask you on your phone through OpenCommunicate.
- Spotlight: an agent can point at one folder on the Disk Map, or one app in Uninstall, with a note.
- `mctl tui`: the app's seven sections in a terminal, for the mouse and the keyboard, with the three Disk Map views and the flights between folders. Hardcore mode and administrator removals stay in the app.
- Clean finds what coding agents leave behind: old Claude Code versions (the two newest stay), Playwright and Puppeteer browsers, uv's cache and Hugging Face downloads. Claude Code and Codex conversations are listed but never cleaned.
- Windows: `mctl.exe` brings the terminal interface and the agent commands to Windows 10 and 11, with a cleanup catalog of its own. Everything goes to the Recycle Bin, and Explorer can restore it. No window, Uninstall, Debloat or hardcore mode there. See `docs/WINDOWS.md`.
- `mctl projects` finds dependencies, build output and git worktrees in project folders, and `mctl grew` shows which folders grew since the last look.
- History names the agent and its reason for items an agent proposed.
- Hardcore mode: a checkbox in the toolbar on every screen. Off, the default at every launch, removals go to the Trash. Turning it on opens a warning you confirm first, and a red banner stays on every screen while it is on. Every permanent removal still has its own confirmation, with a red "Delete Permanently" button that Return never presses.
- Some items go to the Trash even in hardcore mode: anything in iCloud Drive or another cloud folder, and your notes, contacts, calendars, Safari data and iPhone and iPad backups. The confirmation lists them apart, with the reason.
- Restore point: the hardcore confirmations in Clean, Uninstall and the Disk Map can make a Time Machine local snapshot first. It is never automatic, and it is offered only for items on the startup disk.
- Administrator removals: Clean, Uninstall and Debloat can now remove items owned by the system, such as Apple's App Store apps and leftovers in `/Library`. macOS shows one administrator password dialog per removal, and a helper inside the app checks every item again as root before it acts. The Disk Map still marks these items "Needs admin".
- Debloat, a new section (⌘5): remove Apple's optional apps (Xcode, GarageBand, Logic Pro, MainStage, iMovie, Pages, Numbers, Keynote, Final Cut Pro, Motion, Compressor) with the content they install. No app starts ticked. For Xcode, its simulator runtimes are deleted first, with Xcode's own tool.
- Apps that are part of macOS say why macOS keeps them. An expert guide explains how to remove them yourself in Terminal, with the risks, and how to undo it. macontrol never removes them.
- History shows permanent deletions, partly deleted batches and restore points.

### Changed

- Releases are signed with the macontrol certificate instead of ad hoc, so macOS should keep your Full Disk Access grant through future updates. Updating from 0.1.x asks for it one more time.
- History moves to ⌘6.
- Uninstall shows each app's file name instead of its localized name for apps macOS doesn't protect: asking macOS for the localized name registered every scanned bundle with LaunchServices.

### Fixed

- A Trash result where nothing moved no longer says the items stay in the Trash.

### How it was tested

- 638 automated tests on a Mac, including an attack suite that tries link swaps, hostile names, replayed helper results and rewritten requests against the permanent remover and the administrator helper. The helper's tests run it as the current user on temporary folders. Three of them are skipped on macOS 27, and one checks less there, because macOS 27 no longer gives a test what they read.
- 15 automated tests on Windows Server 2025, with real files moved to the Recycle Bin and back, and `mctl tui` in a real console.
- The Xcode profile was checked against a real Xcode 26.6 install on macOS 26.6. The simulator runtime step was run only with `--dry-run`.
- The release build was signed, checked with `codesign`, and drew every screen without a window. Nobody has clicked through it yet.

### Known limits

- The administrator helper has not run as root yet. The first real run, with an administrator password on a real Mac, is the next verification step (T-0078). Until then, treat administrator removals as the least tested part of this preview.
- The Debloat profiles for GarageBand, Logic Pro, MainStage, iMovie, Pages, Numbers, Keynote, Final Cut Pro, Motion and Compressor are not checked against real installs yet, so none of their content starts ticked.
- Debloat's hardcore confirmation has no restore point box yet, and its "Frees up to" includes simulator runtimes that are listed only in its notes (T-0086).
- A hardcore confirmation's title counts items that still go to the Trash, such as your Safari data. The list shows them apart, under "Moved to the Trash" (T-0085).
- Items the helper moved to the Trash can't be put back from History. Drag them back from the Trash in Finder, which may ask for your password.
- That Full Disk Access survives an update is checked against the signature macOS stores, not yet through a real update.
- `mctl.exe` has not been used by hand on a Windows 10 or 11 desktop yet, and it is not signed.
- The Mac app is Apple Silicon only. Requires macOS 14 or later. Not notarized: the first launch needs Open Anyway.
- While an iOS Simulator is running, Clean skips the caches it cannot inspect.

## 0.1.1, 24 September 2026, preview

### New

- Uninstall: sort the app list by name (A to Z, Z to A), date added (newest or oldest first) or size (largest or smallest first). Date added is when the app arrived in its folder, or its creation date when that is missing. Under a size sort, apps are measured in the background, 3 at a time.
- Uninstall: filter All, User or System, with a count on each. System means Apple's apps (`com.apple.*`) and the sealed system apps. The filter works together with search.
- The chosen sort and filter are kept between launches. Keyboard: ⌥⌘1 to ⌥⌘3 pick the filter, ⌃⌥⌘1 to ⌃⌥⌘6 pick the sort.

### Changed

- Each filter has its own empty state, with a Show All Apps button. Empty states now fill the pane, so the search field stays at the top.

### Fixed

- An app whose size walk was cancelled (its row scrolled away, or you left the size sort) is measured again, instead of staying last with no size.

## 0.1.0, 23 September 2026, preview

The first preview: disk cleanup and disk space visualization in one native macOS app.

### What works

- Overview: disk usage at a glance, with a Full Disk Access onboarding that continues by itself once access is granted.
- Disk Map: sunburst and treemap, drill into any folder, breadcrumbs and back and forward, inspector, Reveal in Finder, Quick Look, and a Discard Pile to stage items before removing them.
- Clean: caches, logs and developer data from a validated catalog. Each item is labelled Safe, Review or Manual, and only Safe items are preselected. Anything changed in the last 10 minutes or held by a running app is skipped.
- Uninstall: apps with their leftovers, matched by bundle identifier with evidence. Data shared with another app is never preselected.
- History: every removal is journaled and can be put back.
- Scanning: a parallel `getattrlistbulk` engine. Hard links and clones count once, so totals match the ground truth exactly.

### Safety

Everything goes to the Trash. Protected locations (your documents, keychains, cloud drives, system folders) are refused. Items are checked again right before they move, so a file swapped for a link after the scan is not touched.

### Known limits

- `mctl.exe` has not been used by hand on a Windows 10 or 11 desktop yet, and it is not signed.
- The Mac app is Apple Silicon only. Requires macOS 14 or later.
- Not notarized: the first launch needs Open Anyway.
- Ad hoc signed, so Full Disk Access has to be granted again after installing a new version.
- Root-owned items and Apple's App Store apps (GarageBand, iMovie, iWork) are marked "Needs admin" and cannot be removed yet.
- While an iOS Simulator is running, Clean skips the caches it cannot inspect.
