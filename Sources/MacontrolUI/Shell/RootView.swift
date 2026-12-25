import AppKit
import SwiftUI

public struct RootView: View {
    /// The window's minimum. Every screen must fit it whole: SnapshotTests lays each one out at this size.
    public static let minimumSize = CGSize(width: 900, height: 600)

    @Bindable var model: AppModel

    public init(model: AppModel) {
        self.model = model
    }

    public var body: some View {
        NavigationSplitView {
            List(SidebarItem.allCases, selection: Binding($model.selection)) { item in
                Label(item.title, systemImage: item.systemImage)
                    .badge(item == .agent ? model.agent.waitingCount : 0)
                    // Last: a badge around it hides the tag from the list, and then a click selects nothing.
                    .tag(item)
            }
            .navigationSplitViewColumnWidth(min: 180, ideal: 200)
            .safeAreaInset(edge: .bottom) {
                VStack(spacing: 0) {
                    if model.access.isLimited { SidebarAccessNote(access: model.access) }
                    if let update = model.updates.available { UpdateNote(updates: model.updates, update: update, isBusy: model.isWorking) }
                }
            }
        } detail: {
            detail
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .safeAreaInset(edge: .top, spacing: 0) {
                    if model.hardcore.isOn { HardcoreBanner(hardcore: model.hardcore) }
                }
                .toolbar {
                    // These have nothing to do with a scan of the disk.
                    if ![.duplicates, .startup, .memory].contains(model.selection) { ScanToolbar(model: model) }
                    // Last, so it never moves (DESIGN-debloat section 1.2).
                    HardcoreToolbar(hardcore: model.hardcore)
                }
                .sheet(isPresented: Bindable(model.hardcore).isAsking) {
                    HardcoreModal(hardcore: model.hardcore)
                }
        }
        .sheet(isPresented: Bindable(model.access).isOnboardingPresented) {
            OnboardingSheet(access: model.access)
        }
        .fileImporter(isPresented: $model.isChoosingFolder, allowedContentTypes: [.folder]) { result in
            if case .success(let url) = result { model.choose(url) }
        }
        .task { await model.agent.follow() }
        .task { await model.updates.follow() }
        .onOpenURL { model.open($0) }
        .frame(minWidth: Self.minimumSize.width, minHeight: Self.minimumSize.height)
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            model.access.appDidBecomeActive()
        }
    }

    @ViewBuilder
    private var detail: some View {
        switch model.selection {
        case .overview: OverviewScreen(model: model)
        case .diskMap: DiskMapScreen(model: model.diskMap)
        case .clean: CleanScreen(model: model.clean)
        case .duplicates: DuplicatesScreen(model: model.duplicates)
        case .uninstall: UninstallScreen(model: model.uninstall)
        case .debloat: DebloatScreen(model: model.debloat)
        case .startup: StartupScreen(model: model.startup)
        case .memory: MemoryScreen(model: model.memory)
        case .history: HistoryScreen(model: model.history)
        case .agent: AgentScreen(model: model.agent, locate: model.locate)
        }
    }
}

private struct SidebarAccessNote: View {
    let access: AccessModel

    var body: some View {
        Button { access.showOnboarding() } label: {
            Label("Full Disk Access is off", systemImage: "lock.trianglebadge.exclamationmark")
                .font(.callout)
                .foregroundStyle(Theme.cautionText)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(10)
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .padding(8)
        .accessibilityHint("Shows how to turn on Full Disk Access")
    }
}
