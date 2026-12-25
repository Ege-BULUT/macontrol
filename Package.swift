// swift-tools-version: 6.2
import PackageDescription

// UI code defaults to the main actor. Core modules do not: their scan and file work must
// never land on the main thread by accident (docs/ARCHITECTURE.md, "Concurrency").
let mainActorByDefault: [SwiftSetting] = [.defaultIsolation(MainActor.self)]

// Windows gets `mctl` with its terminal interface: the scanner, the Recycle Bin and the terminal have their own files in
// a `Windows` folder of each module; the window, uninstalling and everything as administrator stay on macOS
// (docs/WINDOWS.md). The manifest runs on the machine that builds, so this is the system built for.
#if os(Windows)
let isWindows = true
#else
let isWindows = false
#endif

/// What one module leaves out: its `Windows` folder on macOS, and on Windows these files.
func leavingOut(_ onlyOnMac: String...) -> [String] { isWindows ? onlyOnMac : ["Windows"] }

let windowsTargets: [Target] = [
    .testTarget(name: "WindowsTests", dependencies: ["MacontrolCore", "ScanEngine", "Safety", "Cleaner", "AgentKit", "MacontrolUI", "mctl"]),
]

let macTargets: [Target] = [
    // Installed apps, leftovers, uninstall plans.
    .target(
        name: "Uninstaller",
        dependencies: ["MacontrolCore", "ScanEngine", "Safety"],
        resources: [.copy("Resources/apple-apps.json")]
    ),
    .executableTarget(name: "Macontrol", dependencies: ["MacontrolUI", "Safety"], swiftSettings: mainActorByDefault),
    // Command-line scanner for research/bench/run.sh.
    .executableTarget(name: "mcscan", dependencies: ["ScanEngine"]),
    // Runs as root for one checked request, started by the app through the admin dialog.
    .executableTarget(name: "PrivilegedHelper", dependencies: ["MacontrolCore", "Safety"]),

    .target(name: "TestSupport", path: "Tests/TestSupport"),
    .testTarget(name: "MacontrolCoreTests", dependencies: ["MacontrolCore", "TestSupport"]),
    .testTarget(name: "ScanEngineTests", dependencies: ["ScanEngine", "TestSupport"]),
    .testTarget(name: "SafetyTests", dependencies: ["Safety", "TestSupport"]),
    .testTarget(name: "CleanerTests", dependencies: ["Cleaner", "TestSupport"]),
    .testTarget(name: "AgentKitTests", dependencies: ["AgentKit", "mctl", "TestSupport"]),
    .testTarget(name: "UninstallerTests", dependencies: ["Uninstaller", "TestSupport"]),
    .testTarget(
        name: "MacontrolUITests",
        dependencies: ["MacontrolUI", "TestSupport"],
        swiftSettings: mainActorByDefault
    ),
    // Hostile fixture trees driven through every destructive path (T-0052).
    .testTarget(
        name: "SafetyAttackTests",
        dependencies: ["MacontrolCore", "ScanEngine", "Safety", "Cleaner", "Uninstaller", "MacontrolUI", "TestSupport"]
    ),
]

