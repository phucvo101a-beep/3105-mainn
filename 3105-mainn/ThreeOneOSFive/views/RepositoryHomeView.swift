import SwiftUI

struct RepositoryHomeView: View {
    @Environment(\.appLanguage) private var language
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @EnvironmentObject private var appState: AppState
    @EnvironmentObject private var store: PackageRepositoryStore
    @AppStorage(FeatureVisibility.cleanerStorageKey) private var cleanerEnabled = true
    @State private var feed: [RepositoryPackageRecord] = []
    @State private var showCleaner = false
    @State private var showWallpaperLab = false

    let onOpenSettings: () -> Void
    let onOpenLogs: () -> Void
    var onSelectSection: (AppSection) -> Void = { _ in }

    private var wallpapersSupported: Bool {
        WallpaperFeatureSupportPolicy.isSupported(major: AppInfo.versionTuple.major)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 20) {
                    topBrandHeader
                    telemetryCard
                    mainToolsGrid
                    if cleanerEnabled {
                        maintenanceBannerCard
                    }
                    if !feed.isEmpty {
                        featuredFeed
                        recentPackages
                    } else {
                        emptyContent
                    }
                    brandFooter
                }
                .frame(maxWidth: 720)
                .frame(maxWidth: .infinity)
                .padding(.horizontal, AppTheme.contentCardInset)
                .padding(.top, 10)
                .padding(.bottom, 28)
            }
            .background(AppTheme.pageBackground.ignoresSafeArea())
            .refreshable {
                await store.refreshAllAndWait()
                rebuildFeed()
            }
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(for: RepositoryPackageRecord.self) { record in
                RepositoryPackageDetailView(record: record)
            }
            .sheet(isPresented: $showCleaner) {
                CleanerView()
                    .preferredColorScheme(.dark)
            }
            .sheet(isPresented: $showWallpaperLab) {
                WallpaperLabView(
                    onOpenSettings: onOpenSettings,
                    onOpenLogs: onOpenLogs
                )
                .preferredColorScheme(.dark)
            }
            .onAppear {
                store.refreshAllIfNeeded()
                if feed.isEmpty {
                    rebuildFeed()
                }
            }
            .onChange(of: store.packages) { _ in
                rebuildFeed()
            }
        }
    }

    private var topBrandHeader: some View {
        HStack(spacing: 12) {
            AppLogo(size: 40)

            VStack(alignment: .leading, spacing: 2) {
                Text("BEN VIP")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(AppTheme.textPrimary)
                Text("CONTROL CENTER")
                    .font(.system(size: 10, weight: .semibold, design: .monospaced))
                    .tracking(1.6)
                    .foregroundStyle(AppTheme.textSecondary)
            }

            Spacer()

            HStack(spacing: 8) {
                TopCircleButton(
                    systemName: "apple.terminal",
                    accessibilityLabel: language.text("accessibility.open_logs"),
                    action: onOpenLogs
                )
                TopCircleButton(
                    systemName: "gearshape",
                    accessibilityLabel: language.text("accessibility.open_settings"),
                    action: onOpenSettings
                )
            }
        }
        .padding(.vertical, 4)
    }

    private var telemetryCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("SYSTEM TELEMETRY")
                    .font(.system(size: 10.5, weight: .semibold, design: .monospaced))
                    .tracking(1.4)
                    .foregroundStyle(AppTheme.textSecondary)
                Spacer()
                StatusPillBadge(
                    text: appState.isSupported
                        ? language.text("home.status_ready")
                        : language.text("home.status_unsupported"),
                    color: appState.isSupported ? AppTheme.statusGreen : AppTheme.statusAmber
                )
            }

            Text(language.text("home.telemetry_title"))
                .font(.system(size: 21, weight: .bold))
                .foregroundStyle(AppTheme.textPrimary)

            Button(action: onOpenSettings) {
                HStack(spacing: 10) {
                    Image(systemName: "iphone")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(AppTheme.textSecondary)
                    Text("\(AppInfo.displayMachineName)  |  iOS \(AppInfo.osVersion)  |  \(AppInfo.osBuild)")
                        .font(.system(size: 12, weight: .medium, design: .monospaced))
                        .foregroundStyle(AppTheme.textPrimary)
                        .lineLimit(1)
                        .truncationMode(.middle)
                    Spacer(minLength: 4)
                    Image(systemName: "chevron.right")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(AppTheme.textSecondary)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 10)
                .background(
                    AppTheme.cardElevated,
                    in: RoundedRectangle(cornerRadius: 11, style: .continuous)
                )
                .overlay {
                    RoundedRectangle(cornerRadius: 11, style: .continuous)
                        .strokeBorder(Color.white.opacity(0.06), lineWidth: 0.8)
                }
            }
            .buttonStyle(.plain)

            if appState.kernelExploitApplicable {
                HStack(spacing: 10) {
                    Image(systemName: "cpu")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(AppTheme.statusGreen)
                    Text(appState.exploitStatus.displayText(language: language))
                        .font(.caption.monospaced())
                        .foregroundStyle(AppTheme.textSecondary)
                        .lineLimit(1)
                    Spacer()
                    Button {
                        appState.runKernelExploitIfNeeded()
                    } label: {
                        Text(appState.kernelExploitRunning
                             ? language.text("kernel.exploit_running")
                             : language.text("kernel.run_exploit"))
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(.black)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(AppTheme.statusGreen, in: Capsule())
                    }
                    .buttonStyle(.plain)
                    .disabled(appState.kernelExploitRunning || appState.exploitStatus.isSuccess)
                }
                .padding(.top, 2)
            }
        }
        .padding(18)
        .obsidianCard(cornerRadius: 20, fill: AppTheme.cardBackground, showBrackets: true)
    }

    private var mainToolsGrid: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(language.text("home.main_tools"))
                    .font(.system(size: 17, weight: .bold))
                    .foregroundStyle(AppTheme.textPrimary)
                Spacer()
                Text(language.text("home.tools_count"))
                    .font(.system(size: 10.5, weight: .semibold, design: .monospaced))
                    .tracking(1.2)
                    .foregroundStyle(AppTheme.textSecondary)
            }

            LazyVGrid(
                columns: [
                    GridItem(.flexible(), spacing: 12),
                    GridItem(.flexible(), spacing: 12)
                ],
                spacing: 12
            ) {
                toolGridCard(
                    title: language.text("home.tool_projects"),
                    subtitle: language.text("home.tool_projects_sub"),
                    systemImage: "square.stack.3d.up.fill",
                    iconTint: AppTheme.textPrimary
                ) {
                    onSelectSection(.installed)
                }

                toolGridCard(
                    title: language.text("home.tool_files"),
                    subtitle: language.text("home.tool_files_sub"),
                    systemImage: "folder.fill",
                    iconTint: AppTheme.subtleAccent
                ) {
                    onSelectSection(.files)
                }

                toolGridCard(
                    title: language.text("tab.cleaner"),
                    subtitle: language.text("home.tool_cleaner_sub"),
                    systemImage: "sparkles",
                    iconTint: AppTheme.statusGreen
                ) {
                    showCleaner = true
                }

                toolGridCard(
                    title: wallpapersSupported
                        ? language.text("home.tool_wallpaper")
                        : language.text("repository.sources"),
                    subtitle: wallpapersSupported
                        ? language.text("home.tool_wallpaper_sub")
                        : language.text("home.tool_sources_sub"),
                    systemImage: wallpapersSupported
                        ? "photo.on.rectangle.angled"
                        : "shippingbox.fill",
                    iconTint: AppTheme.subtleAccent
                ) {
                    if wallpapersSupported {
                        showWallpaperLab = true
                    } else {
                        onSelectSection(.sources)
                    }
                }
            }
        }
    }

    private func toolGridCard(
        title: String,
        subtitle: String,
        systemImage: String,
        iconTint: Color,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 0) {
                HStack(alignment: .top) {
                    Image(systemName: systemImage)
                        .font(.system(size: 20, weight: .semibold))
                        .foregroundStyle(iconTint)
                    Spacer()
                    Image(systemName: "arrow.up.right")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(AppTheme.textSecondary)
                }

                Spacer(minLength: 24)

                VStack(alignment: .leading, spacing: 3) {
                    Text(title)
                        .font(.system(size: 15, weight: .bold))
                        .foregroundStyle(AppTheme.textPrimary)
                        .lineLimit(1)
                    Text(subtitle)
                        .font(.system(size: 11.5))
                        .foregroundStyle(AppTheme.textSecondary)
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)
                }
            }
            .padding(14)
            .frame(maxWidth: .infinity, minHeight: 122, alignment: .leading)
            .obsidianCard(cornerRadius: 16, fill: AppTheme.cardBackground)
        }
        .buttonStyle(RepositoryCardButtonStyle())
    }

    private var maintenanceBannerCard: some View {
        Button {
            showCleaner = true
        } label: {
            HStack(spacing: 12) {
                Capsule()
                    .fill(AppTheme.statusGreen)
                    .frame(width: 3, height: 28)

                ZStack {
                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                        .fill(AppTheme.statusGreen.opacity(0.14))
                    Image(systemName: "shield.lefthalf.filled")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(AppTheme.statusGreen)
                }
                .frame(width: 34, height: 34)

                VStack(alignment: .leading, spacing: 2) {
                    Text(language.text("home.maintenance_title"))
                        .font(.system(size: 14.5, weight: .bold))
                        .foregroundStyle(AppTheme.textPrimary)
                    Text(language.text("home.maintenance_sub"))
                        .font(.system(size: 11.5))
                        .foregroundStyle(AppTheme.textSecondary)
                        .lineLimit(1)
                }

                Spacer()

                Image(systemName: "arrow.up.right")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(AppTheme.textSecondary)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 13)
            .obsidianCard(cornerRadius: 16, fill: AppTheme.cardBackground)
        }
        .buttonStyle(RepositoryCardButtonStyle())
    }

    private var brandFooter: some View {
        HStack(spacing: 12) {
            Rectangle()
                .fill(Color.white.opacity(0.08))
                .frame(height: 1)
            Text("BEN VIP")
                .font(.system(size: 10.5, weight: .semibold, design: .monospaced))
                .tracking(2.0)
                .foregroundStyle(AppTheme.textSecondary.opacity(0.75))
                .fixedSize()
            Rectangle()
                .fill(Color.white.opacity(0.08))
                .frame(height: 1)
        }
        .padding(.horizontal, 28)
        .padding(.top, 6)
    }

    private var emptyContent: some View {
        Button {
            onSelectSection(.sources)
        } label: {
            HStack(spacing: 12) {
                AppRowIcon(
                    systemName: store.sources.isEmpty ? "shippingbox.and.arrow.backward" : "shippingbox",
                    tint: AppTheme.statusGreen
                )
                VStack(alignment: .leading, spacing: 2) {
                    Text(language.text(
                        store.sources.isEmpty
                            ? "repository.no_sources_title"
                            : "repository.no_packages_title"
                    ))
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(AppTheme.textPrimary)
                    Text(language.text(
                        store.sources.isEmpty
                            ? "repository.home_no_sources_message"
                            : "repository.no_packages_message"
                    ))
                    .font(.caption)
                    .foregroundStyle(AppTheme.textSecondary)
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(AppTheme.textSecondary)
            }
            .padding(14)
            .obsidianCard(cornerRadius: 16, fill: AppTheme.cardBackground)
        }
        .buttonStyle(RepositoryCardButtonStyle())
    }

    private var featuredFeed: some View {
        VStack(alignment: .leading, spacing: 12) {
            sectionHeader("repository.for_you")

            GeometryReader { proxy in
                let cardWidth = featuredCardWidth(availableWidth: proxy.size.width)

                ScrollView(.horizontal, showsIndicators: false) {
                    LazyHStack(alignment: .top, spacing: featuredCardSpacing) {
                        ForEach(Array(feed.prefix(featuredPackageCount))) { record in
                            NavigationLink(value: record) {
                                RepositoryFeaturedCard(
                                    record: record,
                                    width: cardWidth,
                                    height: featuredCardHeight
                                )
                            }
                            .buttonStyle(RepositoryCardButtonStyle())
                        }
                    }
                }
            }
            .frame(height: featuredCardHeight)
        }
    }

    @ViewBuilder
    private var recentPackages: some View {
        let remaining = Array(feed.dropFirst(featuredPackageCount))
        if !remaining.isEmpty {
            VStack(alignment: .leading, spacing: 12) {
                sectionHeader("repository.more_patches")

                VStack(spacing: 0) {
                    ForEach(
                        Array(remaining.enumerated()),
                        id: \.element.id
                    ) { index, record in
                        NavigationLink(value: record) {
                            HStack(spacing: 12) {
                                RepositoryPackageRow(record: record)
                                Spacer(minLength: 8)
                                Image(systemName: "chevron.right")
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(AppTheme.textSecondary)
                                    .accessibilityHidden(true)
                            }
                            .padding(.horizontal, AppTheme.contentCardPadding)
                            .padding(.vertical, 10)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(RepositoryCardButtonStyle())

                        if index < remaining.count - 1 {
                            Divider()
                                .overlay(Color.white.opacity(0.06))
                                .padding(.leading, 68)
                        }
                    }
                }
                .obsidianCard(cornerRadius: AppTheme.contentCardCornerRadius, fill: AppTheme.cardBackground)
            }
        }
    }

    private func sectionHeader(_ key: String) -> some View {
        Text(language.text(key))
            .font(.system(size: 16, weight: .bold))
            .foregroundStyle(AppTheme.textPrimary)
            .textCase(nil)
    }

    private func rebuildFeed() {
        feed = PackageRepositoryFeedPolicy.home(store.packages)
    }

    private var featuredPackageCount: Int {
        min(feed.count, 3)
    }

    private var featuredCardSpacing: CGFloat { 10 }

    private var featuredCardHeight: CGFloat {
        if dynamicTypeSize.isAccessibilitySize {
            return 180
        }
        if dynamicTypeSize >= .xxLarge {
            return 140
        }
        return 112
    }

    private func featuredCardWidth(availableWidth: CGFloat) -> CGFloat {
        if dynamicTypeSize.isAccessibilitySize {
            return min(320, max(260, availableWidth * 0.82))
        }
        if dynamicTypeSize >= .xxLarge {
            return min(
                260,
                max(200, (availableWidth - featuredCardSpacing) / 1.45)
            )
        }
        return min(
            240,
            max(140, (availableWidth - featuredCardSpacing) / 2)
        )
    }
}

struct RepositoryHubView: View {
    enum Segment: Int, CaseIterable, Identifiable {
        case sources
        case newest
        case search

        var id: Int { rawValue }
    }

    @Environment(\.appLanguage) private var language
    @State private var selectedSegment: Segment = .sources

    let onOpenSettings: () -> Void
    let onOpenLogs: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 6) {
                ForEach(Segment.allCases) { segment in
                    let isSelected = selectedSegment == segment
                    Button {
                        withAnimation(.easeInOut(duration: 0.16)) {
                            selectedSegment = segment
                        }
                    } label: {
                        Text(segmentTitle(segment))
                            .font(.system(size: 12.5, weight: isSelected ? .semibold : .medium))
                            .foregroundStyle(isSelected ? AppTheme.textPrimary : AppTheme.textSecondary)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 8)
                            .background {
                                if isSelected {
                                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                                        .fill(AppTheme.cardElevated)
                                }
                            }
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(4)
            .obsidianCard(cornerRadius: 13, fill: AppTheme.cardBackground)
            .padding(.horizontal, AppTheme.pageInset)
            .padding(.top, 8)
            .padding(.bottom, 4)
            .background(AppTheme.pageBackground)

            Group {
                switch selectedSegment {
                case .sources:
                    RepositorySourcesView(
                        onOpenSettings: onOpenSettings,
                        onOpenLogs: onOpenLogs
                    )
                case .newest:
                    RepositoryNewView(
                        onOpenSettings: onOpenSettings,
                        onOpenLogs: onOpenLogs
                    )
                case .search:
                    RepositorySearchView(
                        onOpenSettings: onOpenSettings,
                        onOpenLogs: onOpenLogs
                    )
                }
            }
        }
        .background(AppTheme.pageBackground.ignoresSafeArea())
    }

    private func segmentTitle(_ segment: Segment) -> String {
        switch segment {
        case .sources: return language.text("repository.sources")
        case .newest: return language.text("tab.new")
        case .search: return language.text("tab.search")
        }
    }
}

