# Agent access

How programs such as Claude Code and Codex use macontrol, what they can do alone, and what only a person can.

## Pieces

- **`mctl`** (`Contents/Helpers/mctl` in the app): commands with `--json`. `mctl mcp` serves the same commands as MCP tools over stdio.
- **Sessions**: a plan is a JSON file in `~/Library/Application Support/Macontrol/sessions`. The app, `mctl tui` and the agent read and change the same file, so a tick on screen reaches the agent within a second and the other way round.
- **Agent screen** (⌘7) and **`mctl tui`**: every item with the agent's reason, what changes without it, how it comes back, and the disk before and after.
- **Spotlight**: `mctl spotlight` lights up one folder on the Disk Map, or opens an app in Uninstall, with a note.
- **Rules file**: the user's standing answers.

## Who may move what

| | Agent alone (`apply`) | Person (app, terminal UI, phone) |
|---|---|---|
| Safe | Yes | Yes |
| Safe with a caution (unidentified cache) | No | Yes |
| Review | Only if a rule says `allow` | Yes |
| Not in the catalog (`node_modules`, any path) | No | Yes |
| Manual, protected, in use, `never` | No | No |

Everything goes to the Trash and into the journal with the agent's name and reason. Hardcore mode and the administrator helper cannot be reached from `mctl`, `mctl tui` or a plan.

At the moment of the move, `AgentService` looks up the rule and safety level again from the catalog, reads the rules file again, and `Safety` checks each item's identity. What the session file says about an item is never used for that decision. An approval names the plan the person saw; if its revision or any of its items changed since, nothing moves.

An item can name the file it is a copy of (`--copy-of`, `copyOf` over MCP). `Safety` then compares the two, byte for byte, right before the move, and leaves the item where it is when they differ, or when the other file is gone or in the Trash. A plan that names a missing file as the one that stays is refused, and so is one in the Trash, or in a place that an agent may clean without asking, such as a cache.

`undo` puts back only what a plan moved, never what the person removed themselves.

## Rules file

`~/Library/Application Support/Macontrol/rules.txt`, opened from Settings. One rule per line:

```
never ~/projects             # nothing in this folder, even if I approve it by mistake
never xcode-derived-data     # nothing this catalog rule finds
ask user-app-caches          # ask me, even though it is Safe
allow claude-old-versions    # don't ask me about this Review rule
opencom name#1234 home=~/.opencommunicate-mac bin=/path/to/opencom
```

`never` wins over everything, also when a folder in the plan contains the named one. A line macontrol does not understand stops every plan until it is fixed: skipping it could drop a `never`. Clean, Uninstall, Duplicates and the Disk Map are the person's own work and do not read this file.

## Asking on the phone

With an `opencom` line, `mctl ask` sends the question through OpenCommunicate and waits. macontrol itself sends it and reads the answer, so an agent cannot report a yes that nobody gave. The message holds the agent's name, item names, kinds and sizes. Paths and reasons stay on the Mac.

## What this does not protect against

The guard is against mistakes: a confused agent, a wrong path, a stale plan. It is not a sandbox. A program running as you can delete your files without macontrol, edit the rules or session files, or type into a terminal running `mctl tui`. For that, limit the agent itself.

## Setting it up

On Windows the command is `mctl.exe` from the Windows zip, and the rules file is `%LOCALAPPDATA%\Macontrol\rules.txt`; the differences are in [WINDOWS.md](WINDOWS.md). On a Mac:

```sh
ln -s /Applications/Macontrol.app/Contents/Helpers/mctl ~/.local/bin/mctl
```

As an MCP server, the command is `mctl` with the argument `mcp`. For Claude Code:

```sh
claude mcp add macontrol -- /Applications/Macontrol.app/Contents/Helpers/mctl mcp
```

The skill is in `Contents/Resources/skills/macontrol`; copy or link that folder into your agent's skills folder.

A terminal needs its own Full Disk Access to see everything. `mctl status` says when it is missing.

## On a phone

The Android app has no `mctl`. An agent on your computer reaches it over a USB cable with `adb`, and starts here:

```sh
adb shell content read --uri content://dev.macontrol.agent/help
```

It can read sizes, what Clean found and the installed apps, and it can put a plan on the phone's screen. It cannot approve, move or undo anything: every item, Safe or not, waits for the button on the phone. There is no rules file. Whoever holds a computer that the phone trusts for USB debugging can also use `adb` to delete files without macontrol, so the same limit applies as above. More in [ANDROID.md](ANDROID.md).
