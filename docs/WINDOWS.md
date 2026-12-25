# macontrol on Windows

On Windows macontrol is `mctl.exe`: the terminal interface and the commands for agents. There is no window. The window is SwiftUI, which exists only on Apple's systems, and the terminal interface draws the same screens from the same models.

## What works

| | macOS | Windows |
|---|---|---|
| Overview, Disk Map (Sunburst, Treemap, Cosmos), Clean, History, Agent | Window and terminal | Terminal |
| Commands and MCP server for agents, rules file, undo | Yes | Yes |
| Duplicates, Startup, Memory | Window and terminal | Terminal |
| Uninstall, Debloat | Yes | No: what an app leaves behind is known for macOS app bundles only |
| Hardcore mode, administrator removals, restore points | Yes | No |
| Asking on the phone (`mctl ask`) | Yes | Not yet |

Everything goes to the Recycle Bin. Nothing is ever deleted for good.

## Install

Download the Windows zip from the [releases](https://github.com/Ege-BULUT/macontrol/releases), unpack it, keep its files together, and run `mctl tui` from that folder in Windows Terminal. It needs 64-bit Windows 10 (1809) or later. `mctl.exe` is not signed, so SmartScreen may ask on the first run. The zip brings the Swift and Visual C++ libraries it needs.

When it starts, and once a day after that, `mctl tui` reads the public list of macontrol's releases on GitHub. When a new version is out, the Overview says so: press `U`, then `y`. It is installed only if it is signed with macontrol's key. The files it replaces stay in the folder `previous` beside `mctl.exe` until the next update, which moves that folder to the Recycle Bin. `U` also has the switch that turns that off. The commands and the MCP server never use the network.

macontrol keeps its plans, rules file and undo journal in `%LOCALAPPDATA%\Macontrol`.

## How it differs inside

- **Scanning** reads folders in bulk (`FileIdBothDirectoryInfo`), names together with sizes, so most files are never opened. Size is what a file takes up on disk; hard links count once; files that live only in OneDrive count as 0 and are never downloaded; links and junctions are not followed.
- **Moving** renames the item into its drive's Recycle Bin and writes the record Explorer reads, so Explorer's Restore works too. The file is opened first and its identity compared with the scan; the same open handle is then renamed, so a path swapped in between cannot redirect the move.
- **Protected places** ([ProtectedPaths+Windows.swift](../Sources/Safety/Windows/ProtectedPaths+Windows.swift)): Windows itself, installed programs, every drive's own folders, your Desktop, Documents, Downloads and media folders as a whole, saved passwords and keys, and anything in a cloud folder unless you confirm it.
- **Clean** has a catalog of its own ([catalog-windows.json](../Sources/Cleaner/Windows/catalog-windows.json)): browser and package manager caches, crash dumps, shader caches, temporary files and what coding agents leave behind. The same checks apply: nothing changed in the last 10 minutes, nothing a running program has open.
- **Updating** checks an RSA signature over the zip with Windows' own cryptography, unpacks it with Windows' own `tar.exe`, and renames the old files aside, which Windows allows while `mctl.exe` runs. If one file can't be moved, all go back.
- **Startup** reads the `Run` keys and the two Startup folders, and switches an item with the value Task Manager uses (`StartupApproved`), so both always agree. It switches your own items only; the ones for every user need an administrator, and Task Manager has them. Store apps, scheduled tasks and services are not listed.
- **Duplicates** leaves out program folders (one with both `.exe` and `.dll` files in it, except Downloads and the Desktop) besides everything the Mac leaves out, and files that carry a data stream of their own besides the mark on downloads: a copy without it is not the same. Copies move one at a time under a lock file next to the journal, compared right before, so two `mctl` can't take one copy each.
- **Memory** asks an app to close, as its own close button does, and waits. It never ends a process. Terminals, and programs that run as an administrator while `mctl` does not, are listed without a tick box: closing a terminal ends whatever runs in it, and Windows lets no program close one with more rights.

## Build from source

Install [Swift 6.4 or later](https://www.swift.org/install/windows/) with its Visual Studio components, then:

```powershell
swift build -c release --product mctl
swift test
```

The Windows files are in the `Windows` folder of each module. `Package.swift` picks them on Windows and leaves them out on macOS.

## How it is tested

Every push builds and tests on Windows Server 2025 in GitHub Actions ([windows.yml](../.github/workflows/windows.yml)): real files moved to the Recycle Bin and back, found there by Explorer's own API, protected places, files in use, all screens, and `mctl tui` in a real console with keys, wheel and clicks. It has not been used by hand on a Windows 10 or 11 desktop yet.
