import SwiftUI

// MARK: - What BookInstaller installed

/// The apps BookInstaller installed, by the bundle ID they have on the device
/// (isideload's `<bundle id>.<team id>`), so My apps can tell them from apps
/// other tools installed. Each read of the device forgets the ones that are
/// gone.
enum InstalledAppsLedger {
    /// Bundle ID → when BookInstaller installed it.
    private static let key = "installedApps"

    private static func all(_ defaults: UserDefaults) -> [String: Date] {
        defaults.dictionary(forKey: key)?.compactMapValues { $0 as? Date } ?? [:]
    }

    /// The bundle IDs BookInstaller installed.
    static func installed(_ defaults: UserDefaults = .standard) -> Set<String> {
        Set(all(defaults).keys)
    }

    /// Notes an app BookInstaller has just installed. `flush` writes it out at
    /// once, for when this process is about to end (BookInstaller replacing
    /// itself).
    static func record(_ bundleID: String, flush: Bool = false, defaults: UserDefaults = .standard) {
        var apps = all(defaults)
        apps[bundleID] = Date()
        defaults.set(apps, forKey: key)
        if flush { defaults.synchronize() }
    }

    /// Forgets the apps that aren't among `onDevice` any more.
    static func keep(_ onDevice: Set<String>, defaults: UserDefaults = .standard) {
        let apps = all(defaults)
        let kept = apps.filter { onDevice.contains($0.key) }
        if kept.count != apps.count { defaults.set(kept, forKey: key) }
    }
}

/// Which listed apps are BookInstaller's own. Static, so it's tested without
/// a device.
enum MyApps {
    /// The apps BookInstaller recorded installing, and, from before it kept a
    /// record, the ones it can sign again from an IPA it holds that carry the
    /// team suffix its signing adds.
    static func select(_ entries: [SideloadedAppStatus], recorded: Set<String>,
                       refreshable: [RefreshJob]) -> [SideloadedAppStatus] {
        let signedHere = Set(refreshable.filter { job in
            guard let team = job.teamID, !team.isEmpty else { return false }
            return job.bundleID.hasSuffix("." + team)
        }.map(\.bundleID))
        return entries.filter { recorded.contains($0.id) || signedHere.contains($0.id) }
    }

    /// Whose icon an installed app gets: BookInstaller's builds by their
    /// bundle ID, anything else a custom IPA's plain tile.
    static func source(of bundleID: String) -> InstallSource {
        InstallSource.allCases.first { source in
            source.pairingBundleIDBase.map { bundleID == $0 || bundleID.hasPrefix($0 + ".") } ?? false
        } ?? .custom
    }
}

// MARK: - View

/// The My apps tab: the apps BookInstaller installed that are still on this
/// iPhone, with how long each has left, refreshed one at a time or all
/// together. It's Tools › Sideloaded apps' list cut to BookInstaller's own,
/// from the same manager, so both pages show the same read and the same
/// refresh.
struct MyAppsView: View {
    /// Observed so labels redraw when the language changes.
    @EnvironmentObject private var loc: Localizer
    /// Observed for `installProgress` during a refresh.
    @Environment(Engine.self) private var engine
    @ObservedObject var manager: SideloadedAppsManager

