# For agents working on this repository

macontrol moves and deletes people's files. Read [CONTRIBUTING.md](CONTRIBUTING.md) and [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) before you change anything; this page is the short version. To *use* macontrol on a Mac, see [skills/macontrol/SKILL.md](skills/macontrol/SKILL.md) instead.

## Never

- Never run a build of this code against real files to try a removal. Tests use `TemporaryDirectory` and an injected Trash backend.
- Never move, delete, rename or change the flags of a file outside `Sources/Safety`. `SinkAuditTests` fails if you do; do not widen its allowlist to make a change pass. On Android the same holds for the `safety` package and `SinkTest`.
- Never add a third-party dependency. The Android app may use AndroidX, nothing else.
- Never add an `mctl` command, flag or MCP tool that takes a user's approval as an argument ([docs/AGENT-ACCESS.md](docs/AGENT-ACCESS.md)).
- Never show a window in a test. Use `SnapshotRenderer.offscreenWindow`. Start an emulator with `-no-window`.
- Never put a new catalog path outside `PatternValidator`'s folders without saying in the pull request why it is safe.

## Build and test

```sh
swift build
swift build --build-tests
swift test --skip-build --filter '^SafetyTests\.'      # one target; run several side by side
.build/debug/Macontrol --snapshot /tmp/shots           # every screen, light and dark, demo data
.build/debug/mctl help
```

`MacontrolUITests` takes a few minutes; the rest take seconds.

The Android app: `cd android && ./gradlew :app:testDebugUnitTest :app:assembleDebug`. Try removals on an emulator with files you made, never on someone's phone.

## Where things are

| Folder | What |
|---|---|
| `MacontrolCore` | Shared types: scan tree, volume, file identity |
| `ScanEngine` | Walks and measures |
| `Safety` | The only code that moves or deletes; the journal behind Undo |
| `Cleaner` | The cleanup catalog (`Resources/catalog.json`) and its guards |
| `Uninstaller` | Apps, leftovers, Apple's optional apps |
| `AgentKit` | Plans, the user's rules, what grew |
| `mctl` | Commands and MCP server, from one table in `Commands.swift` |
| `*/Windows` | The Windows half of a module, left out on macOS ([docs/WINDOWS.md](docs/WINDOWS.md)) |
| `MacontrolUI` | The app's screens and models; `Terminal/` draws the same models as text |
| `android/` | The Android app in Kotlin, with the same parts under the same names ([docs/ANDROID.md](docs/ANDROID.md)) |

## Changes

- A new safety check needs a test that fails without it. Name the bug it catches in the test's comment.
- A visible change needs a line in `CHANGELOG.md`, and light and dark snapshots in the pull request.
- A new screen or key goes in both the window and the terminal UI. Shared wording lives on the models.
- Cosmos is drawn twice, in Swift and in Kotlin, and must look the same. After a change to one, change the other and run `CosmosAndroidTests` with `MACONTROL_WRITE_COSMOS=1`, then `CosmosTest`.
- The demo on the site (`site/demo`) runs the Kotlin map code. After a change to it, run `scripts/demo/build.sh` and `node scripts/demo/check.mjs`, and commit `site/demo/engine.js`. If Cosmos looks different after it, run `scripts/demo/movie.sh` too: it films Cosmos for the site and the README.
- To try the Mac app without touching a file, start it with `--demo`.
- Commits: one step each, each builds, imperative subject.