struct RepositoryNewView: View {
    @Environment(\.appLanguage) private var language
    @EnvironmentObject private var store: PackageRepositoryStore
    @State private var packages: [RepositoryPackageRecord] = []
    @State private var showSimulatedPackageDetail = false
    @State private var simulatedPackageDetailGate = OneShotPresentationGate()

    let onOpenSettings: () -> Void
    let onOpenLogs: () -> Void

    var body: some View {
        NavigationStack {
            List {
                if packages.isEmpty {
                    Section {
                        emptyState
                    }
                    .listRowBackground(AppTheme.cardBackground)
                } else {
                    Section {
                        ForEach(packages) { record in
                            NavigationLink(value: record) {
                                RepositoryNewPackageRow(record: record)
                            }
                        }
                    }
                    .listRowBackground(AppTheme.cardBackground)
                }
            }
            .listStyle(.insetGrouped)
            .scrollContentBackground(.hidden)
            .background(AppTheme.pageBackground)
            .navigationTitle(language.text("tab.new"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                AppUtilityToolbar(
                    language: language,
                    onOpenSettings: onOpenSettings,
                    onOpenLogs: onOpenLogs
                )
            }
            .navigationDestination(for: RepositoryPackageRecord.self) { record in
                RepositoryPackageDetailView(record: record)
            }
            .navigationDestination(isPresented: $showSimulatedPackageDetail) {
                if let record = packages.first {
                    RepositoryPackageDetailView(record: record)
                }
            }
            .refreshable {
                await store.refreshAllAndWait()
                rebuildPackages()
            }
            .onAppear {
                store.refreshAllIfNeeded()
                rebuildPackages()
                openSimulatedPackageDetailIfNeeded()
            }
            .onChange(of: store.packages) { _ in
                rebuildPackages()
                openSimulatedPackageDetailIfNeeded()
            }
        }
    }

    @ViewBuilder
    private var emptyState: some View {
        if store.isRefreshing && !store.sources.isEmpty {
            HStack(spacing: 10) {
                ProgressView()
                Text(language.text("repository.refreshing"))
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 32)
        } else {
            VStack(spacing: 12) {
                Image(systemName: store.sources.isEmpty ? "shippingbox" : "clock")
                    .font(.system(size: AppTheme.emptyIconSize, weight: .light))
                    .foregroundStyle(AppTheme.accent)
                Text(language.text(
                    store.sources.isEmpty
                        ? "repository.no_sources_title"
                        : "repository.new_empty_title"
                ))
                .font(.headline)
                Text(language.text(
                    store.sources.isEmpty
                        ? "repository.no_sources_message"
                        : "repository.new_empty_message"
                ))
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 48)
        }
    }

    private func rebuildPackages() {
        packages = PackageRepositoryFeedPolicy.newest(store.packages)
    }

    private func openSimulatedPackageDetailIfNeeded() {
#if targetEnvironment(simulator)
        guard ProcessInfo.processInfo.arguments.contains(
            "--simulate-package-detail"
        ), !packages.isEmpty, simulatedPackageDetailGate.claim() else {
            return
        }
        DispatchQueue.main.async {
            showSimulatedPackageDetail = true
        }
#endif
    }
}

struct RepositorySearchView: View {
    @Environment(\.appLanguage) private var language
    @EnvironmentObject private var store: PackageRepositoryStore
    @State private var searchText = ""