let package = Package(
    name: "macontrol",
    platforms: [.macOS(.v14)],
    products: (isWindows ? [] : [
        .executable(name: "Macontrol", targets: ["Macontrol"]),
        .executable(name: "mcscan", targets: ["mcscan"]),
        // The privileged helper, bundled as Contents/Helpers/macontrol-priv (docs/DESIGN-debloat.md section 3).
        .executable(name: "macontrol-priv", targets: ["PrivilegedHelper"]),
    ]) + [
        // The command line tool for agents and terminals, bundled as Contents/Helpers/mctl. Not "macontrol": on a
        // case-insensitive disk that is the same file as the app's own executable.
        .executable(name: "mctl", targets: ["mctl"]),
    ],
    targets: [
        // Shared model: file identity, the scan tree, sizes, permission probe.
        .target(name: "MacontrolCore", exclude: leavingOut("SystemIntegrity.swift")),
        // All sizing: tree scans, item measurement, "frees now" estimates, volume stats.
        .target(
            name: "ScanEngine", dependencies: ["MacontrolCore"],
            exclude: leavingOut("BulkReader.swift", "FolderWalk.swift", "MeasureSink.swift", "ReclaimSink.swift", "Selection.swift", "TreeSink.swift")
        ),
        // All file mutation: protected paths, Move to Trash, undo journal.
        .target(
            name: "Safety", dependencies: ["MacontrolCore"],
            exclude: leavingOut(
                "PrivilegedExecutor.swift", "PrivilegedLauncher.swift", "PrivilegedRequest.swift", "PrivilegedRouting.swift", "PrivilegedScope.swift",
                "ProtectedLocations.swift", "ProtectedPaths.swift", "RemovalEngine.swift", "RestorePoint.swift", "TrashBatch.swift", "TrashService.swift"
            )
        ),
        // Cleanup catalog and junk scan.
        .target(
            name: "Cleaner",
            dependencies: ["MacontrolCore", "ScanEngine", "Safety"],
            exclude: leavingOut("Resources/catalog.json", "MemoryReading+Mac.swift", "ProcessSnapshot+Mac.swift"),
            resources: [.copy(isWindows ? "Windows/catalog-windows.json" : "Resources/catalog.json")]
        ),
        // What agents plan and people approve: shared sessions, the user's rules, what grew (docs/AGENT-ACCESS.md).
        .target(name: "AgentKit", dependencies: ["MacontrolCore", "ScanEngine", "Safety", "Cleaner"]),
        // SwiftUI screens, view models, disk map geometry, snapshot renderer.
        .target(
            name: "MacontrolUI",
            dependencies: ["MacontrolCore", "ScanEngine", "Safety", "Cleaner", "AgentKit"] + (isWindows ? [] : ["Uninstaller"]),
            exclude: leavingOut(
                // The window.
                "Agent/AgentScreen.swift", "Clean/CleanReviewSheet.swift", "Clean/CleanRow.swift", "Clean/CleanScreen.swift", "Clean/SearchField.swift",
                "Clean/TrashSheet.swift", "DiskMap/Cosmos/CosmosChart.swift", "DiskMap/DiscardPileBar.swift", "DiskMap/DiskMapActions.swift",
                "DiskMap/DiskMapScreen.swift", "DiskMap/InspectorPanel.swift", "DiskMap/ItemList.swift", "DiskMap/MapCanvas.swift", "DiskMap/MapChart.swift",
                "DiskMap/MapFlightView.swift", "DiskMap/MapHeader.swift", "DiskMap/ReviewSheet.swift", "Duplicates/DuplicatesScreen.swift", "History/HistoryScreen.swift",
                "Memory/MemoryScreen.swift", "Memory/OpenApps.swift", "Startup/StartupScreen.swift",
                "Onboarding/OnboardingBanner.swift", "Onboarding/OnboardingSheet.swift", "Overview/OverviewCards.swift", "Overview/OverviewScreen.swift",
                "Shell/AppCommands.swift", "Shell/AppIconView.swift", "Shell/HardcoreViews.swift", "Shell/RootView.swift", "Shell/ScanToolbar.swift",
                "Shell/SettingsView.swift", "Shell/Theme.swift", "Shell/UpdateNote.swift", "Snapshot",
                // Apps: finding what they leave behind works from bundles.
                "Debloat", "Uninstall", "Terminal/TerminalApps.swift", "Terminal/TerminalDevice.swift"
            ),
            swiftSettings: mainActorByDefault
        ),
        // Commands and MCP server; the terminal UI is in MacontrolUI/Terminal, on the app's own models.
        .executableTarget(
            name: "mctl",
            dependencies: ["AgentKit", "MacontrolCore", "ScanEngine", "Safety", "Cleaner", "MacontrolUI"] + (isWindows ? [] : ["Uninstaller"]),
            exclude: leavingOut("Commands+Mac.swift")
        ),
    ] + (isWindows ? windowsTargets : macTargets)
)