    @State private var showSettings = false
    @State private var confirmRefresh = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    header.cascadeItem(0)
                    if manager.hasLoaded && !manager.mine.isEmpty {
                        overview.cascadeItem(1)
                    }
                    actions.cascadeItem(2)
                    list
                }
                .padding(20)
                .pageColumn()
                .animation(.smooth(duration: 0.35), value: manager.entries)
                .animation(.smooth(duration: 0.3), value: manager.isWorking)
                .animation(.smooth(duration: 0.35), value: manager.jobs)
                .animation(.smooth(duration: 0.35), value: manager.refreshable)
            }
            .background(AppBackground())
            .toolbar { settingsToolbarItem(isPresented: $showSettings) }
            .sheet(isPresented: $showSettings) { SettingsView() }
            .onAppear { manager.autoLoadMine() }
            .alert(L("Refresh all apps?"), isPresented: $confirmRefresh) {
                Button(L("Refresh all")) { manager.refreshMine() }
                Button(L("Cancel"), role: .cancel) { }
            } message: {
                let jobs = manager.mineRefreshable
                Text(jobs.count == 1
                     ? L("%@ will be signed again with your Apple ID and installed over the copy on this device. It keeps its data, and its seven days start over.",
                         jobs.first?.name ?? "")
                     : L("%d apps will be signed again with your Apple ID and installed over the copies on this device. They keep their data, and their seven days start over.",
                         jobs.count))
            }
        }
    }

    // MARK: Header

    private var header: some View {
        BrandHeader(icon: "square.grid.2x2", image: "AppsLogo", title: L("My apps"), subtitle: L("Your installed apps, all in one place")) {
            let mine = manager.mine
            if manager.hasLoaded && !mine.isEmpty {
                let expiring = mine.filter { [.expired, .critical].contains(ExpiryUrgency.of($0.current)) }.count
                StatusDot(text: expiring > 0
                             ? (expiring == 1 ? L("%d app needs refreshing", expiring)
                                              : L("%d apps need refreshing", expiring))
                             : (mine.count == 1 ? L("%d app", mine.count) : L("%d apps", mine.count)),
                          color: expiring > 0 ? Theme.warning : Theme.positive)
                    .transition(.opacity)
            }
        }
    }

    // MARK: Library overview

    /// A compact snapshot makes the page useful at a glance before the user
    /// reaches the individual app cards.
    private var overview: some View {
        let mine = manager.mine
        let needsAttention = mine.filter {
            [.expired, .critical].contains(ExpiryUrgency.of($0.current))
        }.count

        return PanelCard {
            VStack(alignment: .leading, spacing: 14) {
                HStack(alignment: .center) {
                    VStack(alignment: .leading, spacing: 3) {
                        Text(L("Your library"))
                            .font(.subheadline.weight(.semibold))
                        Text(L("Apps installed with BookInstaller"))
                            .font(.caption)
                            .foregroundStyle(Theme.muted)
                    }
                    Spacer()
                    Image(systemName: "square.grid.2x2.fill")
                        .font(.title2)
                        .foregroundStyle(Theme.accent)
                        .frame(width: 44, height: 44)
                        .background(Theme.accent.opacity(0.09), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                }

                HStack(spacing: 0) {
                    VStack(alignment: .leading, spacing: 3) {
                        Text("\(mine.count)")
                            .font(.system(size: 28, weight: .bold, design: .rounded))
                            .monospacedDigit()
                        Text(L("Installed"))
                            .font(.caption)
                            .foregroundStyle(Theme.muted)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)

                    Rectangle()
                        .fill(Theme.hairline)
                        .frame(width: 1, height: 38)

                    VStack(alignment: .leading, spacing: 3) {
                        Text("\(needsAttention)")
                            .font(.system(size: 28, weight: .bold, design: .rounded))
                            .monospacedDigit()
                            .foregroundStyle(needsAttention > 0 ? Theme.warning : Theme.positive)
                        Text(L("Need attention"))
                            .font(.caption)
                            .foregroundStyle(Theme.muted)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.leading, 20)
                }
            }
        }
    }

    // MARK: Actions

    /// Refresh all and Reload once the list is read (Cancel and what the
    /// refresh is doing while it runs), Load apps before.
    @ViewBuilder
    private var actions: some View {
        let refreshable = manager.mineRefreshable
        VStack(spacing: 8) {
            if manager.isRefreshing {
                Button { } label: {
                    HStack(spacing: 8) {
                        ProgressView()
                        Text(manager.refreshStatus ?? L("Getting ready")).lineLimit(1)
                    }
                }
                .buttonStyle(PrimaryButtonStyle())
                .disabled(true)
                // Only the install step reports progress.
                if engine.installProgress > 0, engine.installProgress < 1 {
                    ProgressView(value: engine.installProgress).tint(Theme.accent)
                }
                Button(role: .cancel) { manager.cancelRefresh() } label: {
                    Text(L("Cancel")).frame(maxWidth: .infinity)
                }
                .buttonStyle(SecondaryButtonStyle(), sound: .tap)
                .controlSize(.large)
            } else if manager.hasLoaded && !refreshable.isEmpty {
                Button { confirmRefresh = true } label: {
                    HStack(spacing: 8) {
                        Image(systemName: "arrow.triangle.2.circlepath")
                        Text(L("Refresh all"))
                    }
                }
                .buttonStyle(PrimaryButtonStyle())
                .disabled(manager.isWorking)
                Button { manager.load() } label: {
                    loadLabel(spinner: Theme.accent).frame(maxWidth: .infinity)
                }
                .buttonStyle(SecondaryButtonStyle(), sound: .tap)
                .controlSize(.large)
                .disabled(manager.isWorking)
            } else {
                Button { manager.load() } label: { loadLabel(spinner: .white) }
                    .buttonStyle(PrimaryButtonStyle())
                    .disabled(manager.isWorking)
            }
            // How the last refresh went, once one has.
            Text((manager.isRefreshing ? nil : manager.refreshSummary)
                 ?? L("Apps on a free Apple ID last seven days. Refreshing one starts its seven days again."))
                .font(.caption)
                .foregroundStyle(Theme.muted)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func loadLabel(spinner: Color) -> some View {
        HStack(spacing: 8) {
            if manager.isWorking {
                ProgressView().tint(spinner)
                Text(L("Reading the device"))
            } else {
                Image(systemName: manager.hasLoaded ? "arrow.clockwise" : "iphone.and.arrow.forward")
                    .contentTransition(.symbolEffect(.replace))
                Text(manager.hasLoaded ? L("Reload") : L("Load apps"))
            }
        }
    }

    // MARK: List

    @ViewBuilder
    private var list: some View {
        let mine = manager.mine
        if manager.hasLoaded && mine.isEmpty && !manager.isWorking {
            emptyState
                .transition(.cardAppear)
                .cascadeItem(3)
        } else if !mine.isEmpty {
            // Enumerated so rows redraw on a language change.
            ForEach(Array(mine.enumerated()), id: \.element.id) { idx, status in
                row(status).cascadeItem(3 + idx)
            }
        }
    }

    private func row(_ status: SideloadedAppStatus) -> some View {
        let profile = status.current
        let urgency = ExpiryUrgency.of(profile)
        let job = manager.jobs.first { $0.bundleID == status.id }
        let refreshable = manager.job(for: status.id) != nil
        return PanelCard {
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 12) {
                    AppIconTile(source: MyApps.source(of: status.id), side: 44)
                    VStack(alignment: .leading, spacing: 4) {
                        HStack(alignment: .firstTextBaseline, spacing: 6) {
                            Text(status.app.name)
                                .font(.subheadline.weight(.medium))
                                .lineLimit(1)
                            if let version = status.app.version, !version.isEmpty {
                                Text(version)
                                    .font(.caption)
                                    .foregroundStyle(Theme.muted)
                                    .lineLimit(1)
                            }
                        }
                        HStack(spacing: 6) {
                            Image(systemName: urgency.symbol)
                            Text(ExpiryUrgency.text(for: profile))
                        }
                        .font(.caption.weight(.medium))
                        .foregroundStyle(urgency.color)
                    }
                    Spacer(minLength: 8)
                    trailing(job: job, status: status, refreshable: refreshable)
                }
                if case let .failed(message)? = job?.state {
                    Text(message)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                } else if !refreshable {
                    Text(L("Its IPA is gone. Install it again to refresh it."))
                        .font(.caption2)
                        .foregroundStyle(Theme.muted)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }

    /// The row's Refresh button, or how its refresh is going while one runs.
    @ViewBuilder
    private func trailing(job: RefreshJob?, status: SideloadedAppStatus, refreshable: Bool) -> some View {
        switch manager.isRefreshing ? job?.state : nil {
        case .pending?:
            Text(L("Waiting"))
                .font(.caption2.weight(.medium))
                .foregroundStyle(.secondary)
        case .working?:
            ProgressView().controlSize(.small)
        case .done?:
            Image(systemName: "checkmark.circle")
                .foregroundStyle(Theme.positive)
                .accessibilityLabel(L("Done"))
        default:
            if refreshable {
                Button { manager.refresh(bundleID: status.id) } label: {
                    Text(L("Refresh"))
                }
                .buttonStyle(SecondaryButtonStyle(), sound: .tap)
                .controlSize(.small)
                .disabled(manager.isRefreshing || manager.isWorking)
            } else if case .failed? = job?.state {
                Image(systemName: "xmark.circle.fill")
                    .foregroundStyle(Theme.negative)
                    .accessibilityLabel(L("Failed"))
            }
        }
    }

    private var emptyState: some View {
        PanelCard {
            VStack(spacing: 8) {
                Image(systemName: "square.grid.2x2")
                    .font(.largeTitle)
                    .foregroundStyle(Theme.muted)
                Text(L("No apps yet"))
                    .font(.headline)
                Text(L("Apps BookInstaller installs show up here, with how long they have left."))
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 8)
        }
    }
}