    let onOpenSettings: () -> Void
    let onOpenLogs: () -> Void

    private var query: String {
        searchText.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var results: [RepositoryPackageRecord] {
        guard !query.isEmpty else { return [] }
        return store.packages.filter { record in
            let package = record.package
            return package.name.localizedCaseInsensitiveContains(query)
                || package.author.localizedCaseInsensitiveContains(query)
                || package.summary.localizedCaseInsensitiveContains(query)
                || package.identifier.localizedCaseInsensitiveContains(query)
                || record.sourceName.localizedCaseInsensitiveContains(query)
                || (package.category?.localizedCaseInsensitiveContains(query) ?? false)
                || package.tags.contains {
                    $0.localizedCaseInsensitiveContains(query)
                }
        }
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                AppSearchField(
                    text: $searchText,
                    prompt: language.text("repository.search_prompt"),
                    clearLabel: language.text("common.clear")
                )
                List {
                    if query.isEmpty {
                        searchPrompt
                            .listRowSeparator(.hidden)
                            .listRowBackground(AppTheme.cardBackground)
                    } else if results.isEmpty {
                        searchEmpty
                            .listRowSeparator(.hidden)
                            .listRowBackground(AppTheme.cardBackground)
                    } else {
                        Section(language.text(
                            "repository.search_results",
                            Int64(results.count)
                        )) {
                            ForEach(results) { record in
                                NavigationLink(value: record) {
                                    RepositoryPackageRow(record: record)
                                }
                            }
                        }
                        .listRowBackground(AppTheme.cardBackground)
                    }
                }
                .listStyle(.insetGrouped)
                .scrollContentBackground(.hidden)
                .background(AppTheme.pageBackground)
                .scrollDismissesKeyboard(.interactively)
                .refreshable {
                    await store.refreshAllAndWait()
                }
            }
            .background(AppTheme.pageBackground)
            .navigationTitle(language.text("repository.search"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                AppUtilityToolbar(
                    language: language,
                    onOpenSettings: onOpenSettings,
                    onOpenLogs: onOpenLogs
                )
            }
            .navigationDestination(for: RepositoryPackageRecord.self) { record in
                RepositoryPackageDetailView(record: record)
            }
            .onAppear {
                store.refreshAllIfNeeded()
            }
        }
    }

