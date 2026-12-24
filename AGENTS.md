# For agents working on this repository

macontrol moves and deletes people's files. Read [CONTRIBUTING.md](CONTRIBUTING.md) and [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) before you change anything; this page is the short version. To *use* macontrol on a Mac, see [skills/macontrol/SKILL.md](skills/macontrol/SKILL.md) instead.

## Never

- Never run a build of this code against real files to try a removal. Tests use `TemporaryDirectory` and an injected Trash backend.
- Never move, delete, rename or change the flags of a file outside `Sources/Safety`. `SinkAuditTests` fails if you do; do not widen its allowlist to make a change pass.
- Never add a third-party dependency.
- Never add an `mctl` command, flag or MCP tool that takes a user's approval as an argument ([docs/AGENT-ACCESS.md](docs/AGENT-ACCESS.md)).
- Never show a window in a test. Use `SnapshotRenderer.offscreenWindow`.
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

## Changes

- A new safety check needs a test that fails without it. Name the bug it catches in the test's comment.
- A visible change needs a line in `CHANGELOG.md`, and light and dark snapshots in the pull request.
- A new screen or key goes in both the window and the terminal UI. Shared wording lives on the models.
- Commits: one step each, each builds, imperative subject.