    private var searchPrompt: some View {
        VStack(spacing: 12) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: AppTheme.emptyIconSize, weight: .light))
                .foregroundStyle(AppTheme.accent)
            Text(language.text("repository.search_title"))
                .font(.headline)
            Text(language.text("repository.search_message"))
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 64)
    }

    private var searchEmpty: some View {
        VStack(spacing: 12) {
            Image(systemName: "shippingbox")
                .font(.system(size: AppTheme.emptyIconSize, weight: .light))
                .foregroundStyle(.secondary)
            Text(language.text("repository.search_empty"))
                .font(.headline)
            Text(language.text("repository.search_empty_message"))
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 64)
    }
}

private struct RepositoryFeaturedCard: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @StateObject private var imageLoader = RepositoryImageLoader()
    let record: RepositoryPackageRecord
    let width: CGFloat
    let height: CGFloat

    var body: some View {
        ZStack(alignment: .bottomLeading) {
            artwork

            LinearGradient(
                stops: [
                    .init(color: .clear, location: 0.28),
                    .init(color: .black.opacity(0.22), location: 0.56),
                    .init(color: .black.opacity(0.84), location: 1)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 4) {
                Text(record.package.name)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.white)
                    .lineLimit(dynamicTypeSize.isAccessibilitySize ? 3 : 2)

                Text(record.package.author)
                    .font(.caption2.weight(.medium))
                    .foregroundStyle(.white.opacity(0.84))
                    .lineLimit(dynamicTypeSize.isAccessibilitySize ? 2 : 1)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(10)
            .shadow(color: .black.opacity(0.42), radius: 1, y: 1)
        }
        .frame(width: width, height: height, alignment: .bottomLeading)
        .background(AppTheme.cardElevated)
        .clipShape(
            RoundedRectangle(
                cornerRadius: 14,
                style: .continuous
            )
        )
        .overlay {
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(AppTheme.cardBorder, lineWidth: 0.8)
                .accessibilityHidden(true)
        }
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
        .task(id: record.package.iconURL) {
            guard let iconURL = record.package.iconURL else { return }
            await imageLoader.load(url: iconURL, maximumPixelSize: 640)
        }
    }

    private var artwork: some View {
        Rectangle()
            .fill(AppTheme.cardElevated)
            .overlay {
                if let image = imageLoader.image {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFill()
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else if imageLoader.didFail || record.package.iconURL == nil {
                    placeholder
                } else {
                    ProgressView()
                        .tint(.white)
                }
            }
            .clipped()
            .accessibilityHidden(true)
    }

    private var placeholder: some View {
        Image(systemName: record.package.kind == .wallpaper
            ? "photo.fill"
            : "shippingbox.fill")
            .font(.system(size: 30, weight: .medium))
            .foregroundStyle(.white.opacity(0.82))
    }
}

private struct RepositoryCardButtonStyle: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .opacity(configuration.isPressed ? 0.72 : 1)
            .animation(
                reduceMotion ? nil : .easeOut(duration: 0.12),
                value: configuration.isPressed
            )
    }
}

private struct RepositoryNewPackageRow: View {
    @Environment(\.appLanguage) private var language
    let record: RepositoryPackageRecord

    var body: some View {
        HStack(spacing: 12) {
            RepositoryPackageIcon(package: record.package, size: 38)
            VStack(alignment: .leading, spacing: 3) {
                Text(record.package.name)
                    .font(.body.weight(.semibold))
                    .foregroundStyle(.primary)
                    .lineLimit(2)
                Text(language.text(
                    "repository.home_package_meta",
                    record.package.author,
                    record.sourceName
                ))
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(1)
            }
            Spacer(minLength: 8)
            if let publishedAt = record.package.publishedAt {
                Text(
                    publishedAt,
                    format: .dateTime.day().month(.abbreviated)
                )
                .font(.caption2.weight(.medium))
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.trailing)
            }
        }
        .padding(.vertical, 3)
        .accessibilityElement(children: .combine)
    }
}
