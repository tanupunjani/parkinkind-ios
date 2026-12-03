import SwiftUI
import UIKit
import UniformTypeIdentifiers
import Charts

private typealias Palette = PDColors

private struct ActionStyle: ButtonStyle {
    @AppStorage("pdbridge.comfortMode") private var comfortMode = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    var prominent = false
    var intelligence = false
    var destructive = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(comfortMode
                ? .system(.title3, design: .default, weight: .semibold)
                : .body.weight(.semibold))
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, minHeight: comfortMode ? 72 : (prominent ? 64 : 56))
            .padding(.horizontal, 12)
            .foregroundColor(prominent ? Palette.onAction : (destructive ? Palette.danger : Palette.teal))
            .background((prominent ? (intelligence ? Palette.blueFill : Palette.actionFill) : Palette.surface)
                .opacity(configuration.isPressed ? 0.82 : 1))
            .scaleEffect(configuration.isPressed && !reduceMotion ? 0.985 : 1)
            .clipShape(RoundedRectangle(cornerRadius: PDLayout.cardRadius))
            .overlay(RoundedRectangle(cornerRadius: PDLayout.cardRadius).stroke(Palette.line, lineWidth: prominent ? 0 : 1))
            .animation(ParkinKindMotion.animation(.buttonPress, reduceMotion: reduceMotion), value: configuration.isPressed)
    }
}

private struct DemoBanner: View {
    @EnvironmentObject private var model: DiaryModel
    @ViewBuilder private var content: some View {
        VStack(alignment: .leading, spacing: 8) {
            if let warning = NativeBuildCopy.demoWarning {
                Text(warning)
            }
            if let error = model.storageError {
                Text(error).foregroundColor(Palette.danger)
                Button(model.isDeletionPending ? "Retry deletion" : "Retry local storage") {
                    if model.isDeletionPending { _ = model.deleteAll() }
                    else { model.retryProtectedStorage() }
                }
                .buttonStyle(ActionStyle(destructive: model.isDeletionPending))
                .disabled(!model.canRetryStorage)
            }
        }
        .font(.footnote.weight(.semibold))
        .foregroundColor(Palette.ink)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(Palette.surface)
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    var body: some View {
        Group {
            if NativeBuildCopy.demoWarning != nil || model.storageError != nil {
                content
            }
        }
    }
}

private struct NoticeBanner: View {
    let message: String
    let tone: DiaryNoticeTone
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var color: Color {
        switch tone {
        case .success: return Palette.teal
        case .info: return Palette.ink
        case .error: return Palette.danger
        }
    }

    private var symbol: String {
        switch tone {
        case .success: return "checkmark.circle.fill"
        case .info: return "info.circle.fill"
        case .error: return "exclamationmark.circle.fill"
        }
    }

    var body: some View {
        Label(message, systemImage: symbol)
            .font(.callout.weight(.semibold))
            .foregroundColor(color)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(14)
            .background(Palette.surface)
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .accessibilityElement(children: .combine)
            .accessibilityLabel(message)
            .accessibilityAddTraits(.updatesFrequently)
            .contentTransition(.opacity)
            .animation(ParkinKindMotion.animation(.successConfirmation, reduceMotion: reduceMotion), value: message)
            .transition(reduceMotion ? .identity : .move(edge: .top).combined(with: .opacity))
    }
}

struct WelcomeView: View {
    let onStart: () -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var logoAppeared = false

    var body: some View {
        GeometryReader { geometry in
            ZStack(alignment: .bottom) {
                Palette.page.ignoresSafeArea()
                PDWelcomeLandscape()
                    .frame(height: min(geometry.size.height * 0.36, 280))
                    .ignoresSafeArea(edges: .bottom)
                ScrollView {
                    VStack(spacing: 20) {
                        Spacer(minLength: 24)
                        PDBridgeMark()
                            .frame(width: 180, height: 140)
                            .scaleEffect(logoAppeared || reduceMotion ? 1 : 0.97)
                            .opacity(logoAppeared || reduceMotion ? 1 : 0)
                            .onAppear {
                                guard !reduceMotion else { logoAppeared = true; return }
                                withAnimation(ParkinKindMotion.animation(.logo, reduceMotion: false)) {
                                    logoAppeared = true
                                }
                            }
                        Text("Welcome to ParkinKind")
                            .font(.largeTitle.bold())
                            .multilineTextAlignment(.center)
                            .accessibilityAddTraits(.isHeader)
                        Text("Your journey. Your pace.")
                            .font(.title3)
                            .multilineTextAlignment(.center)
                        Text("Record observations and prepare a factual list for an appointment.")
                            .font(.body)
                            .multilineTextAlignment(.center)
                        Text("Your saved diary stays encrypted on this iPhone. ParkinKind does not diagnose, detect falls automatically, or monitor emergencies.")
                            .font(.footnote)
                            .multilineTextAlignment(.center)
                        Spacer(minLength: 64)
                        Button("Get started", action: onStart)
                            .buttonStyle(ActionStyle(prominent: true))
                            .accessibilityIdentifier("welcome.getStarted")
                    }
                    .frame(maxWidth: 560)
                    .frame(maxWidth: .infinity)
                    .frame(minHeight: geometry.size.height - 24)
                    .padding(.horizontal, 24)
                    .padding(.bottom, 24)
                }
            }
        }
        .foregroundColor(Palette.ink)
    }
}

struct MainTabs: View {
    let onPreviewWelcome: () -> Void
    @State private var selectedTab = 0
    @State private var showSettings = false
    @State private var previewAfterSettings = false
    @State private var showVisitsHistory = false
    @AppStorage("pdbridge.language") private var languageCode = NativeLanguage.english.rawValue
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var language: NativeLanguage { NativeLanguage(rawValue: languageCode) ?? .english }

    var body: some View {
        ZStack {
            NavigationStack {
                HomeDashboardView(
                    onOpenTrack: { selectTab(1) },
                    onOpenInsights: { selectTab(2) },
                    onOpenHistory: {
                        withAnimation(ParkinKindMotion.animation(.screenTransition, reduceMotion: reduceMotion)) {
                            selectedTab = 3
                            showVisitsHistory = true
                        }
                    },
                    onOpenSettings: { showSettings = true }
                )
            }
            .toolbarBackground(Palette.page, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .opacity(selectedTab == 0 ? 1 : 0)
            .allowsHitTesting(selectedTab == 0)
            .accessibilityHidden(selectedTab != 0)

            NavigationStack {
                HomeView(
                    onOpenHistory: {
                        withAnimation(ParkinKindMotion.animation(.screenTransition, reduceMotion: reduceMotion)) {
                            selectedTab = 3
                            showVisitsHistory = true
                        }
                    },
                    onOpenInsights: { selectTab(2) },
                    onOpenAppointment: { selectTab(3) },
                    onOpenSettings: { showSettings = true }
                )
            }
            .toolbarBackground(Palette.page, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .opacity(selectedTab == 1 ? 1 : 0)
            .allowsHitTesting(selectedTab == 1)
            .accessibilityHidden(selectedTab != 1)

            NavigationStack {
                InsightsView()
            }
            .toolbarBackground(Palette.page, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .opacity(selectedTab == 2 ? 1 : 0)
            .allowsHitTesting(selectedTab == 2)
            .accessibilityHidden(selectedTab != 2)

            NavigationStack {
                VisitsNavigationRoot(showHistory: $showVisitsHistory)
            }
            .toolbarBackground(Palette.page, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .opacity(selectedTab == 3 ? 1 : 0)
            .allowsHitTesting(selectedTab == 3)
            .accessibilityHidden(selectedTab != 3)
        }
        .animation(ParkinKindMotion.animation(.screenTransition, reduceMotion: reduceMotion), value: selectedTab)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .tint(Palette.teal)
        .foregroundColor(Palette.ink)
        .onChange(of: selectedTab) { _, newTab in
            // Each destination is kept alive in the shared ZStack. Resign the
            // active field when switching destinations so its keyboard cannot
            // remain over the newly selected screen.
            UIApplication.shared.sendAction(
                #selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil
            )
            if newTab != 3 { showVisitsHistory = false }
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            NativeBottomNavigation(selectedTab: $selectedTab, languageCode: languageCode)
        }
        .background(Palette.page.ignoresSafeArea())
        .sheet(isPresented: $showSettings, onDismiss: {
            if previewAfterSettings {
                previewAfterSettings = false
                onPreviewWelcome()
            }
        }) {
            NavigationStack {
                SettingsView(onPreviewWelcome: {
                    previewAfterSettings = true
                    showSettings = false
                })
            }
        }
        .environment(\.locale, Locale(identifier: language.localeIdentifier))
        .environment(\.layoutDirection, language == .urdu ? .rightToLeft : .leftToRight)
        .transaction { transaction in
            if reduceMotion { transaction.animation = nil }
        }
    }

    private func selectTab(_ index: Int) {
        withAnimation(ParkinKindMotion.animation(.screenTransition, reduceMotion: reduceMotion)) {
            selectedTab = index
        }
    }
}

private struct NativeBottomNavigation: View {
    @Binding var selectedTab: Int
    let languageCode: String
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Namespace private var selectionNamespace

    private let destinations: [(title: String, symbol: String)] = [
        ("Home", "house"),
        ("Track", "plus.circle"),
        ("Insights", "chart.bar.xaxis"),
        ("Visits", "calendar.badge.clock")
    ]

    var body: some View {
        HStack(spacing: 4) {
            ForEach(destinations.indices, id: \.self) { destinationButton(at: $0) }
        }
        .padding(.horizontal, 8)
        .padding(.top, 6)
        .padding(.bottom, 6)
        .background(Palette.page.ignoresSafeArea(edges: .bottom))
        .overlay(alignment: .top) {
            Rectangle().fill(Palette.line).frame(height: 1).accessibilityHidden(true)
        }
    }

    private func destinationButton(at index: Int) -> some View {
        let destination = destinations[index]
        let title = NativeStrings.text(destination.title, languageCode: languageCode)
        let isSelected = selectedTab == index
        return Button {
            withAnimation(ParkinKindMotion.animation(.selection, reduceMotion: reduceMotion)) {
                selectedTab = index
            }
        } label: {
            VStack(spacing: 3) {
                Image(systemName: destination.symbol)
                    .font(.system(size: dynamicTypeSize.isAccessibilitySize ? 21 : 18, weight: .semibold))
                    .accessibilityHidden(true)
                Text(title)
                    .font(dynamicTypeSize.isAccessibilitySize
                          ? .system(size: 12, weight: .semibold, design: .rounded)
                          : .caption.weight(.semibold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .multilineTextAlignment(.center)
            .foregroundColor(isSelected ? Palette.teal : Palette.ink)
            .frame(maxWidth: .infinity, minHeight: dynamicTypeSize.isAccessibilitySize ? 60 : 56)
            .padding(.horizontal, 2)
            .background {
                if isSelected {
                    Capsule()
                        .fill(Palette.sage)
                        .matchedGeometryEffect(id: "parkinkind.selected-tab", in: selectionNamespace)
                }
            }
            .clipShape(Capsule())
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(title)
        .accessibilityIdentifier("tab.\(destination.title)")
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

private struct VisitsNavigationRoot: View {
    @Binding var showHistory: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Namespace private var historyTransition
    @State private var useZoomHistoryTransition = false

    var body: some View {
        AppointmentView(onOpenHistory: {
            useZoomHistoryTransition = true
            showHistory = true
        }, historyTransition: historyTransition)
            .navigationDestination(isPresented: $showHistory) {
                if #available(iOS 18.0, *), !reduceMotion, useZoomHistoryTransition {
                    HistoryView()
                        .navigationTransition(.zoom(sourceID: "parkinkind.visits.history", in: historyTransition))
                } else {
                    HistoryView()
                }
            }
            .onChange(of: showHistory) { _, isShowing in
                if !isShowing { useZoomHistoryTransition = false }
            }
    }
}

private struct HomeDashboardView: View {
    let onOpenTrack: () -> Void
    let onOpenInsights: () -> Void
    let onOpenHistory: () -> Void
    let onOpenSettings: () -> Void
    @EnvironmentObject private var model: DiaryModel
    @AppStorage("pdbridge.language") private var languageCode = NativeLanguage.english.rawValue
    @State private var activeSheet: HomeSheet?

    private var recentEntries: [Observation] {
        Array(model.observations.sorted { $0.recordedAt > $1.recordedAt }.prefix(3))
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                DemoBanner()
                Text(NativeStrings.text("What would you like to do today?", languageCode: languageCode))
                    .font(.largeTitle.bold())
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityAddTraits(.isHeader)

                HomeShortcut(
                    title: NativeStrings.text("Log a symptom", languageCode: languageCode),
                    symbol: "plus.circle.fill",
                    identifier: "home.action.track",
                    hint: "Opens Track, where you can record a manual observation.",
                    action: onOpenTrack
                )
                HomeShortcut(
                    title: NativeStrings.text("Medication", languageCode: languageCode),
                    symbol: "pills",
                    identifier: "home.action.medication",
                    hint: "Opens your locally stored medication schedules and dose records.",
                    action: { activeSheet = .medications }
                )
                HomeShortcut(
                    title: NativeStrings.text("Voice note", languageCode: languageCode),
                    symbol: "mic",
                    identifier: "home.action.voice",
                    hint: "Opens optional local voice recording. Recording begins only after you choose Start.",
                    action: { activeSheet = .voice }
                )
                HomeShortcut(
                    title: NativeStrings.text("Sleep and mood", languageCode: languageCode),
                    symbol: "moon.zzz",
                    identifier: "home.action.sleepMood",
                    hint: "Opens manual observation capture with sleep and energy selected.",
                    action: { activeSheet = .sleepMood }
                )
                HomeShortcut(
                    title: NativeStrings.text("Recent activity", languageCode: languageCode),
                    symbol: "clock.arrow.circlepath",
                    identifier: "home.action.activity",
                    hint: "Opens History within Visits.",
                    action: onOpenHistory
                )
                HomeShortcut(
                    title: NativeStrings.text("Help and caregiver support", languageCode: languageCode),
                    symbol: "heart.text.clipboard",
                    identifier: "home.action.help",
                    hint: "Opens Help. Contact details are reviewed before you choose any phone action.",
                    action: { activeSheet = .help }
                )

                VStack(alignment: .leading, spacing: 12) {
                    Text(NativeStrings.text("Recent activity", languageCode: languageCode))
                        .font(.title2.bold())
                        .accessibilityAddTraits(.isHeader)
                    if recentEntries.isEmpty {
                        Text("Your saved observations will appear here.")
                            .font(.body)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(16)
                            .background(Palette.surface)
                            .clipShape(RoundedRectangle(cornerRadius: 14))
                    } else {
                        ForEach(recentEntries) { item in
                            RecentObservationCard(item: item, languageCode: languageCode)
                        }
                    }
                    Button(NativeStrings.text("View full History", languageCode: languageCode), action: onOpenHistory)
                        .buttonStyle(ActionStyle())
                        .accessibilityIdentifier("home.recent.viewHistory")
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(16)
                .background(Palette.sage.opacity(0.48))
                .clipShape(RoundedRectangle(cornerRadius: 18))

                Button(NativeStrings.text("Open Insights", languageCode: languageCode), action: onOpenInsights)
                    .buttonStyle(ActionStyle())
                    .accessibilityIdentifier("home.openInsights")
            }
            .padding(20)
            .frame(maxWidth: 680)
            .frame(maxWidth: .infinity)
            .foregroundColor(Palette.ink)
        }
        .background(Palette.page)
        .navigationTitle(NativeStrings.text("Home", languageCode: languageCode))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button(action: onOpenSettings) {
                    Image(systemName: "gearshape")
                        .frame(width: 44, height: 44)
                }
                .accessibilityLabel(NativeStrings.text("Settings", languageCode: languageCode))
                .accessibilityIdentifier("home.openSettings")
            }
        }
        .sheet(item: $activeSheet) { destination in
            switch destination {
            case .eventPicker: EventKindPicker(languageCode: languageCode)
            case .sleepMood: EventKindPicker(languageCode: languageCode, initialCategory: .sleepEnergy)
            case .medications: MedicationSchedulesView()
            case .note: NoteEditor(item: nil)
            case .talk:
#if PD_BRIDGE_SYNTHETIC_BUILD
                ScriptedTalkDemoView(onClose: { activeSheet = nil })
#else
                EmptyView()
#endif
            case .voice: VoiceNoteRecorderView()
            case .help: HelpView()
            }
        }
    }
}

private struct HomeShortcut: View {
    let title: String
    let symbol: String
    let identifier: String
    let hint: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Label(title, systemImage: symbol)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .buttonStyle(ActionStyle())
        .accessibilityLabel(title)
        .accessibilityHint(hint)
        .accessibilityIdentifier(identifier)
    }
}

private struct HomeView: View {
    let onOpenHistory: () -> Void
    let onOpenInsights: () -> Void
    let onOpenAppointment: () -> Void
    let onOpenSettings: () -> Void
    @EnvironmentObject private var model: DiaryModel
    @AppStorage("pdbridge.language") private var languageCode = NativeLanguage.english.rawValue
    @AppStorage("pdbridge.comfortMode") private var comfortMode = false
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @State private var activeSheet: HomeSheet?

    private var usesSingleColumn: Bool { comfortMode || dynamicTypeSize.isAccessibilitySize }

    private var recentEntries: [Observation] {
        Array(model.observations.sorted { $0.recordedAt > $1.recordedAt }.prefix(3))
    }

    private var pendingReviewCount: Int {
        model.observations.filter { $0.confirmation == .pendingReview }.count
    }

    private var sevenDaySnapshot: ObservationAnalyticsService.Snapshot {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        let start = calendar.date(byAdding: .day, value: -6, to: today) ?? today
        let end = calendar.date(byAdding: .day, value: 1, to: today) ?? Date()
        return ObservationAnalyticsService.snapshot(
            observations: model.observations,
            in: DateInterval(start: start, end: end),
            calendar: calendar
        )
    }

    var body: some View {
        ScrollViewReader { scrollProxy in
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    DemoBanner().id("home-top")
                    Text("Record a symptom or event.")
                        .font(.body)
                    if let notice = model.notice {
                        NoticeBanner(message: notice, tone: model.noticeTone)
                    }
                    Button(NativeStrings.text("Write a note", languageCode: languageCode)) { activeSheet = .note }
                        .buttonStyle(ActionStyle(prominent: true))
                        .accessibilityIdentifier("home.writeNote")
                        .disabled(!model.canWrite)
                    LazyVGrid(columns: usesSingleColumn
                        ? [GridItem(.flexible())]
                        : [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                        ForEach([Observation.Kind.tremor, .fall, .nearFall, .freezing, .movement, .otherSymptom], id: \.rawValue) { kind in
                            PDSymptomCard(title: kind.title(languageCode: languageCode), symbol: kind.symbolName) {
                                _ = model.addQuickEvent(kind)
                            }
                                .disabled(!model.canWrite)
                                .accessibilityHint(NativeBuildCopy.quickEventHint)
                                .accessibilityIdentifier("home.quick.\(kind.rawValue)")
                        }
                    }
                    HStack(spacing: 12) {
                        Button {
                            activeSheet = .voice
                        } label: {
                            Label(NativeStrings.text("Voice note", languageCode: languageCode), systemImage: "mic")
                        }
                        .buttonStyle(ActionStyle())
                        .disabled(!model.canWrite)
                        .accessibilityHint("Record an optional clip up to two minutes. The original audio stays in the encrypted on-device vault and is not transcribed.")
                        .accessibilityIdentifier("track.voiceNote")
                        Button(NativeStrings.text("Caregiver or help", languageCode: languageCode)) { activeSheet = .help }
                            .buttonStyle(ActionStyle())
                            .accessibilityIdentifier("home.help")
                            .accessibilityHint("Enter caregiver details, review them, then choose Open Phone yourself. ParkinKind does not monitor emergencies or call anyone automatically.")
                    }
                    Text("Each action saves one manually recorded entry. You can correct it in History.")
                        .font(.footnote)
                    Button {
                        activeSheet = .eventPicker
                    } label: {
                        Label(NativeStrings.text("Log an event", languageCode: languageCode), systemImage: "plus.circle.fill")
                    }
                    .buttonStyle(ActionStyle())
                    .accessibilityIdentifier("home.logEvent")
                    .disabled(!model.canWrite)
                    Button {
                        activeSheet = .medications
                    } label: {
                        Label("Medication schedules", systemImage: "pills")
                    }
                    .buttonStyle(ActionStyle())
                    .accessibilityIdentifier("home.medicationSchedules")
                    .accessibilityHint("Review schedules you entered, record Taken or Skip, and manage local reminders. ParkinKind does not give dosing advice.")
                    .disabled(!model.canWrite)
                    if NativeBuildCopy.talkDemoAvailable {
                        Button("Try scripted Talk demo (English)") { activeSheet = .talk }
                            .buttonStyle(ActionStyle())
                            .accessibilityIdentifier("home.talkDemo")
                            .accessibilityHint("Optional local text-only demonstration using fixed fictional choices. No microphone or AI is used.")
                    }

                    if pendingReviewCount > 0 {
                        Button(action: onOpenHistory) {
                            Label("\(pendingReviewCount) event\(pendingReviewCount == 1 ? "" : "s") waiting for review", systemImage: "exclamationmark.circle")
                        }
                        .buttonStyle(ActionStyle())
                        .accessibilityIdentifier("home.pendingReviews")
                        .accessibilityHint("Opens History to review saved events before including them in an appointment list.")
                    }

                    VStack(alignment: .leading, spacing: 12) {
                        HStack(alignment: .firstTextBaseline) {
                            Text(NativeStrings.text("Recorded in the past 7 days", languageCode: languageCode))
                                .font(.title3.bold())
                                .accessibilityAddTraits(.isHeader)
                            Spacer(minLength: 8)
                            Text("\(sevenDaySnapshot.uniqueEntryCount)")
                                .font(.title.bold().monospacedDigit())
                                .accessibilityLabel("\(sevenDaySnapshot.uniqueEntryCount) saved entries in the past 7 days")
                        }
                        Text("This counts entries saved in ParkinKind. It cannot show events that were not recorded.")
                            .font(.callout)
                        HStack(spacing: 10) {
                            Text("\(NativeStrings.text("Confirmed", languageCode: languageCode)): \(sevenDaySnapshot.confirmedCount)")
                            Text("\(NativeStrings.text("Needs review", languageCode: languageCode)): \(sevenDaySnapshot.pendingReviewCount)")
                        }
                        .font(.footnote.weight(.semibold))
                        Button(NativeStrings.text("Open Insights", languageCode: languageCode), action: onOpenInsights)
                            .buttonStyle(ActionStyle())
                            .accessibilityIdentifier("home.openInsights")
                    }
                    .padding(16)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Palette.surface)
                    .clipShape(RoundedRectangle(cornerRadius: 16))

                    HStack {
                            Text(NativeStrings.text("Recent events", languageCode: languageCode))
                            .font(.title2.bold())
                            .accessibilityAddTraits(.isHeader)
                        Spacer()
                        Button(NativeStrings.text("View full History", languageCode: languageCode), action: onOpenHistory)
                            .font(.callout.weight(.semibold))
                            .accessibilityIdentifier("home.openHistory")
                    }
                    if recentEntries.isEmpty {
                        Text("Your saved entries will appear here.")
                            .font(.callout)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(16)
                            .background(Palette.surface)
                            .clipShape(RoundedRectangle(cornerRadius: 14))
                    } else {
                        ForEach(recentEntries) { item in
                            RecentObservationCard(item: item, languageCode: languageCode)
                        }
                    }

                    Button(NativeStrings.text("Prepare an appointment list", languageCode: languageCode), action: onOpenAppointment)
                        .buttonStyle(ActionStyle())
                        .accessibilityIdentifier("home.openAppointment")
                }
                .padding(20)
                .frame(maxWidth: 680)
                .frame(maxWidth: .infinity)
                .foregroundColor(Palette.ink)
                .padding(.bottom, dynamicTypeSize.isAccessibilitySize ? 176 : 64)
            }
            .accessibilityIdentifier("track.scrollView")
            .background(Palette.page)
            .navigationTitle(NativeStrings.text("Track", languageCode: languageCode))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(action: onOpenSettings) {
                        Image(systemName: "gearshape")
                            .frame(width: 44, height: 44)
                    }
                    .accessibilityLabel(NativeStrings.text("Settings", languageCode: languageCode))
                    .accessibilityIdentifier("home.openSettings")
                }
            }
            .sheet(item: $activeSheet, onDismiss: {
                scrollProxy.scrollTo("home-top", anchor: .top)
            }) { destination in
                switch destination {
                case .eventPicker: EventKindPicker(languageCode: languageCode)
                case .sleepMood: EventKindPicker(languageCode: languageCode, initialCategory: .sleepEnergy)
                case .medications: MedicationSchedulesView()
                case .note: NoteEditor(item: nil)
                case .talk:
#if PD_BRIDGE_SYNTHETIC_BUILD
                    ScriptedTalkDemoView(onClose: { activeSheet = nil })
#else
                    EmptyView()
#endif
                case .voice: VoiceNoteRecorderView()
                case .help: HelpView()
                }
            }
        }
    }
}

private enum HomeSheet: String, Identifiable {
    case eventPicker
    case sleepMood
    case medications
    case note
    case talk
    case voice
    case help
    var id: String { rawValue }
}

private struct EventKindPicker: View {
    @EnvironmentObject private var model: DiaryModel
    @Environment(\.dismiss) private var dismiss
    let languageCode: String
    @State private var category: Observation.Category
    @State private var selectedKind: Observation.Kind?

    init(languageCode: String, initialCategory: Observation.Category = .movement) {
        self.languageCode = languageCode
        _category = State(initialValue: initialCategory)
    }

    private var kinds: [Observation.Kind] {
        category.kinds.filter { $0 != .note && $0 != .medication }
    }

    var body: some View {
        NavigationStack {
            Group {
                if let selectedKind {
                    StructuredObservationCaptureView(kind: selectedKind, languageCode: languageCode)
                } else {
                    ScrollView {
                        VStack(alignment: .leading, spacing: 14) {
                            Text("Choose a category, then record only what you want. Entries are saved manually; ParkinKind does not detect or assess symptoms.")
                                .font(.body)
                            Picker("Observation category", selection: $category) {
                                ForEach(Observation.Category.allCases) { option in
                                    Text(NativeStrings.categoryTitle(option, languageCode: languageCode)).tag(option)
                                }
                            }
                            .pickerStyle(.menu)
                            .frame(maxWidth: .infinity, minHeight: 56, alignment: .leading)
                            .accessibilityIdentifier("capture.category")

                            ForEach(kinds, id: \.rawValue) { kind in
                                Button {
                                    selectedKind = kind
                                } label: {
                                    Label(kind.title(languageCode: languageCode), systemImage: kind.symbolName)
                                }
                                .buttonStyle(ActionStyle())
                                .accessibilityIdentifier("capture.kind.\(kind.rawValue)")
                            }
                        }
                        .padding(20)
                    }
                    .foregroundColor(Palette.ink)
                    .background(Palette.page.ignoresSafeArea())
                }
            }
            .navigationTitle(selectedKind?.title(languageCode: languageCode) ?? NativeStrings.text("Log an event", languageCode: languageCode))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                if selectedKind != nil {
                    ToolbarItem(placement: .topBarLeading) {
                        Button("Change type") { selectedKind = nil }
                            .accessibilityIdentifier("capture.changeType")
                    }
                }
            }
        }
        .tint(Palette.teal)
    }
}

private struct StructuredObservationCaptureView: View {
    @EnvironmentObject private var model: DiaryModel
    @Environment(\.dismiss) private var dismiss
    let kind: Observation.Kind
    let languageCode: String
    @State private var text = ""
    @State private var customLabel = ""
    @State private var context = ""
    @State private var personalImpact = ""
    @State private var author = Observation.Author.patient
    @State private var sleepMinutes = ""
    @FocusState private var sleepMinutesFocused: Bool
    @State private var sleepQuality: Observation.SleepQuality?
    @State private var energy: Observation.SubjectiveLevel?
    @State private var mood: Observation.Mood?

    private var parsedSleepMinutes: Int? {
        guard !sleepMinutes.isEmpty else { return nil }
        return Int(sleepMinutes)
    }

    private var canSave: Bool {
        guard model.canWrite, kind != .medication else { return false }
        guard kind != .custom || !customLabel.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return false }
        guard sleepMinutes.isEmpty || ((parsedSleepMinutes ?? -1) >= 0 && (parsedSleepMinutes ?? 1_441) <= 1_440) else { return false }
        return context.count <= 2_000 && personalImpact.count <= 500
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("Describe this observation in your own words. Details are optional.")
                    .font(.body)
                if kind == .custom {
                    TextField("Custom observation label", text: $customLabel)
                        .textFieldStyle(.roundedBorder)
                        .accessibilityIdentifier("capture.customLabel")
                }
                TextField("Description (optional)", text: $text, axis: .vertical)
                    .lineLimit(3...6)
                    .textFieldStyle(.roundedBorder)
                    .accessibilityIdentifier("capture.description")
                authorPicker

                if kind == .sleep || kind == .fatigue || kind == .energy {
                    Group {
                        TextField("Sleep duration in minutes (optional)", text: $sleepMinutes)
                            .keyboardType(.numberPad)
                            .focused($sleepMinutesFocused)
                            .textFieldStyle(.roundedBorder)
                            .accessibilityIdentifier("capture.sleepMinutes")
                        optionalPicker("Sleep quality", selection: $sleepQuality,
                                       options: Observation.SleepQuality.allCases,
                                       title: { $0.label })
                            .accessibilityIdentifier("capture.sleepQuality")
                        optionalPicker("Self-described energy", selection: $energy,
                                       options: Observation.SubjectiveLevel.allCases,
                                       title: { $0.label })
                            .accessibilityIdentifier("capture.energy")
                    }
                    Text("These are your own notes; ParkinKind does not interpret or score them.")
                        .font(.footnote)
                }
                if kind == .mood {
                    optionalPicker("Mood or feeling", selection: $mood,
                                   options: Observation.Mood.allCases,
                                   title: { $0.label })
                        .accessibilityIdentifier("capture.mood")
                }
                TextField("Context (optional)", text: $context, axis: .vertical)
                    .lineLimit(2...4)
                    .textFieldStyle(.roundedBorder)
                    .accessibilityIdentifier("capture.context")
                TextField("Personal impact (optional)", text: $personalImpact, axis: .vertical)
                    .lineLimit(2...4)
                    .textFieldStyle(.roundedBorder)
                    .accessibilityIdentifier("capture.impact")

                Button("Save to History") { save() }
                    .buttonStyle(ActionStyle(prominent: true))
                    .disabled(!canSave)
                    .accessibilityIdentifier("capture.save")
            }
            .padding(20)
            .frame(maxWidth: 680)
            .frame(maxWidth: .infinity)
        }
        .scrollDismissesKeyboard(.interactively)
        .accessibilityIdentifier("capture.scrollView")
        .foregroundColor(Palette.ink)
        .background(Palette.page)
        .toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button("Done") { sleepMinutesFocused = false }
                    .accessibilityIdentifier("capture.keyboardDone")
            }
        }
    }

    private var authorPicker: some View {
        VStack(alignment: .leading, spacing: 6) {
            Picker("Recorded by", selection: $author) {
                Text("Patient").tag(Observation.Author.patient)
                Text("Caregiver-assisted").tag(Observation.Author.caregiverAssisted)
            }
            .pickerStyle(.menu)
            .frame(maxWidth: .infinity, minHeight: 52, alignment: .leading)
            .accessibilityIdentifier("capture.author")
            Text("Choose caregiver-assisted only when the person has agreed to this entry.")
                .font(.footnote)
        }
    }

    private func optionalPicker<Option: Hashable & Identifiable>(
        _ title: String,
        selection: Binding<Option?>,
        options: [Option],
        title optionTitle: @escaping (Option) -> String
    ) -> some View {
        Picker(title, selection: selection) {
            Text("Not recorded").tag(Optional<Option>.none)
            ForEach(options) { option in
                Text(optionTitle(option)).tag(Optional(option))
            }
        }
        .pickerStyle(.menu)
        .frame(maxWidth: .infinity, minHeight: 52, alignment: .leading)
    }

    private func save() {
        guard canSave else { return }
        let supplied = text.trimmingCharacters(in: .whitespacesAndNewlines)
        let label = kind == .custom ? customLabel.trimmingCharacters(in: .whitespacesAndNewlines) : nil
        let savedText = supplied.isEmpty
            ? "\(label ?? kind.title(languageCode: languageCode)) recorded manually."
            : text
        let details = Observation.Details(
            author: author,
            customLabel: label,
            sleepDurationMinutes: parsedSleepMinutes,
            sleepQuality: sleepQuality,
            energyLevel: energy,
            mood: mood,
            context: context.isEmpty ? nil : context,
            personalImpact: personalImpact.isEmpty ? nil : personalImpact
        )
        if model.addStructuredObservation(kind: kind, text: savedText, details: details) { dismiss() }
    }
}

private struct MedicationSchedulesView: View {
    @EnvironmentObject private var model: DiaryModel
    @Environment(\.dismiss) private var dismiss
    @StateObject private var reminders = MedicationScheduleNotificationController()
    @State private var editingPlanID: UUID?
    @State private var isCreatingPlan = false
    @State private var name = ""
    @State private var prescribedDose = ""
    @State private var scheduleTimes = [Self.defaultTime()]
    @State private var weekdays = Set(1...7)
    @State private var isActive = true
    @State private var planToRemove: MedicationPlan?
    @State private var showRemoveConfirmation = false
    @FocusState private var focusedField: MedicationPlanField?

    private enum MedicationPlanField: Hashable {
        case name
        case prescribedDose
    }

    private var todayOccurrences: [MedicationOccurrence] {
        let calendar = Calendar.current
        let start = calendar.startOfDay(for: Date())
        let end = calendar.date(byAdding: .day, value: 1, to: start) ?? start.addingTimeInterval(86_400)
        return MedicationScheduleAnalytics.occurrences(
            plans: model.medicationPlans,
            observations: model.observations,
            in: DateInterval(start: start, end: end),
            calendar: calendar
        )
    }

    private var planSaveGuidance: String? {
        guard model.canWrite else {
            return model.storageError ?? "Protected local storage is not ready. Unlock this iPhone and try again."
        }

        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedDose = prescribedDose.trimmingCharacters(in: .whitespacesAndNewlines)
        let missingName = trimmedName.isEmpty
        let missingDose = trimmedDose.isEmpty
        if missingName && missingDose {
            return "Enter the medication name and prescribed dose to enable saving."
        }
        if missingName { return "Enter a medication name to enable saving." }
        if missingDose { return "Enter the prescribed dose as written for you to enable saving." }
        if trimmedName.count > 80 || trimmedDose.count > 80 {
            return "Keep the medication name and prescribed dose within 80 characters each."
        }
        if scheduleTimes.isEmpty { return "Choose at least one schedule time." }
        if scheduleTimes.count > 4 { return "Choose no more than four schedule times." }
        let calendar = Calendar.current
        let minuteValues = scheduleTimes.map {
            calendar.component(.hour, from: $0) * 60 + calendar.component(.minute, from: $0)
        }
        if Set(minuteValues).count != minuteValues.count {
            return "Choose a different time for each schedule entry."
        }
        if weekdays.isEmpty { return "Select at least one schedule day." }
        return nil
    }

    private var canSavePlan: Bool { planSaveGuidance == nil }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    DemoBanner()
                    Text("Medication schedules")
                        .font(.largeTitle.bold())
                        .accessibilityAddTraits(.isHeader)
                    Text("Enter only the medication name, prescribed dose, and times you choose to record. ParkinKind does not recommend or calculate doses.")
                        .font(.body)

                    VStack(alignment: .leading, spacing: 12) {
                        Label("Today’s schedule", systemImage: "calendar")
                            .font(.title2.bold())
                            .accessibilityAddTraits(.isHeader)
                        if todayOccurrences.isEmpty {
                            Text("No medication times are scheduled for today.")
                                .font(.callout)
                        } else {
                            ForEach(todayOccurrences) { occurrence in
                                occurrenceRow(occurrence)
                            }
                        }
                    }
                    .padding(16)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Palette.surface)
                    .clipShape(RoundedRectangle(cornerRadius: 16))

                    VStack(alignment: .leading, spacing: 12) {
                        Label("Your saved schedules", systemImage: "pills")
                            .font(.title2.bold())
                            .accessibilityAddTraits(.isHeader)
                        if model.medicationPlans.isEmpty {
                            Text("No schedules saved. Add one only if it matches the schedule you already follow.")
                                .font(.callout)
                        }
                        ForEach(model.medicationPlans) { plan in
                            savedPlanRow(plan)
                        }
                        Button(showingExistingPlan ? "Cancel schedule edit" : "Add medication schedule") {
                            if showingExistingPlan { resetForm() }
                            else { beginNewPlan() }
                        }
                        .buttonStyle(ActionStyle(prominent: !showingExistingPlan))
                        .accessibilityIdentifier("medication.addSchedule")
                    }
                    .padding(16)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Palette.surface)
                    .clipShape(RoundedRectangle(cornerRadius: 16))

                    if showingExistingPlan {
                        planEditor
                    }

                    VStack(alignment: .leading, spacing: 10) {
                        Label("Local reminders", systemImage: "bell")
                            .font(.title3.bold())
                        Text(reminders.status)
                            .font(.callout)
                            .accessibilityIdentifier("medication.reminderStatus")
                        Button("Enable or update reminders") {
                            reminders.enable(plans: model.medicationPlans)
                        }
                        .buttonStyle(ActionStyle())
                        .accessibilityIdentifier("medication.enableReminders")
                        .disabled(model.medicationPlans.isEmpty)
                        Text("Reminder text is generic and does not show a medication name or dose. iOS may delay or omit delivery. Dismissing a reminder does not record a dose.")
                            .font(.footnote)
                    }
                    .padding(16)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Palette.surface)
                    .clipShape(RoundedRectangle(cornerRadius: 16))
                }
                .padding(20)
                .frame(maxWidth: 680)
                .frame(maxWidth: .infinity)
            }
            .accessibilityIdentifier("medication.scrollView")
            .foregroundColor(Palette.ink)
            .background(Palette.page)
            .navigationTitle("Medication schedules")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Done") { dismiss() }
                }
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("Done") { focusedField = nil }
                        .accessibilityIdentifier("medication.keyboardDone")
                }
            }
            .onAppear { reminders.refresh(plans: model.medicationPlans) }
            .onChange(of: model.medicationPlans) { _, plans in reminders.refresh(plans: plans) }
            .alert("Remove this schedule?", isPresented: $showRemoveConfirmation, presenting: planToRemove) { plan in
                Button("Remove schedule", role: .destructive) {
                    if model.removeMedicationPlan(plan.id) { reminders.refresh(plans: model.medicationPlans) }
                }
                Button("Cancel", role: .cancel) { planToRemove = nil }
            } message: { _ in
                Text("Existing medication records remain in History.")
            }
        }
        .tint(Palette.teal)
    }

    private var showingExistingPlan: Bool { isCreatingPlan || editingPlanID != nil }

    private var planEditor: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(editingPlanID == nil ? "New schedule" : "Edit schedule")
                .font(.title3.bold())
                .accessibilityAddTraits(.isHeader)
            TextField("Medication name", text: $name)
                .textFieldStyle(.roundedBorder)
                .textInputAutocapitalization(.words)
                .focused($focusedField, equals: .name)
                .accessibilityIdentifier("medication.name")
            TextField("Prescribed dose (as written for you)", text: $prescribedDose)
                .textFieldStyle(.roundedBorder)
                .focused($focusedField, equals: .prescribedDose)
                .accessibilityIdentifier("medication.prescribedDose")
            Toggle("Schedule active", isOn: $isActive)
                .accessibilityIdentifier("medication.active")
            ForEach(scheduleTimes.indices, id: \.self) { index in
                HStack {
                    DatePicker("Time \(index + 1)", selection: $scheduleTimes[index], displayedComponents: .hourAndMinute)
                        .accessibilityIdentifier("medication.time.\(index)")
                    if scheduleTimes.count > 1 {
                        Button("Remove time \(index + 1)", systemImage: "minus.circle") {
                            scheduleTimes.remove(at: index)
                        }
                        .labelStyle(.iconOnly)
                        .accessibilityHint("Removes this reminder time from the schedule.")
                    }
                }
                .frame(minHeight: 52)
            }
            if scheduleTimes.count < 4 {
                Button("Add another time", systemImage: "plus.circle") {
                    scheduleTimes.append(Self.nextAvailableTime(avoiding: scheduleTimes))
                }
                .frame(minHeight: 48)
            }
            Text("Days")
                .font(.headline)
            ForEach(Array(Calendar.current.veryShortWeekdaySymbols.enumerated()), id: \.offset) { index, symbol in
                let weekday = index + 1
                Toggle(Calendar.current.weekdaySymbols[index], isOn: Binding(
                    get: { weekdays.contains(weekday) },
                    set: { isOn in
                        if isOn { weekdays.insert(weekday) } else { weekdays.remove(weekday) }
                    }
                ))
                .accessibilityLabel("\(Calendar.current.weekdaySymbols[index]) schedule day")
                .accessibilityValue(weekdays.contains(weekday) ? "Selected" : "Not selected")
            }
            Button(editingPlanID == nil ? "Save schedule" : "Save changes") { savePlan() }
                .buttonStyle(ActionStyle(prominent: true))
                .disabled(!canSavePlan)
                .accessibilityIdentifier("medication.saveSchedule")
                .accessibilityHint(planSaveGuidance ?? "Saves this schedule on this iPhone.")
            if let planSaveGuidance {
                Text(planSaveGuidance)
                    .font(.callout)
                    .foregroundColor(Palette.ink)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("medication.saveGuidance")
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.surface)
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    private func occurrenceRow(_ occurrence: MedicationOccurrence) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(occurrence.plan.name).font(.headline)
                    Text("\(occurrence.plan.prescribedDose) · \(occurrence.scheduledAt.formatted(date: .omitted, time: .shortened))")
                        .font(.callout)
                }
                Spacer(minLength: 8)
                Text(occurrence.status?.rawValue.capitalized ?? "Not recorded")
                    .font(.footnote.weight(.semibold))
                    .accessibilityValue(occurrence.status?.rawValue.capitalized ?? "Not recorded")
            }
            if let record = occurrence.record, let status = occurrence.status {
                Text("Recorded in History at \(record.recordedAt.formatted(date: .abbreviated, time: .shortened)). Taken is your tap, not verified ingestion.")
                    .font(.footnote)
                HStack {
                    if status != .taken {
                        Button("Correct to Taken") {
                            _ = model.correctMedicationDose(record.id, status: .taken, intakeAt: Date())
                        }.buttonStyle(ActionStyle())
                    }
                    if status != .skipped {
                        Button("Correct to Skip") {
                            _ = model.correctMedicationDose(record.id, status: .skipped, intakeAt: nil)
                        }.buttonStyle(ActionStyle())
                    }
                }
            } else {
                HStack {
                    Button("Taken") {
                        _ = model.recordMedicationDose(planID: occurrence.plan.id, slotID: occurrence.slot.id,
                                                       scheduledAt: occurrence.scheduledAt, status: .taken)
                    }
                    .buttonStyle(ActionStyle(prominent: true))
                    .accessibilityIdentifier("medication.taken.\(occurrence.slot.id.uuidString)")
                    Button("Skip") {
                        _ = model.recordMedicationDose(planID: occurrence.plan.id, slotID: occurrence.slot.id,
                                                       scheduledAt: occurrence.scheduledAt, status: .skipped)
                    }
                    .buttonStyle(ActionStyle())
                    .accessibilityIdentifier("medication.skip.\(occurrence.slot.id.uuidString)")
                    Button("Snooze 10 min") {
                        reminders.snooze(planID: occurrence.plan.id, slotID: occurrence.slot.id,
                                         scheduledAt: occurrence.scheduledAt)
                    }
                    .buttonStyle(ActionStyle())
                    .accessibilityIdentifier("medication.snooze.\(occurrence.slot.id.uuidString)")
                }
                Text("No dose is recorded until you choose Taken or Skip.")
                    .font(.footnote)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.vertical, 10)
        .overlay(alignment: .bottom) { Rectangle().fill(Palette.line).frame(height: 1) }
    }

    private func savedPlanRow(_ plan: MedicationPlan) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(plan.name).font(.headline)
            Text("\(plan.prescribedDose) · \(plan.scheduleSlots.map(Self.timeLabel).joined(separator: ", "))")
                .font(.callout)
            Text("\(plan.weekdays.count) selected day(s) · \(plan.isActive ? "Active" : "Paused")")
                .font(.footnote)
            HStack {
                Button("Edit") { beginEditing(plan) }.buttonStyle(ActionStyle())
                Button("Remove", role: .destructive) {
                    planToRemove = plan
                    showRemoveConfirmation = true
                }.buttonStyle(ActionStyle(destructive: true))
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.vertical, 10)
        .overlay(alignment: .bottom) { Rectangle().fill(Palette.line).frame(height: 1) }
    }

    private func beginNewPlan() {
        editingPlanID = nil
        isCreatingPlan = true
        name = ""
        prescribedDose = ""
        scheduleTimes = [Self.defaultTime()]
        weekdays = Set(1...7)
        isActive = true
    }

    private func beginEditing(_ plan: MedicationPlan) {
        editingPlanID = plan.id
        isCreatingPlan = false
        name = plan.name
        prescribedDose = plan.prescribedDose
        scheduleTimes = plan.scheduleSlots.map { slot in
            Calendar.current.date(from: DateComponents(hour: slot.hour, minute: slot.minute)) ?? Self.defaultTime()
        }
        weekdays = plan.weekdays
        isActive = plan.isActive
    }

    private func savePlan() {
        let slots = scheduleTimes.compactMap { date -> MedicationScheduleSlot? in
            let parts = Calendar.current.dateComponents([.hour, .minute], from: date)
            guard let hour = parts.hour, let minute = parts.minute else { return nil }
            return MedicationScheduleSlot(hour: hour, minute: minute)
        }
        let prior = editingPlanID.flatMap { id in model.medicationPlans.first { $0.id == id } }
        let plan = MedicationPlan(id: editingPlanID ?? UUID(), name: name, prescribedDose: prescribedDose,
                                  scheduleSlots: slots, weekdays: weekdays,
                                  isActive: isActive, createdAt: prior?.createdAt ?? Date())
        guard plan.isValid else {
            model.showNotice("Enter a name, prescribed dose, at least one time, and at least one day.", tone: .error)
            return
        }
        if model.saveMedicationPlan(plan) {
            resetForm()
            reminders.refresh(plans: model.medicationPlans)
        }
    }

    private func resetForm() {
        editingPlanID = nil
        isCreatingPlan = false
        name = ""
        prescribedDose = ""
        scheduleTimes = [Self.defaultTime()]
        weekdays = Set(1...7)
        isActive = true
    }

    private static func defaultTime() -> Date {
        Calendar.current.date(from: DateComponents(hour: 8, minute: 0)) ?? Date()
    }

    private static func nextAvailableTime(avoiding dates: [Date]) -> Date {
        let calendar = Calendar.current
        let used = Set(dates.map { calendar.component(.hour, from: $0) * 60 + calendar.component(.minute, from: $0) })
        for offset in 1...24 {
            let minuteOfDay = (8 * 60 + offset * 60) % (24 * 60)
            if !used.contains(minuteOfDay),
               let candidate = calendar.date(from: DateComponents(hour: minuteOfDay / 60, minute: minuteOfDay % 60)) {
                return candidate
            }
        }
        return defaultTime()
    }

    private static func timeLabel(_ slot: MedicationScheduleSlot) -> String {
        Calendar.current.date(from: DateComponents(hour: slot.hour, minute: slot.minute))?
            .formatted(date: .omitted, time: .shortened) ?? "Time unavailable"
    }
}

private struct RecentObservationCard: View {
    let item: Observation
    let languageCode: String

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label(item.kind.title(languageCode: languageCode), systemImage: item.kind.symbolName)
                .font(.headline)
            Text(verbatim: item.savedText)
                .font(.body)
                .lineLimit(3)
                .fixedSize(horizontal: false, vertical: true)
            Text("\(ObservationTimeLabels.primaryDisplay(for: item)) · \(item.origin.sourceLabel)")
                .font(.footnote)
            if item.confirmation == .pendingReview {
                Label("Needs review", systemImage: "exclamationmark.circle")
                    .font(.footnote.weight(.semibold))
                    .foregroundColor(Palette.teal)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(Palette.surface)
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .accessibilityElement(children: .combine)
    }
}

private enum InsightsWindow: String, CaseIterable, Identifiable {
    case week
    case month

    var id: String { rawValue }
    var dayCount: Int {
        switch self {
        case .week: return 7
        case .month: return 30
        }
    }
    var bucketSize: ObservationAnalyticsService.BucketSize {
        switch self {
        case .week: return .day
        case .month: return .week
        }
    }
    var title: String {
        switch self {
        case .week: return "Weekly"
        case .month: return "Monthly"
        }
    }
}

private struct InsightsView: View {
    @EnvironmentObject private var model: DiaryModel
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @AppStorage("pdbridge.comfortMode") private var comfortMode = false
    @AppStorage("pdbridge.language") private var languageCode = NativeLanguage.english.rawValue
    @State private var selectedWindow: InsightsWindow = .week

    private var usesSingleColumn: Bool { comfortMode || dynamicTypeSize.isAccessibilitySize }

    private var snapshot: ObservationAnalyticsService.Snapshot {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        let end = calendar.date(byAdding: .day, value: 1, to: today) ?? Date()
        let start = calendar.date(byAdding: .day, value: 1 - selectedWindow.dayCount, to: today) ?? today
        return ObservationAnalyticsService.snapshot(
            observations: model.observations,
            in: DateInterval(start: start, end: end),
            calendar: calendar
        )
    }

    private var totals: [ObservationAnalyticsService.Bucket] {
        snapshot.totals(for: selectedWindow.bucketSize)
    }

    private var previousSnapshot: ObservationAnalyticsService.Snapshot {
        let calendar = Calendar.current
        let currentStart = snapshot.dateRange.start
        let previousStart = calendar.date(byAdding: .day, value: -selectedWindow.dayCount, to: currentStart) ?? currentStart
        return ObservationAnalyticsService.snapshot(
            observations: model.observations,
            in: DateInterval(start: previousStart, end: currentStart),
            calendar: calendar
        )
    }

    private var accessibleTotals: String {
        totals.map {
            "\($0.start.formatted(date: .abbreviated, time: .omitted)): \($0.total) saved entries"
        }.joined(separator: ". ")
    }

    private var hourlySummary: String {
        let values = snapshot.hourlyCounts.filter { $0.count > 0 }.map {
            "\(String(format: "%02d:00", $0.hour)): \($0.count)"
        }
        return values.isEmpty ? "No recorded values." : values.joined(separator: ", ")
    }

    var body: some View {
        let chartAnimation = ParkinKindMotion.animation(
            .chartUpdate,
            reduceMotion: reduceMotion || snapshot.uniqueEntryCount == 0
        )
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                DemoBanner()
                if let notice = model.notice { NoticeBanner(message: notice, tone: model.noticeTone) }
                Text("See entries recorded over time.")
                    .font(.body)

                HStack(spacing: 0) {
                    ForEach(InsightsWindow.allCases) { window in
                        Button(NativeStrings.text(window.title, languageCode: languageCode)) {
                            withAnimation(ParkinKindMotion.animation(.selection, reduceMotion: reduceMotion)) {
                                selectedWindow = window
                            }
                        }
                        .font(.body.weight(.semibold))
                        .frame(maxWidth: .infinity, minHeight: 48)
                        .foregroundColor(selectedWindow == window ? .white : Palette.navy)
                        .background(selectedWindow == window ? Palette.blueFill : .clear)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                        .accessibilityIdentifier("insights.dateRange.\(window.rawValue)")
                        .accessibilityAddTraits(selectedWindow == window ? .isSelected : [])
                    }
                }
                .padding(4)
                .background(Palette.sage.opacity(0.55))
                .clipShape(RoundedRectangle(cornerRadius: 16))

                Text("\(snapshot.dateRange.start.formatted(date: .abbreviated, time: .omitted)) – \(snapshot.dateRange.end.addingTimeInterval(-1).formatted(date: .abbreviated, time: .omitted))")
                    .font(.footnote)
                    .accessibilityLabel("Showing recorded entries from \(snapshot.dateRange.start.formatted(date: .long, time: .omitted)) through \(snapshot.dateRange.end.addingTimeInterval(-1).formatted(date: .long, time: .omitted))")

                LazyVGrid(columns: usesSingleColumn
                    ? [GridItem(.flexible())]
                    : [GridItem(.adaptive(minimum: 132), spacing: 12)], spacing: 12) {
                    MetricTile(title: NativeStrings.text("Saved entries", languageCode: languageCode), value: snapshot.uniqueEntryCount, symbol: "tray.full")
                    MetricTile(title: "Previous period", value: previousSnapshot.uniqueEntryCount, symbol: "calendar.badge.clock")
                }
                Text("\(snapshot.dailyTotals.filter { $0.total > 0 }.count) \(snapshot.dailyTotals.filter { $0.total > 0 }.count == 1 ? "day has" : "days have") saved entries in this period. Unrecorded days are unknown, not confirmed symptom-free days.")
                    .font(.footnote)

                if snapshot.uniqueEntryCount == 0 {
                    VStack(alignment: .leading, spacing: 8) {
                        Label(NativeStrings.text("No entries saved in this period", languageCode: languageCode), systemImage: "chart.bar")
                            .font(.headline)
                        Text(NativeStrings.text("This means no entries are stored for the selected dates. It does not show whether an event or symptom occurred.", languageCode: languageCode))
                            .font(.callout)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(16)
                    .background(Palette.surface)
                    .clipShape(RoundedRectangle(cornerRadius: 14))
                }

                analyticsCard(title: NativeStrings.text("Recorded entries by period", languageCode: languageCode), symbol: "chart.bar.xaxis") {
                    Chart(totals) { bucket in
                        BarMark(
                            x: .value("Period", bucket.start, unit: selectedWindow.bucketSize.calendarComponent),
                            y: .value("Saved entries", bucket.total)
                        )
                        .foregroundStyle(Palette.blue)
                    }
                    .chartYAxis { AxisMarks(position: .leading) }
                    .chartXAxis { AxisMarks(values: .automatic(desiredCount: usesSingleColumn ? 4 : 6)) }
                    .frame(height: 220)
                    .animation(chartAnimation, value: selectedWindow)
                    .animation(chartAnimation, value: model.observations.count)
                    .accessibilityLabel("Bar chart of saved entries by \(selectedWindow.bucketSize.title.lowercased()) period")
                    Text(accessibleTotals.isEmpty ? "No recorded values." : accessibleTotals)
                        .font(.footnote)
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityLabel("Chart values. \(accessibleTotals)")
                }

                analyticsCard(title: "Recorded entries by category", symbol: "chart.bar.fill") {
                    let counts = snapshot.categoryCounts.filter { $0.count > 0 }
                    if counts.isEmpty {
                        Text("No categories have saved entries in this period.")
                    } else {
                        Chart(counts) { item in
                            BarMark(
                                x: .value("Saved entries", item.count),
                                y: .value("Category", NativeStrings.categoryTitle(item.category, languageCode: languageCode))
                            )
                            .foregroundStyle(Palette.blue)
                        }
                        .frame(height: max(170, CGFloat(counts.count) * 34))
                        .animation(chartAnimation, value: selectedWindow)
                        .animation(chartAnimation, value: model.observations.count)
                        .accessibilityLabel("Saved entries by category")
                        Text(counts.map { "\(NativeStrings.categoryTitle($0.category, languageCode: languageCode)): \($0.count)" }.joined(separator: ", "))
                            .font(.footnote)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }

                LazyVGrid(columns: usesSingleColumn
                    ? [GridItem(.flexible())]
                    : [GridItem(.adaptive(minimum: 132), spacing: 12)], spacing: 12) {
                    MetricTile(title: NativeStrings.text("Confirmed", languageCode: languageCode), value: snapshot.confirmedCount, symbol: "checkmark.circle")
                    MetricTile(title: NativeStrings.text("Needs review", languageCode: languageCode), value: snapshot.pendingReviewCount, symbol: "exclamationmark.circle")
                    MetricTile(title: NativeStrings.text("Falls recorded", languageCode: languageCode), value: snapshot.fallCount, symbol: Observation.Kind.fall.symbolName)
                    MetricTile(title: NativeStrings.text("Near-falls recorded", languageCode: languageCode), value: snapshot.nearFallCount, symbol: Observation.Kind.nearFall.symbolName)
                    MetricTile(title: NativeStrings.text("Freezing recorded", languageCode: languageCode), value: snapshot.freezingCount, symbol: Observation.Kind.freezing.symbolName)
                    MetricTile(title: NativeStrings.text("Tremor recorded", languageCode: languageCode), value: snapshot.tremorCount, symbol: Observation.Kind.tremor.symbolName)
                    MetricTile(title: "Marked Taken", value: snapshot.medicationTakenCount, symbol: "checkmark.circle")
                    MetricTile(title: "Marked Skip", value: snapshot.medicationSkippedCount, symbol: "forward.end")
                    MetricTile(title: "Sleep / energy entries", value: snapshot.sleepObservationCount, symbol: "bed.double")
                    MetricTile(title: "Mood entries", value: snapshot.moodObservationCount, symbol: "heart")
                }

                analyticsCard(title: NativeStrings.text("Freezing and tremor entries", languageCode: languageCode), symbol: "waveform.path") {
                    Chart(totals) { bucket in
                        LineMark(x: .value("Period", bucket.start), y: .value("Freezing entries", bucket.freezing))
                            .foregroundStyle(by: .value("Entry type", "Freezing"))
                            .symbol(by: .value("Entry type", "Freezing"))
                        LineMark(x: .value("Period", bucket.start), y: .value("Tremor entries", bucket.tremor))
                            .foregroundStyle(by: .value("Entry type", "Tremor"))
                            .symbol(by: .value("Entry type", "Tremor"))
                    }
                    .chartForegroundStyleScale(["Freezing": Palette.blue, "Tremor": Palette.jade])
                    .chartYAxis { AxisMarks(position: .leading) }
                    .frame(height: 200)
                    .animation(chartAnimation, value: selectedWindow)
                    .animation(chartAnimation, value: model.observations.count)
                    Text(totals.map {
                        "\($0.start.formatted(date: .abbreviated, time: .omitted)): freezing \($0.freezing), tremor \($0.tremor)"
                    }.joined(separator: ". "))
                        .font(.footnote)
                        .fixedSize(horizontal: false, vertical: true)
                    Text("Counts show entries saved, not symptom frequency or severity.")
                        .font(.footnote)
                }

                analyticsCard(title: NativeStrings.text("Time of day entries were recorded", languageCode: languageCode), symbol: "clock") {
                    Chart(snapshot.hourlyCounts) { hour in
                        BarMark(x: .value("Hour", hour.hour), y: .value("Saved entries", hour.count))
                            .foregroundStyle(Palette.blue)
                    }
                    .chartXAxis {
                        AxisMarks(values: .stride(by: 4)) { value in
                            AxisValueLabel {
                                if let hour = value.as(Int.self) { Text(String(format: "%02d:00", hour)) }
                            }
                        }
                    }
                    .chartYAxis { AxisMarks(position: .leading) }
                    .frame(height: 200)
                    .animation(chartAnimation, value: selectedWindow)
                    .animation(chartAnimation, value: model.observations.count)
                    Text(hourlySummary)
                        .font(.footnote)
                        .fixedSize(horizontal: false, vertical: true)
                }

                analyticsCard(title: NativeStrings.text("Source breakdown", languageCode: languageCode), symbol: "square.stack.3d.up") {
                    ForEach(snapshot.sourceCounts) { source in
                        HStack {
                            Text(NativeStrings.text(source.source.analyticsLabel, languageCode: languageCode))
                            Spacer(minLength: 12)
                            Text("\(source.count)")
                                .font(.body.weight(.semibold).monospacedDigit())
                                .accessibilityLabel("\(source.count)")
                        }
                        .font(.callout)
                    }
                }

                analyticsCard(title: NativeStrings.text("Fall and near-fall entries", languageCode: languageCode), symbol: "figure.fall") {
                    if snapshot.fallHistory.isEmpty {
                        Text(NativeStrings.text("No fall or near-fall entries were saved in this period.", languageCode: languageCode))
                            .font(.callout)
                    } else {
                        ForEach(snapshot.fallHistory.prefix(5)) { entry in
                            VStack(alignment: .leading, spacing: 4) {
                                Label(entry.kind.title(), systemImage: entry.kind.symbolName)
                                    .font(.callout.weight(.semibold))
                                Text("\(historyTimeLabel(entry)) · \(NativeStrings.text(entry.source.analyticsLabel, languageCode: languageCode))")
                                    .font(.footnote)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                        }
                    }
                }

                Text(NativeStrings.text("Descriptive counts of entries saved in ParkinKind. These do not measure disease progression or predict what may happen.", languageCode: languageCode))
                    .font(.footnote)
                Text(NativeStrings.text("Entries are grouped by the time they were saved in ParkinKind. Imported records may also have a separate occurrence time. A zero count means no entries were recorded in this app for the selected period.", languageCode: languageCode))
                    .font(.footnote)
            }
            .foregroundColor(Palette.navy)
            .padding(20)
            .frame(maxWidth: 680)
            .frame(maxWidth: .infinity)
            .padding(.bottom, dynamicTypeSize.isAccessibilitySize ? 176 : 64)
        }
        .accessibilityIdentifier("insights.scrollView")
        .background(Palette.page)
        .navigationTitle(NativeStrings.text("Insights", languageCode: languageCode))
        .navigationBarTitleDisplayMode(.inline)
    }

    private func analyticsCard<Content: View>(
        title: String,
        symbol: String,
        @ViewBuilder content: () -> Content
    ) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            Label(title, systemImage: symbol)
                .font(.title3.bold())
                .accessibilityAddTraits(.isHeader)
            content()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(Palette.chartSurface)
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    private func historyTimeLabel(_ entry: ObservationAnalyticsService.FallRecord) -> String {
        let occurrence = entry.occurredAt.formatted(date: .abbreviated, time: .shortened)
        let recorded = entry.recordedAt.formatted(date: .abbreviated, time: .shortened)
        guard entry.source != .manual else { return "Recorded in ParkinKind: \(recorded)" }
        guard entry.recordedAt != entry.occurredAt else { return "Occurred: \(occurrence)" }
        return "Occurred: \(occurrence) · Recorded in ParkinKind: \(recorded)"
    }
}

private struct MetricTile: View {
    let title: String
    let value: Int
    let symbol: String
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label(title, systemImage: symbol)
                .font(.footnote.weight(.semibold))
                .fixedSize(horizontal: false, vertical: true)
            Text("\(value)")
                .font(.title2.bold().monospacedDigit())
                .accessibilityLabel("\(title): \(value)")
                .contentTransition(reduceMotion ? .identity : .numericText())
                .animation(ParkinKindMotion.animation(.chartUpdate, reduceMotion: reduceMotion), value: value)
        }
        .frame(maxWidth: .infinity, minHeight: 88, alignment: .leading)
        .padding(14)
        .background(Palette.surface)
        .clipShape(RoundedRectangle(cornerRadius: 14))
    }
}

private enum HistoryEditor: Identifiable {
    case note(Observation)
    case medication(Observation)

    var id: UUID {
        switch self {
        case .note(let item), .medication(let item): return item.id
        }
    }
}

private struct HistoryView: View {
    @EnvironmentObject private var model: DiaryModel
    @AppStorage("pdbridge.language") private var languageCode = NativeLanguage.english.rawValue
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @FocusState private var searchFocused: Bool
    @State private var editing: HistoryEditor?
    @State private var query = ""
    @State private var statusFilter = ObservationHistoryQuery.Status.all
    @State private var kindFilter = "all"
    @State private var sourceFilter = "all"
    @State private var dateWindow = ObservationHistoryQuery.DateWindow.allTime

    private var selectedKind: Observation.Kind? {
        kindFilter == "all" ? nil : Observation.Kind(rawValue: kindFilter)
    }

    private var selectedSource: Observation.Origin? {
        sourceFilter == "all" ? nil : Observation.Origin(rawValue: sourceFilter)
    }

    private var filteredEntries: [Observation] {
        ObservationHistoryQuery.filter(
            model.observations,
            query: query,
            status: statusFilter,
            kind: selectedKind,
            source: selectedSource,
            dateWindow: dateWindow,
            kindLabel: { $0.title(languageCode: languageCode) },
            sourceLabel: { $0.analyticsLabel }
        )
    }

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 16) {
                DemoBanner()
                if let removed = model.lastRemoved {
                    Button {
                        model.undo()
                    } label: {
                        Label("Undo deletion of \(removed.kind.title(languageCode: languageCode))", systemImage: "arrow.uturn.backward")
                    }
                        .buttonStyle(ActionStyle())
                        .accessibilityHint("Restores the entry that was just deleted.")
                }
                if let notice = model.notice { NoticeBanner(message: notice, tone: model.noticeTone) }
                TextField(
                    NativeStrings.text("Search entries", languageCode: languageCode),
                    text: $query,
                    prompt: Text(NativeStrings.text("Search entries", languageCode: languageCode))
                        .foregroundColor(Palette.ink)
                )
                    .focused($searchFocused)
                    .submitLabel(.search)
                    .onSubmit { searchFocused = false }
                    .textFieldStyle(.roundedBorder)
                    .frame(minHeight: 56)
                    .accessibilityLabel("Search history entries")
                    .accessibilityHint("Searches current and earlier wording, event type, and source.")
                Picker("History review status", selection: $statusFilter) {
                    ForEach(ObservationHistoryQuery.Status.allCases) { option in
                        Text(option.title(languageCode: languageCode)).tag(option)
                    }
                }
                .pickerStyle(.segmented)
                .frame(minHeight: 56)
                .accessibilityLabel("Filter by review status")
                .accessibilityValue(statusFilter.title(languageCode: languageCode))

                LazyVGrid(columns: dynamicTypeSize.isAccessibilitySize
                    ? [GridItem(.flexible())]
                    : [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 8) {
                    Picker("Date range", selection: $dateWindow) {
                        Text(NativeStrings.text("All time", languageCode: languageCode)).tag(ObservationHistoryQuery.DateWindow.allTime)
                        Text(NativeStrings.text("Last 7 days", languageCode: languageCode)).tag(ObservationHistoryQuery.DateWindow.sevenDays)
                        Text(NativeStrings.text("Last 30 days", languageCode: languageCode)).tag(ObservationHistoryQuery.DateWindow.thirtyDays)
                        Text(NativeStrings.text("Last 90 days", languageCode: languageCode)).tag(ObservationHistoryQuery.DateWindow.ninetyDays)
                    }
                    .pickerStyle(.menu)
                    .frame(maxWidth: .infinity, minHeight: 56)
                    .accessibilityIdentifier("history.dateWindow")

                    Picker("Event type", selection: $kindFilter) {
                        Text(NativeStrings.text("All types", languageCode: languageCode)).tag("all")
                        ForEach(Observation.Kind.allCases, id: \.rawValue) { kind in
                            Text(kind.title(languageCode: languageCode)).tag(kind.rawValue)
                        }
                    }
                    .pickerStyle(.menu)
                    .frame(maxWidth: .infinity, minHeight: 56)
                    .accessibilityIdentifier("history.kindFilter")

                    Picker("Entry source", selection: $sourceFilter) {
                        Text(NativeStrings.text("All sources", languageCode: languageCode)).tag("all")
                        ForEach(Observation.Origin.allCases, id: \.rawValue) { source in
                            Text(source.analyticsLabel).tag(source.rawValue)
                        }
                    }
                    .pickerStyle(.menu)
                    .frame(maxWidth: .infinity, minHeight: 56)
                    .accessibilityIdentifier("history.sourceFilter")
                }
                if model.observations.isEmpty {
                    VStack(alignment: .leading, spacing: 10) {
                        Label("No entries yet", systemImage: "tray")
                            .font(.title3.bold())
                        Text(NativeBuildCopy.historyEmpty)
                            .font(.body)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(18)
                    .background(Palette.surface)
                    .clipShape(RoundedRectangle(cornerRadius: 14))
                } else if filteredEntries.isEmpty {
                    Label("No entries match this search or filter.", systemImage: "magnifyingglass")
                        .font(.body)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(18)
                        .background(Palette.surface)
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                }
                ForEach(Array(filteredEntries.enumerated()), id: \.element.id) { index, item in
                    if index == 0 || Calendar.current.dateInterval(of: .weekOfYear, for: filteredEntries[index - 1].recordedAt)?.start != Calendar.current.dateInterval(of: .weekOfYear, for: item.recordedAt)?.start {
                        Text("Week of \((Calendar.current.dateInterval(of: .weekOfYear, for: item.recordedAt)?.start ?? item.recordedAt).formatted(.dateTime.month(.abbreviated).day()))")
                            .font(.headline)
                            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                            .padding(.horizontal, 14)
                            .background(Palette.sage)
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                            .accessibilityAddTraits(.isHeader)
                    }
                    HStack(alignment: .top, spacing: 10) {
                    HistoryTimelineMarker(isLast: index == filteredEntries.count - 1)
                    VStack(alignment: .leading, spacing: 12) {
                        VStack(alignment: .leading, spacing: 4) {
                            Label(item.kind.title(languageCode: languageCode), systemImage: item.kind.symbolName)
                                .font(.title3.bold())
                                .accessibilityAddTraits(.isHeader)
                            Text(ObservationTimeLabels.primaryDisplay(for: item))
                                .font(.caption)
                                .fixedSize(horizontal: false, vertical: true)
                            if let recorded = ObservationTimeLabels.secondaryRecordedDisplay(for: item) {
                                Text(recorded)
                                    .font(.caption)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                        }
                        if let voiceNote = item.voiceNote {
                            VoiceNotePlayerView(attachment: voiceNote)
                        } else {
                            Text(verbatim: item.savedText)
                                .font(.body)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .contentTransition(reduceMotion ? .identity : .opacity)
                                .animation(ParkinKindMotion.animation(.successConfirmation, reduceMotion: reduceMotion), value: item.savedText)
                        }
                        if let customLabel = item.details.customLabel {
                            Text("Custom observation: \(customLabel)")
                                .font(.footnote.weight(.semibold))
                        }
                        Text(NativeStrings.text(item.origin.sourceLabel, languageCode: languageCode))
                            .font(.footnote)
                        Text(item.details.author.label)
                            .font(.footnote)
                            .accessibilityIdentifier("history.author.\(item.id.uuidString)")
                        if let dose = item.details.medicationDose {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("\(dose.status.rawValue.capitalized) · \(dose.medicationName) · \(dose.prescribedDose)")
                                    .font(.callout.weight(.semibold))
                                Text("Scheduled: \(dose.scheduledAt.formatted(date: .abbreviated, time: .shortened))")
                                    .font(.footnote)
                                if let intakeAt = dose.intakeAt {
                                    Text("Recorded Taken at: \(intakeAt.formatted(date: .abbreviated, time: .shortened))")
                                        .font(.footnote)
                                }
                            }
                            .accessibilityElement(children: .combine)
                        }
                        if item.savedText != item.originalText {
                            Label("Edited · original wording preserved", systemImage: "pencil")
                                .font(.footnote.weight(.semibold))
                                .foregroundColor(Palette.teal)
                        }
                        if item.origin == .fictionalWatch {
                            Text("Watch event ID: \(item.sourceRecordID ?? "Unavailable")")
                                .font(.footnote)
                                .fixedSize(horizontal: false, vertical: true)
                                .textSelection(.enabled)
                        }
                        if item.confirmation == .pendingReview {
                            Text("Needs your confirmation before appointment use")
                                .font(.footnote.weight(.bold))
                            Button(NativeStrings.text(NativeBuildCopy.confirmEventLabel, languageCode: languageCode)) { model.confirm(item.id) }
                                .buttonStyle(ActionStyle(prominent: true))
                                .disabled(!model.canWrite)
                            Button(NativeStrings.text("Discard event", languageCode: languageCode)) { model.remove(item.id) }
                                .buttonStyle(ActionStyle(destructive: true))
                                .disabled(!model.canWrite)
                        } else {
                            Toggle(NativeStrings.text("Include in appointment", languageCode: languageCode), isOn: Binding(
                                get: { model.observations.first(where: { $0.id == item.id })?.includeInAppointment ?? false },
                                set: { model.include(item.id, value: $0) }
                            ))
                            .tint(Palette.teal)
                            .frame(minHeight: 56)
                            .accessibilityIdentifier("history.includeInAppointment.\(item.id.uuidString)")
                            .accessibilityValue(item.includeInAppointment ? "Included in appointment" : "Set aside from appointment")
                            .disabled(!model.canWrite)
                        }
                        if item.savedText != item.originalText || !item.previousWording.isEmpty {
                            DisclosureGroup(NativeStrings.text("Original wording and corrections", languageCode: languageCode)) {
                                VStack(alignment: .leading, spacing: 8) {
                                    Text("Originally recorded")
                                        .font(.caption.weight(.semibold))
                                    Text(verbatim: item.originalText)
                                    ForEach(item.priorCorrections.indices, id: \.self) { index in
                                        Text("Earlier wording \(index + 1)")
                                            .font(.caption.weight(.semibold))
                                        Text(verbatim: item.priorCorrections[index])
                                    }
                                }
                            }
                            .accessibilityHint("Shows the original wording and saved corrections")
                            .frame(minHeight: 56, alignment: .leading)
                        }
                        HStack(spacing: 10) {
                            if item.voiceNote == nil {
                                Button(item.details.medicationDose == nil
                                       ? NativeStrings.text("Edit", languageCode: languageCode)
                                       : "Correct medication record") {
                                    editing = item.details.medicationDose == nil ? .note(item) : .medication(item)
                                }
                                    .buttonStyle(ActionStyle())
                                    .disabled(!model.canWrite)
                            }
                            Button(NativeStrings.text("Delete", languageCode: languageCode)) { model.remove(item.id) }
                                .buttonStyle(ActionStyle(destructive: true))
                                .disabled(!model.canWrite)
                        }
                    }
                    .foregroundColor(Palette.ink)
                    .padding(16)
                    .background(Palette.surface)
                    .clipShape(RoundedRectangle(cornerRadius: 16))
                    .overlay(RoundedRectangle(cornerRadius: 16).stroke(Palette.line))
                    }
                }
            }
            .padding(20)
            .frame(maxWidth: 680)
            .frame(maxWidth: .infinity)
            .padding(.bottom, dynamicTypeSize.isAccessibilitySize ? 176 : 64)
        }
        .scrollDismissesKeyboard(.interactively)
        .background(Palette.page)
        .navigationTitle(NativeStrings.text("History", languageCode: languageCode))
        .navigationBarTitleDisplayMode(.inline)
        .onChange(of: model.sensitiveStateGeneration) { _, _ in
            query = ""
            editing = nil
        }
        .sheet(item: $editing) { destination in
            switch destination {
            case .note(let item): NoteEditor(item: item)
            case .medication(let item): MedicationDoseCorrectionView(item: item)
            }
        }
    }
}

private struct HistoryTimelineMarker: View {
    let isLast: Bool

    var body: some View {
        VStack(spacing: 0) {
            Circle()
                .fill(Palette.teal)
                .frame(width: 14, height: 14)
                .padding(.top, 21)
            if !isLast {
                Rectangle()
                    .fill(Palette.line)
                    .frame(width: 2)
                    .frame(maxHeight: .infinity)
            }
        }
        .frame(width: 18)
        .frame(maxHeight: .infinity, alignment: .top)
        .accessibilityHidden(true)
    }
}

private struct VoiceNotePlayerView: View {
    let attachment: VoiceNoteAttachment
    @StateObject private var playback = VoiceNotePlaybackController()

    private var durationLabel: String {
        let seconds = Int(attachment.durationSeconds.rounded())
        return "\(seconds / 60):\(String(format: "%02d", seconds % 60))"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("Original voice note · not transcribed", systemImage: "waveform")
                .font(.body.weight(.semibold))
            Text("\(attachment.spokenLanguage.label) · \(durationLabel)")
                .font(.footnote)
            Button(playback.isPlaying ? "Stop playback" : "Play original audio") {
                playback.toggle(attachment)
            }
            .buttonStyle(ActionStyle())
            .accessibilityLabel(playback.isPlaying ? "Stop original voice note playback" : "Play original voice note")
            .accessibilityHint("Plays the saved recording on this iPhone. The recording has no transcript.")
            if !playback.status.isEmpty {
                Text(playback.status)
                    .font(.footnote)
                    .accessibilityAddTraits(.updatesFrequently)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(Palette.page)
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .onDisappear { playback.stop() }
    }
}

@MainActor
private final class VoiceInputLevelModel: ObservableObject {
    @Published private(set) var level: CGFloat = 0

    var spokenLevel: String {
        switch level {
        case ..<0.15: return "Low input level"
        case ..<0.55: return "Moderate input level"
        default: return "Strong input level"
        }
    }

    func update(_ level: CGFloat) {
        self.level = min(1, max(0, level))
    }
}

private struct VoiceInputLevelMeter: View {
    @ObservedObject var model: VoiceInputLevelModel
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private let barScales: [CGFloat] = [0.32, 0.48, 0.70, 0.88, 1.0, 0.88, 0.70, 0.48, 0.32]

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Microphone input level")
                .font(.callout.weight(.semibold))
            HStack(alignment: .center, spacing: 6) {
                ForEach(barScales.indices, id: \.self) { index in
                    let scale = barScales[index]
                    Capsule()
                        .fill(Palette.brandGradient)
                        .frame(width: 8, height: 5 + 30 * model.level * scale)
                        .frame(maxHeight: 38)
                        .animation(ParkinKindMotion.animation(.audioMeter, reduceMotion: reduceMotion), value: model.level)
                }
            }
            .frame(maxWidth: .infinity, minHeight: 40)
        }
        .padding(12)
        .background(Palette.surface)
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Live microphone input level")
        .accessibilityValue(model.spokenLevel)
        .accessibilityHint("Approximate input level only. It does not identify words or create a transcript.")
        .accessibilityIdentifier("voice.inputLevel")
    }
}

private struct VoiceNoteRecorderView: View {
    @EnvironmentObject private var model: DiaryModel
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @StateObject private var capture = LocalVoiceCapture()
    @StateObject private var inputLevel = VoiceInputLevelModel()
    @State private var spokenLanguage = VoiceNoteAttachment.SpokenLanguage.unspecified
    @State private var author = Observation.Author.patient
    @State private var saved = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    DemoBanner()
                    Text("Voice note")
                        .font(.largeTitle.bold())
                        .accessibilityAddTraits(.isHeader)
                    Text("Record in any spoken language, including Gujarati, Hindi, or Kutchi. Transcription is not required. The original audio is saved in this iPhone’s encrypted vault and is not uploaded. The recording screen asks for microphone access only after you tap Start recording.")
                        .font(.body)
                    Picker("Spoken language (optional)", selection: $spokenLanguage) {
                        ForEach(VoiceNoteAttachment.SpokenLanguage.allCases) { language in
                            Text(language.label).tag(language)
                        }
                    }
                    .pickerStyle(.menu)
                    .frame(minHeight: 56)
                    .accessibilityLabel("Spoken language tag, optional. This does not translate or transcribe the recording.")
                    Picker("Recorded by", selection: $author) {
                        Text("Patient").tag(Observation.Author.patient)
                        Text("Caregiver-assisted").tag(Observation.Author.caregiverAssisted)
                    }
                    .pickerStyle(.menu)
                    .frame(minHeight: 52)
                    .accessibilityHint("Choose caregiver-assisted only with the person's permission.")

                    if capture.isRecording {
                        Text("Recording · \(capture.elapsedSeconds / 60):\(String(format: "%02d", capture.elapsedSeconds % 60))")
                            .font(.title2.bold())
                            .accessibilityLabel("Recording in progress, \(capture.elapsedSeconds) seconds")
                        VoiceInputLevelMeter(model: inputLevel)
                        Button("Stop and review") { capture.stopAndReview() }
                            .buttonStyle(ActionStyle(prominent: true))
                    } else if let recording = capture.reviewedRecording {
                        Label("Recording ready to review · not transcribed", systemImage: "waveform")
                            .font(.body.weight(.semibold))
                        Text("\(recording.spokenLanguage.label) · \(Int(recording.durationSeconds.rounded())) seconds")
                            .font(.footnote)
                        Button(capture.isPlaying ? "Stop playback" : "Play recording") {
                            capture.playReviewedRecording()
                        }
                        .buttonStyle(ActionStyle())
                        .accessibilityHint("Listen to the original recording before saving. No transcript is created.")
                        Button("Save voice note") {
                            guard model.addVoiceNote(recording, author: author) else { return }
                            saved = true
                            capture.discard()
                            dismiss()
                        }
                        .buttonStyle(ActionStyle(prominent: true))
                        .disabled(!model.canWrite)
                    } else {
                        Button {
                            capture.start(language: spokenLanguage)
                        } label: {
                            Text(capture.isStarting ? "Waiting for permission…" : "Start recording")
                                .contentTransition(.opacity)
                        }
                        .buttonStyle(ActionStyle(prominent: true))
                        .animation(ParkinKindMotion.animation(.loadingTransition, reduceMotion: reduceMotion), value: capture.isStarting)
                        .disabled(!model.canWrite || capture.isStarting)
                    }

                    Text(capture.status)
                        .font(.callout.weight(.semibold))
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(14)
                        .background(Palette.surface)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                        .accessibilityElement(children: .combine)
                        .accessibilityAddTraits(.updatesFrequently)

                    Button("Discard recording and close", role: .cancel) {
                        capture.discard()
                        dismiss()
                    }
                    .buttonStyle(ActionStyle())
                }
                .foregroundColor(Palette.ink)
                .padding(20)
                .frame(maxWidth: 680)
                .frame(maxWidth: .infinity)
                .padding(.bottom, 40)
            }
            .background(Palette.page)
            .navigationTitle("Voice note")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        capture.discard()
                        dismiss()
                    }
                }
            }
            .onDisappear {
                capture.onInputLevelUpdate = nil
                if !saved { capture.discard() }
            }
            .onAppear {
                capture.onInputLevelUpdate = { [inputLevel] level in
                    inputLevel.update(level)
                }
            }
            .onChange(of: spokenLanguage) { _, language in
                capture.updateSpokenLanguage(language)
            }
            .onChange(of: scenePhase) { _, phase in
                if phase == .background && capture.isRecording {
                    capture.stopAndReview()
                }
            }
        }
    }
}

private struct HelpView: View {
    @EnvironmentObject private var model: DiaryModel
    @Environment(\.dismiss) private var dismiss
    @FocusState private var focusedField: InputField?
    @State private var showCallReview = false
    @State private var caregiverName = ""
    @State private var caregiverPhone = ""

    private enum InputField: Hashable {
        case caregiverName
        case caregiverPhone
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    DemoBanner()
                    Text("Help")
                        .font(.largeTitle.bold())
                        .accessibilityAddTraits(.isHeader)
                    Text("ParkinKind does not monitor emergencies, contact anyone automatically, or provide emergency response. If someone is in immediate danger, contact local emergency services directly.")
                        .font(.body.weight(.semibold))
                        .foregroundColor(Palette.danger)
                        .padding(16)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Palette.surface)
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                    Text("Enter caregiver details only when you want to place a call. ParkinKind does not save them, request or share your location, or place calls automatically. Review the details before choosing the separate Phone action.")
                        .font(.body)
                    TextField("Caregiver name", text: $caregiverName)
                        .textInputAutocapitalization(.words)
                        .autocorrectionDisabled()
                        .textFieldStyle(.roundedBorder)
                        .frame(minHeight: 56)
                        .focused($focusedField, equals: .caregiverName)
                        .accessibilityLabel("Caregiver name")
                        .accessibilityHint("Used only for this call review. It is not saved.")
                        .accessibilityIdentifier("help.caregiverName")
                    TextField("Phone number", text: $caregiverPhone)
                        .keyboardType(.phonePad)
                        .textFieldStyle(.roundedBorder)
                        .frame(minHeight: 56)
                        .focused($focusedField, equals: .caregiverPhone)
                        .accessibilityLabel("Phone number")
                        .accessibilityHint("Enter at least three digits. The number is not saved.")
                        .accessibilityIdentifier("help.caregiverPhone")
                    if !caregiverPhone.isEmpty && !isValidPhone(caregiverPhone) {
                        Text("Enter 3–20 digits. Spaces, parentheses, periods, and hyphens are okay.")
                            .font(.callout)
                            .foregroundColor(Palette.danger)
                            .accessibilityLabel("Invalid phone number. Enter 3 to 20 digits.")
                            .accessibilityIdentifier("help.phoneValidationError")
                    }
                    Button("Review call details") {
                        focusedField = nil
                        showCallReview = true
                    }
                    .disabled(!canReviewCall)
                    .buttonStyle(ActionStyle(prominent: true))
                    .accessibilityHint("Shows the name and number before opening Phone. No call is placed by ParkinKind.")
                    .accessibilityIdentifier("help.reviewCallDetails")
                    Text("Name and number stay temporarily in this screen and are cleared when you leave Help.")
                        .font(.footnote)
                    if let notice = model.notice { NoticeBanner(message: notice, tone: model.noticeTone) }
                }
                .foregroundColor(Palette.ink)
                .padding(20)
                .frame(maxWidth: 680)
                .frame(maxWidth: .infinity)
                .padding(.bottom, 40)
            }
            .background(Palette.page)
            .foregroundColor(Palette.ink)
            .tint(Palette.teal)
            .navigationTitle("Help")
            .navigationBarTitleDisplayMode(.inline)
            .scrollDismissesKeyboard(.interactively)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                        .accessibilityHint("Returns to Home without placing a call.")
                }
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("Done") { focusedField = nil }
                        .accessibilityIdentifier("help.keyboardDone")
                }
            }
            .sheet(isPresented: $showCallReview) {
                NavigationStack {
                    VStack(alignment: .leading, spacing: 18) {
                        Text("Review call")
                            .font(.largeTitle.bold())
                            .accessibilityAddTraits(.isHeader)
                        Text("Caregiver: \(caregiverName.trimmingCharacters(in: .whitespacesAndNewlines))")
                            .accessibilityLabel("Caregiver: \(caregiverName.trimmingCharacters(in: .whitespacesAndNewlines))")
                            .accessibilityIdentifier("help.reviewCaregiverName")
                        Text("Phone number: \(normalizedPhone)")
                            .monospacedDigit()
                            .accessibilityLabel("Phone number: \(normalizedPhone)")
                            .accessibilityIdentifier("help.reviewPhoneNumber")
                        Text("ParkinKind will not call automatically. Open Phone only if these details are correct; the Phone app may show another confirmation.")
                            .font(.body)
                        Spacer(minLength: 12)
                        Button("Open Phone") {
                            showCallReview = false
                            openCaregiverCall()
                        }
                        .buttonStyle(ActionStyle(prominent: true))
                        .accessibilityIdentifier("help.openPhone")
                        Button("Cancel", role: .cancel) {
                            showCallReview = false
                            clearCallDetails()
                        }
                        .buttonStyle(ActionStyle())
                        .accessibilityIdentifier("help.cancelReview")
                    }
                    .padding(20)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Palette.page)
                    .foregroundColor(Palette.ink)
                    .navigationTitle("Review call")
                    .navigationBarTitleDisplayMode(.inline)
                }
                .presentationDetents([.medium, .large])
            }
            .onDisappear {
                clearCallDetails()
            }
        }
    }

    private var normalizedPhone: String {
        let allowed = CharacterSet(charactersIn: "+0123456789*#,;")
        return String(caregiverPhone.unicodeScalars.filter { allowed.contains($0) })
    }

    private var canReviewCall: Bool {
        !caregiverName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && isValidPhone(caregiverPhone)
    }

    private func isValidPhone(_ phone: String) -> Bool {
        let acceptedInput = CharacterSet(charactersIn: "+0123456789*#,;()- .")
        guard phone.unicodeScalars.allSatisfy({ acceptedInput.contains($0) }) else { return false }
        let normalized = Self.normalizedPhone(phone)
        let digits = normalized.unicodeScalars.filter { 48...57 ~= $0.value }.count
        let plusCount = normalized.filter { $0 == "+" }.count
        return (3...20).contains(digits)
            && plusCount <= 1
            && (plusCount == 0 || normalized.first == "+")
    }

    private static func normalizedPhone(_ phone: String) -> String {
        let allowed = CharacterSet(charactersIn: "+0123456789*#,;")
        return String(phone.unicodeScalars.filter { allowed.contains($0) })
    }

    private func clearCallDetails() {
        caregiverName = ""
        caregiverPhone = ""
    }

    private func openCaregiverCall() {
        let number = normalizedPhone
        guard canReviewCall else {
            model.showNotice("Enter a caregiver name and a valid phone number before reviewing.", tone: .error)
            return
        }
        var components = URLComponents()
        components.scheme = "tel"
        components.path = number
        guard let url = components.url else {
            model.showNotice("A call could not be opened. No call was placed.", tone: .error)
            return
        }
        UIApplication.shared.open(url, options: [:]) { opened in
            DispatchQueue.main.async {
                self.model.showNotice(
                    opened
                        ? "Phone opened. Review its call confirmation before calling."
                        : "This device cannot open a phone call. No call was placed.",
                    tone: opened ? .info : .error
                )
            }
        }
    }
}

private struct CountTile: View {
    let title: String
    let count: Int

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("\(count)")
                .font(.title2.bold())
            Text(title).font(.footnote.weight(.semibold))
        }
        .foregroundColor(Palette.ink)
        .frame(maxWidth: .infinity, minHeight: 72, alignment: .leading)
        .padding(14)
        .background(Palette.surface)
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(title): \(count)")
    }
}

private struct AppointmentView: View {
    @EnvironmentObject private var model: DiaryModel
    @AppStorage("pdbridge.language") private var languageCode = NativeLanguage.english.rawValue
    @AppStorage("pdbridge.comfortMode") private var comfortMode = false
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let onOpenHistory: () -> Void
    let historyTransition: Namespace.ID
    @State private var reportPreviewExpanded = false
    @State private var reportPeriod = VisitPeriod.thirtyDays
    @State private var reportCategory = "all"
    @State private var customStartDate = Calendar.current.date(byAdding: .day, value: -6, to: Calendar.current.startOfDay(for: Date())) ?? Date()
    @State private var customEndDate = Date()

    private enum VisitPeriod: String, CaseIterable, Identifiable {
        case sevenDays, thirtyDays, ninetyDays, custom, allTime
        var id: String { rawValue }
        var title: String {
            switch self {
            case .sevenDays: return "Last 7 days"
            case .thirtyDays: return "Last 30 days"
            case .ninetyDays: return "Last 90 days"
            case .custom: return "Custom dates"
            case .allTime: return "All selected dates"
            }
        }
    }

    private var usesSingleColumn: Bool { comfortMode || dynamicTypeSize.isAccessibilitySize }

    private var selectedReportRange: DateInterval? {
        guard reportPeriod != .allTime else { return nil }
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        let start: Date
        let endDay: Date
        switch reportPeriod {
        case .sevenDays:
            start = calendar.date(byAdding: .day, value: -6, to: today) ?? today
            endDay = today
        case .thirtyDays:
            start = calendar.date(byAdding: .day, value: -29, to: today) ?? today
            endDay = today
        case .ninetyDays:
            start = calendar.date(byAdding: .day, value: -89, to: today) ?? today
            endDay = today
        case .custom:
            start = calendar.startOfDay(for: customStartDate)
            endDay = calendar.startOfDay(for: customEndDate)
        case .allTime:
            return nil
        }
        guard endDay >= start else { return DateInterval(start: start, end: start) }
        guard let end = calendar.date(byAdding: .day, value: 1, to: endDay) else {
            return DateInterval(start: start, end: start)
        }
        return DateInterval(start: start, end: end)
    }

    var body: some View {
        let confirmedEntries = model.observations.filter { $0.confirmation == .userConfirmed }
        let selectedEntries = AppointmentReport.selectedEntries(from: model.observations)
        let range = selectedReportRange
        let category = Observation.Category(rawValue: reportCategory)
        let entries = AppointmentReport.filteredEntries(from: model.observations,
                                                        recordedIn: range, category: category)
        let availableEntries = AppointmentReport.availableEntries(from: model.observations,
                                                                  recordedIn: range, category: category)
        let reportText = factualReportText(entries, languageCode: languageCode)
        let occurrenceDates = entries.map(\.occurredAt).sorted()
        let categoryCounts = Observation.Category.allCases.map { category in
            AppointmentCategoryCount(category: category, count: entries.filter { $0.kind.category == category }.count)
        }.filter { $0.count > 0 }

        ScrollViewReader { scrollProxy in
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 18) {
                DemoBanner()
                if let notice = model.notice { NoticeBanner(message: notice, tone: model.noticeTone) }
                Text("Prepare for your visit")
                    .font(.largeTitle.bold())
                    .foregroundColor(Palette.navy)
                    .accessibilityAddTraits(.isHeader)
                Text("A simple summary of selected records to discuss with your care team.")
                    .font(.body)
                openHistoryButton
                Picker("Reporting period", selection: $reportPeriod) {
                    ForEach(VisitPeriod.allCases) { period in
                        Text(period.title).tag(period)
                    }
                }
                .pickerStyle(.menu)
                .frame(minHeight: 56)
                .accessibilityIdentifier("appointment.period")
                if reportPeriod == .custom {
                    DatePicker("From", selection: $customStartDate,
                               in: Date.distantPast...Calendar.current.startOfDay(for: customEndDate),
                               displayedComponents: .date)
                        .datePickerStyle(.compact)
                        .accessibilityIdentifier("appointment.customStart")
                    DatePicker("Through", selection: $customEndDate,
                               in: Calendar.current.startOfDay(for: customStartDate)...Date.distantFuture,
                               displayedComponents: .date)
                        .datePickerStyle(.compact)
                        .accessibilityIdentifier("appointment.customEnd")
                }
                Picker("Category", selection: $reportCategory) {
                    Text("All categories").tag("all")
                    ForEach(Observation.Category.allCases) { option in
                        Text(NativeStrings.categoryTitle(option, languageCode: languageCode)).tag(option.rawValue)
                    }
                }
                .pickerStyle(.menu)
                .frame(minHeight: 56)
                .accessibilityIdentifier("appointment.categoryFilter")
                if selectedEntries.count > entries.count {
                    Text("\(selectedEntries.count - entries.count) selected entry or entries are outside the current report filters. Change the date range or category to view them.")
                        .font(.footnote)
                }
                if entries.isEmpty {
                    VStack(alignment: .leading, spacing: 12) {
                        Label(confirmedEntries.isEmpty ? "No confirmed entries yet" : "Nothing selected for this appointment yet",
                              systemImage: "doc.text.magnifyingglass")
                            .font(.title3.bold())
                        Text(confirmedEntries.isEmpty
                             ? NativeBuildCopy.appointmentPreparationHint
                             : "Your confirmed entries are still saved in History. Add only the items you want in this appointment list below.")
                            .font(.body)
                        if confirmedEntries.isEmpty {
                            Button("Review entries in History", action: onOpenHistory)
                                .buttonStyle(ActionStyle())
                                .accessibilityIdentifier("visits.reviewHistory")
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(18)
                    .background(Palette.surface)
                    .clipShape(RoundedRectangle(cornerRadius: 14))
                }

                Text("Your selected observations")
                    .font(.title2.bold())
                    .foregroundColor(Palette.navy)
                LazyVGrid(columns: usesSingleColumn
                    ? [GridItem(.flexible())]
                    : [GridItem(.adaptive(minimum: 126), spacing: 12)], spacing: 12) {
                    CountTile(title: "Selected entries", count: entries.count)
                    ForEach(categoryCounts) { count in
                        CountTile(title: NativeStrings.categoryTitle(count.category, languageCode: languageCode), count: count.count)
                    }
                }
                Button {
                    withAnimation(ParkinKindMotion.animation(.cardExpansion, reduceMotion: reduceMotion)) {
                        reportPreviewExpanded = true
                    }
                } label: {
                    Label("Review report", systemImage: "doc.text")
                }
                .buttonStyle(ActionStyle(prominent: true, intelligence: true))
                .disabled(entries.isEmpty || model.storageError != nil)
                .accessibilityIdentifier("appointment.reviewReport")
                Button {
                    printFactualReport(reportText)
                } label: {
                    Label(NativeStrings.text("Print or save report", languageCode: languageCode), systemImage: "printer")
                }
                .buttonStyle(ActionStyle())
                .disabled(entries.isEmpty || model.storageError != nil)
                if !entries.isEmpty {
                    VStack(alignment: .leading, spacing: 12) {
                        Label("Selected entries by category", systemImage: "chart.bar")
                            .font(.title3.bold())
                            .accessibilityAddTraits(.isHeader)
                        Chart(categoryCounts) { category in
                            BarMark(
                                x: .value("Selected entries", category.count),
                                y: .value("Category", NativeStrings.categoryTitle(category.category, languageCode: languageCode))
                            )
                            .foregroundStyle(Palette.teal)
                            .annotation(position: .trailing) {
                                Text("\(category.count)").font(.caption.weight(.semibold))
                            }
                        }
                        .chartXAxis { AxisMarks(position: .bottom) }
                        .frame(height: max(120, CGFloat(categoryCounts.count) * 36))
                        .animation(ParkinKindMotion.animation(.chartUpdate, reduceMotion: reduceMotion), value: categoryCounts.map(\.count))
                        .accessibilityLabel("Bar chart of the selected appointment entries by category")
                        Text(categoryCounts.map {
                            "\(NativeStrings.categoryTitle($0.category, languageCode: languageCode)): \($0.count)"
                        }.joined(separator: ", "))
                            .font(.footnote)
                            .fixedSize(horizontal: false, vertical: true)
                            .accessibilityLabel("Selected entry counts. \(categoryCounts.map { "\(NativeStrings.categoryTitle($0.category, languageCode: languageCode)): \($0.count)" }.joined(separator: ". "))")
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(16)
                    .background(Palette.surface)
                    .clipShape(RoundedRectangle(cornerRadius: 14))

                    if let first = occurrenceDates.first, let last = occurrenceDates.last {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Occurrence dates in this report")
                                .font(.headline)
                            Text(first == last
                                ? first.formatted(date: .long, time: .shortened)
                                : "\(first.formatted(date: .abbreviated, time: .shortened)) – \(last.formatted(date: .abbreviated, time: .shortened))")
                                .font(.body)
                                .fixedSize(horizontal: false, vertical: true)
                            Text("Each entry also shows its saved time and source below.")
                                .font(.footnote)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(16)
                        .background(Palette.surface)
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                    }

                    DisclosureGroup("Preview printable report", isExpanded: Binding(
                        get: { reportPreviewExpanded },
                        set: { expanded in
                            withAnimation(ParkinKindMotion.animation(.cardExpansion, reduceMotion: reduceMotion)) {
                                reportPreviewExpanded = expanded
                            }
                        }
                    )) {
                        Text(verbatim: reportText)
                            .font(.body)
                            .textSelection(.enabled)
                            .fixedSize(horizontal: false, vertical: true)
                            .accessibilityIdentifier("appointment.reportPreviewText")
                            .padding(.top, 8)
                    }
                    .font(.headline)
                    .padding(16)
                    .background(Palette.surface)
                    .clipShape(RoundedRectangle(cornerRadius: 14))
                    .animation(ParkinKindMotion.animation(.cardExpansion, reduceMotion: reduceMotion), value: reportPreviewExpanded)
                    .id("appointment.reportPreview")
                }
                ForEach(entries) { item in
                    VStack(alignment: .leading, spacing: 8) {
                        Text(item.kind.title(languageCode: languageCode)).font(.headline)
                        if let voiceNote = item.voiceNote {
                            VoiceNotePlayerView(attachment: voiceNote)
                        } else {
                            Text(verbatim: item.savedText)
                        }
                        Text("\(ObservationTimeLabels.primaryDisplay(for: item)) · \(NativeStrings.text(item.origin.sourceLabel, languageCode: languageCode))")
                            .font(.footnote)
                        if let recorded = ObservationTimeLabels.secondaryRecordedDisplay(for: item) {
                            Text(recorded)
                                .font(.footnote)
                        }
                        if let sourceRecordID = item.sourceRecordID {
                            Text("Source reference: \(sourceRecordID)")
                                .font(.caption)
                                .textSelection(.enabled)
                        }
                        if item.savedText != item.originalText {
                            Label("Edited in History; original wording is preserved there.", systemImage: "pencil")
                                .font(.footnote.weight(.semibold))
                                .foregroundColor(Palette.teal)
                        }
                        Button("Set aside from this appointment") {
                            model.include(item.id, value: false)
                        }
                        .buttonStyle(ActionStyle())
                        .accessibilityHint("Keeps this entry in History but removes it from this appointment report.")
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(16)
                    .background(Palette.surface)
                    .clipShape(RoundedRectangle(cornerRadius: 14))
                }

                if !availableEntries.isEmpty {
                    Text("Saved in History, not in this report")
                        .font(.title2.bold())
                        .accessibilityAddTraits(.isHeader)
                    Text("These confirmed entries remain saved. Add one only if it belongs in this appointment list.")
                        .font(.callout)
                    ForEach(availableEntries) { item in
                        VStack(alignment: .leading, spacing: 8) {
                            Text(item.kind.title(languageCode: languageCode)).font(.headline)
                        if let voiceNote = item.voiceNote {
                            VoiceNotePlayerView(attachment: voiceNote)
                        } else {
                            Text(verbatim: item.savedText)
                        }
                            Text("\(ObservationTimeLabels.primaryDisplay(for: item)) · \(NativeStrings.text(item.origin.sourceLabel, languageCode: languageCode))")
                                .font(.footnote)
                            if let recorded = ObservationTimeLabels.secondaryRecordedDisplay(for: item) {
                                Text(recorded)
                                    .font(.footnote)
                            }
                            if let sourceRecordID = item.sourceRecordID {
                                Text("Source reference: \(sourceRecordID)")
                                    .font(.caption)
                                    .textSelection(.enabled)
                            }
                            Button("Add to this appointment") {
                                model.include(item.id, value: true)
                            }
                            .buttonStyle(ActionStyle(prominent: true))
                            .accessibilityHint("Includes this saved entry in the appointment report. It remains in History.")
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(16)
                        .background(Palette.surface)
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                    }
                }
                Text(NativeBuildCopy.appointmentDisclaimer)
                    .font(.footnote)
            }
            .foregroundColor(Palette.ink)
            .padding(20)
            .frame(maxWidth: 680)
            .frame(maxWidth: .infinity)
            .padding(.bottom, dynamicTypeSize.isAccessibilitySize ? 176 : 64)
        }
        .accessibilityIdentifier("appointment.scrollView")
        .background(Palette.page)
        .navigationTitle(NativeStrings.text("Visits", languageCode: languageCode))
        .navigationBarTitleDisplayMode(.inline)
        .onChange(of: reportPreviewExpanded) { _, expanded in
            guard expanded else { return }
            Task { @MainActor in
                await Task.yield()
                withAnimation(ParkinKindMotion.animation(.cardExpansion, reduceMotion: reduceMotion)) {
                    scrollProxy.scrollTo("appointment.reportPreview", anchor: .top)
                }
            }
        }
        }
    }

    @ViewBuilder
    private var openHistoryButton: some View {
        let button = Button(action: onOpenHistory) {
            Label("Open History", systemImage: "list.bullet.rectangle")
        }
        .buttonStyle(ActionStyle())
        .accessibilityIdentifier("visits.openHistory")
        .accessibilityHint("Opens your saved observations, corrections, inclusion choices, and caregiver attribution.")

        if #available(iOS 18.0, *), !reduceMotion {
            button.matchedTransitionSource(id: "parkinkind.visits.history", in: historyTransition)
        } else {
            button
        }
    }

    private func factualReportText(_ entries: [Observation], languageCode: String) -> String {
        AppointmentReport.text(
            from: entries,
            kindLabel: { $0.title(languageCode: languageCode) },
            sourceLabel: { $0.sourceLabel },
            dateLabel: { $0.formatted(date: .abbreviated, time: .shortened) }
        )
    }

    private func printFactualReport(_ reportText: String) {
        guard !reportText.isEmpty else { return }
        let formatter = UISimpleTextPrintFormatter(text: reportText)
        let controller = UIPrintInteractionController.shared
        let info = UIPrintInfo(dictionary: nil)
        info.jobName = "ParkinKind selected observations"
        info.outputType = .general
        controller.printInfo = info
        controller.printFormatter = formatter
        let presented = controller.present(animated: true) { _, completed, error in
            DispatchQueue.main.async {
                if error != nil {
                    model.showNotice(
                        "Print or export did not complete. Check the destination; no saved file is confirmed.",
                        tone: .error
                    )
                } else if completed {
                    model.showNotice(
                        "Print or export finished. Check the destination you chose for the report.",
                        tone: .success
                    )
                } else {
                    model.showNotice(
                        "Print or export closed before completion. The report may not have been saved.",
                        tone: .info
                    )
                }
            }
        }
        if presented {
            model.showNotice("Report options opened. Choose a destination; nothing is saved yet.")
        } else {
            model.showNotice(
                "The report print/export options could not be opened. Nothing was exported.",
                tone: .error
            )
        }
    }
}

private struct AppointmentCategoryCount: Identifiable {
    let category: Observation.Category
    let count: Int
    var id: String { category.rawValue }
}

private extension ObservationHistoryQuery.Status {
    func title(languageCode: String) -> String {
        switch self {
        case .all: return NativeStrings.text("All", languageCode: languageCode)
        case .needsReview: return NativeStrings.text("Needs review", languageCode: languageCode)
        case .confirmed: return NativeStrings.text("Confirmed", languageCode: languageCode)
        }
    }
}

private struct EncryptedBackupDocument: FileDocument {
    static var readableContentTypes: [UTType] { [.data] }
    var data: Data

    init(data: Data) { self.data = data }

    init(configuration: ReadConfiguration) throws {
        guard let data = configuration.file.regularFileContents else {
            throw CocoaError(.fileReadCorruptFile)
        }
        self.data = data
    }

    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: data)
    }
}

private struct SettingsView: View {
    let onPreviewWelcome: () -> Void
    @EnvironmentObject private var model: DiaryModel
    @Environment(\.dismiss) private var dismiss
    @AppStorage("pdbridge.comfortMode") private var comfortMode = false
    @AppStorage("pdbridge.language") private var languageCode = NativeLanguage.english.rawValue
    @State private var exportPassphrase = ""
    @State private var exportConfirmation = ""
    @State private var importPassphrase = ""
    @State private var showExporter = false
    @State private var showImporter = false
    @State private var showExportConfirmation = false
    @State private var showImportConfirmation = false
    @State private var showDeleteConfirmation = false
    @State private var backupDocument = EncryptedBackupDocument(data: Data())
    @State private var importedBackup: Data?
    @StateObject private var medicationReminder = LocalMedicationReminderController()

    private var publishedPrivacyPolicyURL: URL? {
        guard let value = Bundle.main.object(forInfoDictionaryKey: "PDBridgePrivacyPolicyURL") as? String,
              let url = URL(string: value), url.scheme == "https", url.host != nil else { return nil }
        return url
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                DemoBanner()
                if let notice = model.notice { NoticeBanner(message: notice, tone: model.noticeTone) }
                Picker("Interface language", selection: $languageCode) {
                    ForEach(NativeLanguage.allCases) { language in
                        Text(language.pickerTitle).tag(language.rawValue)
                    }
                }
                .pickerStyle(.menu)
                .accessibilityLabel("Interface language. Gujarati, Hindi and Urdu are unreviewed drafts.")
                Text("Gujarati, Hindi and Urdu interface text is draft content and has not received fluent-speaker review. This changes interface labels only; it does not translate notes or change their wording.")
                    .font(.footnote)
                Toggle("Comfort Mode", isOn: $comfortMode)
                    .font(.body.weight(.semibold))
                    .frame(minHeight: 56)
                    .tint(Palette.teal)
                    .accessibilityValue(comfortMode ? "On" : "Off")
                    .accessibilityHint("Uses larger action labels and a single-column layout for grouped controls.")
                Text("Comfort Mode uses larger action labels and taller buttons. Text also follows the iPhone’s Dynamic Type setting. Motion follows the iPhone’s Reduce Motion setting.")
                    .font(.callout)
                Button("Preview welcome experience", action: onPreviewWelcome)
                    .buttonStyle(ActionStyle(prominent: false))
                    .accessibilityHint("Shows the welcome screen without changing saved observations or onboarding status.")
                    .accessibilityIdentifier("settings.previewWelcome")
                Text("Local daily journal reminder")
                    .font(.title2.bold())
                DatePicker("Reminder time", selection: Binding(
                    get: { medicationReminder.selectedTime },
                    set: { medicationReminder.setTime($0) }
                ), displayedComponents: .hourAndMinute)
                    .frame(minHeight: 56)
                Toggle("Daily journal reminder", isOn: Binding(
                    get: { medicationReminder.isEnabled },
                    set: { enabled in enabled ? medicationReminder.enable() : medicationReminder.disable() }
                ))
                    .font(.body.weight(.semibold))
                    .frame(minHeight: 56)
                    .tint(Palette.teal)
                    .accessibilityValue(medicationReminder.isEnabled ? "On" : "Off")
                    .accessibilityHint("Turning this on asks iOS for permission. This generic journal prompt does not record medication or confirm that anything was taken.")
                Text(medicationReminder.status)
                    .font(.callout)
                    .accessibilityElement(children: .combine)
                    .accessibilityAddTraits(.updatesFrequently)
                Text("The reminder contains no medication name or dose. It does not give dosing advice or confirm a dose. iOS notification settings, Focus, device state, or system delivery can delay or prevent a notification.")
                    .font(.footnote)
                Text("Privacy notice")
                    .font(.title2.bold())
                if let url = publishedPrivacyPolicyURL {
                    Link("Privacy Policy", destination: url)
                        .font(.body.weight(.semibold))
                        .frame(minHeight: 56)
                        .accessibilityHint("Opens the published ParkinKind privacy policy")
                        .accessibilityIdentifier("settings.privacyPolicyLink")
                }
                Text(NativeBuildCopy.privacyNotice)
                    .font(.body)
                    .padding(16)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Palette.surface)
                    .clipShape(RoundedRectangle(cornerRadius: 14))
                    .accessibilityIdentifier("settings.privacyNotice")

                Text("Encrypted backup")
                    .font(.title2.bold())
                Text("A backup is encrypted with a passphrase that ParkinKind does not keep. Saved voice recordings, medication schedules, and dose records are included. Interface preferences and notification permission are not. If you forget the passphrase, the file cannot be recovered. You choose where the encrypted file is saved; a cloud location is outside this app’s device-only storage.")
                    .font(.callout)
                SecureField(
                    "Backup passphrase (12+ characters)",
                    text: $exportPassphrase,
                    prompt: Text("Backup passphrase (12+ characters)").foregroundColor(Palette.ink)
                )
                    .textContentType(.newPassword)
                    .textFieldStyle(.roundedBorder)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                SecureField(
                    "Confirm backup passphrase",
                    text: $exportConfirmation,
                    prompt: Text("Confirm backup passphrase").foregroundColor(Palette.ink)
                )
                    .textContentType(.newPassword)
                    .textFieldStyle(.roundedBorder)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                Button(NativeStrings.text("Create encrypted backup", languageCode: languageCode)) {
                    guard exportPassphrase == exportConfirmation else {
                        model.showNotice("The passphrases do not match. No backup was created.", tone: .error)
                        return
                    }
                    showExportConfirmation = true
                }
                .buttonStyle(ActionStyle(prominent: true))
                .disabled(!model.canWrite)

                Text("Import and merge backup")
                    .font(.title2.bold())
                Text("Import merges observations and user-entered medication schedules. Duplicate source events are skipped and conflicting record identifiers are rejected without changing the vault.")
                    .font(.callout)
                Button(NativeStrings.text("Choose encrypted backup file", languageCode: languageCode)) { showImporter = true }
                    .buttonStyle(ActionStyle())
                    .disabled(!model.canWrite)
                if importedBackup != nil {
                    SecureField(
                        "Backup passphrase",
                        text: $importPassphrase,
                        prompt: Text("Backup passphrase").foregroundColor(Palette.ink)
                    )
                        .textContentType(.password)
                        .textFieldStyle(.roundedBorder)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                    Button(NativeStrings.text("Import and merge", languageCode: languageCode)) {
                        showImportConfirmation = true
                    }
                    .buttonStyle(ActionStyle(prominent: true))
                    .disabled(!model.canWrite || importPassphrase.isEmpty)
                }

                Button(model.isDeletionPending ? "Retry deletion" : NativeStrings.text("Delete all observations", languageCode: languageCode), role: .destructive) {
                    if model.isDeletionPending { beginDelete() }
                    else { showDeleteConfirmation = true }
                }
                .buttonStyle(ActionStyle(destructive: true))
                .disabled(!model.canRetryDeletion)
                Text("Deleting removes the local encryption key and observation file. A device-only deletion timestamp remains to reject older queued Watch events. This does not securely overwrite flash storage or delete encrypted backup files saved elsewhere.")
                    .font(.footnote)
            }
            .foregroundColor(Palette.ink)
            .padding(20)
            .frame(maxWidth: 680)
            .frame(maxWidth: .infinity)
            .padding(.bottom, 40)
        }
        .accessibilityIdentifier("settings.scrollView")
        .scrollDismissesKeyboard(.interactively)
        .background(Palette.page)
        .navigationTitle(NativeStrings.text("Settings", languageCode: languageCode))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { ToolbarItem(placement: .cancellationAction) { Button(NativeStrings.text("Done", languageCode: languageCode)) { dismiss() } } }
        .fileExporter(isPresented: $showExporter, document: backupDocument,
                      contentType: .data, defaultFilename: "PD-Bridge-Encrypted-Backup.pdbridgebackup") { result in
            exportPassphrase = ""
            exportConfirmation = ""
            switch result {
            case .success: model.showNotice("Encrypted backup saved to the selected location.", tone: .success)
            case .failure: model.showNotice("Backup export did not complete. The local vault was unchanged.", tone: .error)
            }
        }
        .fileImporter(isPresented: $showImporter, allowedContentTypes: [.data], allowsMultipleSelection: false) { result in
            switch result {
            case .success(let urls):
                guard let url = urls.first else { return }
                let hasScope = url.startAccessingSecurityScopedResource()
                defer { if hasScope { url.stopAccessingSecurityScopedResource() } }
                do {
                    let values = try url.resourceValues(forKeys: [.fileSizeKey])
                    guard (values.fileSize ?? Int.max) <= 32 * 1024 * 1024 else {
                        model.showNotice("Backup file is too large to import. No entries were changed.", tone: .error)
                        return
                    }
                    importedBackup = try Data(contentsOf: url)
                    model.showNotice("Backup file selected. Enter its passphrase to validate and merge it.")
                } catch {
                    model.showNotice("Backup file could not be read. No entries were changed.", tone: .error)
                }
            case .failure:
                model.showNotice("Backup file selection was closed or failed. No entries were changed.")
            }
        }
        .confirmationDialog("Create encrypted backup?", isPresented: $showExportConfirmation) {
            Button("Create encrypted backup") { prepareExport() }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("ParkinKind will create an encrypted copy using your passphrase. You choose its destination; a saved copy is outside this iPhone's local deletion controls.")
        }
        .confirmationDialog("Import and merge this backup?", isPresented: $showImportConfirmation) {
            Button("Import and merge") { performImport() }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Existing entries are preserved. Identical source events are skipped, and conflicting record IDs are rejected without overwriting current entries. Importing an older backup may restore entries deleted on this iPhone after that backup was created.")
        }
        .confirmationDialog("Delete all observations from this iPhone?", isPresented: $showDeleteConfirmation) {
            Button(NativeStrings.text("Delete all observations", languageCode: languageCode), role: .destructive) { beginDelete() }
            Button(NativeStrings.text("Cancel", languageCode: languageCode), role: .cancel) {}
        } message: {
            Text("ParkinKind will remove saved observations, medication schedules, dose records, voice notes, and the local encryption key. It will ask iOS to cancel ParkinKind reminders. If interrupted, deletion stays pending and resumes when the app opens. A small device-only deletion timestamp remains to reject older queued Watch events. Encrypted backup files saved elsewhere are unaffected, and flash storage is not physically overwritten.")
        }
        .onChange(of: model.sensitiveStateGeneration) { _, _ in
            exportPassphrase = ""
            exportConfirmation = ""
            importPassphrase = ""
            importedBackup = nil
            backupDocument = EncryptedBackupDocument(data: Data())
            showExporter = false
            showImporter = false
        }
        .onDisappear {
            exportPassphrase = ""
            exportConfirmation = ""
            importPassphrase = ""
            importedBackup = nil
        }
    }

    private func beginDelete() {
        exportPassphrase = ""
        exportConfirmation = ""
        importPassphrase = ""
        importedBackup = nil
        backupDocument = EncryptedBackupDocument(data: Data())
        showExporter = false
        showImporter = false
        _ = model.deleteAll()
    }

    private func prepareExport() {
        guard let data = model.createEncryptedBackup(passphrase: exportPassphrase) else { return }
        backupDocument = EncryptedBackupDocument(data: data)
        showExporter = true
    }

    private func performImport() {
        guard let data = importedBackup else { return }
        if model.importEncryptedBackup(data, passphrase: importPassphrase) {
            importedBackup = nil
            importPassphrase = ""
        }
    }
}

private struct MedicationDoseCorrectionView: View {
    @EnvironmentObject private var model: DiaryModel
    @Environment(\.dismiss) private var dismiss
    let item: Observation
    @State private var status: MedicationDoseStatus
    @State private var intakeAt: Date

    init(item: Observation) {
        self.item = item
        let dose = item.details.medicationDose
        _status = State(initialValue: dose?.status ?? .skipped)
        _intakeAt = State(initialValue: dose?.intakeAt ?? Date())
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Medication record") {
                    Text(item.details.medicationDose?.medicationName ?? "Medication")
                    Text(item.details.medicationDose?.prescribedDose ?? "")
                    Picker("Recorded status", selection: $status) {
                        Text("Taken").tag(MedicationDoseStatus.taken)
                        Text("Skipped").tag(MedicationDoseStatus.skipped)
                    }
                    if status == .taken {
                        DatePicker("Time recorded as taken", selection: $intakeAt,
                                   in: Date.distantPast...Date(), displayedComponents: [.date, .hourAndMinute])
                    }
                }
                Section {
                    Text("This correction records what you report. It does not verify that a dose was taken.")
                        .font(.footnote)
                }
            }
            .navigationTitle("Correct medication record")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save correction") {
                        guard model.correctMedicationDose(item.id, status: status,
                                                          intakeAt: status == .taken ? intakeAt : nil) else { return }
                        dismiss()
                    }
                    .disabled(!model.canWrite)
                }
            }
        }
        .tint(Palette.teal)
    }
}

private struct NoteEditor: View {
    @EnvironmentObject private var model: DiaryModel
    @Environment(\.dismiss) private var dismiss
    @AppStorage("pdbridge.language") private var languageCode = NativeLanguage.english.rawValue
    @FocusState private var editorFocused: Bool
    let item: Observation?
    @State private var text: String = ""
    @State private var author = Observation.Author.patient

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                HStack(spacing: 12) {
                    Button(NativeStrings.text("Cancel", languageCode: languageCode)) { dismiss() }
                        .font(.body.weight(.semibold))
                        .frame(minWidth: 56, minHeight: 56)
                        .padding(.horizontal, 8)
                        .background(Palette.surface)
                        .clipShape(Capsule())
                    Spacer(minLength: 8)
                    Text(NativeStrings.text(item == nil ? "Write a note" : "Edit entry", languageCode: languageCode))
                        .font(.title2.bold())
                        .multilineTextAlignment(.trailing)
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityAddTraits(.isHeader)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(Palette.page)

                ScrollView {
                    VStack(alignment: .leading, spacing: 14) {
                        DemoBanner()
                        Text(NativeStrings.text(item == nil ? NativeBuildCopy.noteTitle : "Correct wording", languageCode: languageCode))
                            .font(.headline)
                        TextEditor(text: $text)
                            .font(.body)
                            .frame(minHeight: 180)
                            .focused($editorFocused)
                            .padding(8)
                            .background(Palette.surface)
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                            .accessibilityLabel(NativeBuildCopy.noteAccessibilityLabel)
                            .accessibilityHint("Original wording is preserved exactly as entered.")
                        if item == nil {
                            Picker("Recorded by", selection: $author) {
                                Text("Patient").tag(Observation.Author.patient)
                                Text("Caregiver-assisted").tag(Observation.Author.caregiverAssisted)
                            }
                            .pickerStyle(.menu)
                            .frame(minHeight: 52)
                            .accessibilityHint("Choose caregiver-assisted only with the person's permission.")
                        } else {
                            Text(item?.details.author.label ?? "")
                                .font(.footnote)
                        }
                        Button(NativeStrings.text("Save", languageCode: languageCode)) {
                            saveNote()
                        }
                        .buttonStyle(ActionStyle(prominent: true))
                        .disabled(!canSave)
                    }
                    .padding(20)
                    .frame(maxWidth: 680)
                    .frame(maxWidth: .infinity)
                    .padding(.bottom, 40)
                }
                .scrollDismissesKeyboard(.interactively)
                .background(Palette.page)
            }
            .background(Palette.page)
            .toolbar(.hidden, for: .navigationBar)
            .foregroundColor(Palette.ink)
            .tint(Palette.teal)
            .toolbar {
                ToolbarItemGroup(placement: .keyboard) {
                    Button("Hide keyboard") { editorFocused = false }
                    Spacer()
                    Button(NativeStrings.text("Save", languageCode: languageCode)) { saveNote() }
                        .disabled(!canSave)
                }
            }
            .onAppear {
                text = item?.savedText ?? ""
                author = item?.details.author == .caregiverAssisted ? .caregiverAssisted : .patient
            }
            .onChange(of: model.sensitiveStateGeneration) { _, _ in text = "" }
        }
    }

    private var canSave: Bool {
        model.canWrite && !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    private func saveNote() {
        guard canSave else { return }
        let saved = item.map { model.edit($0.id, text: text) } ?? model.addNote(text, author: author)
        if saved { dismiss() }
    }
}

/// Fixed-choice, local-only conversation sample. It never requests audio or accepts free text.
#if PD_BRIDGE_SYNTHETIC_BUILD
private struct ScriptedTalkDemoView: View {
    @EnvironmentObject private var model: DiaryModel
    let onClose: () -> Void
    @State private var draft = NativeScriptedTalkDraft()
    @State private var step = 0
    @State private var reviewing = false

    private var choices: [String] { draft.options(for: step) }
    private var selectedIndex: Int? { draft.selection(for: step) }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                HStack(spacing: 12) {
                    Button("Stop without saving", action: onClose)
                        .font(.body.weight(.semibold))
                        .frame(minWidth: 56, minHeight: 56)
                        .padding(.horizontal, 8)
                        .background(Palette.surface)
                        .clipShape(Capsule())
                    Spacer(minLength: 8)
                    Text("Talk demo")
                        .font(.headline)
                        .accessibilityAddTraits(.isHeader)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(Palette.page)
                DemoBanner()
                    .padding(.horizontal, 16)
                    .padding(.bottom, 8)

                ScrollViewReader { scrollProxy in
                    ScrollView {
                        VStack(alignment: .leading, spacing: 16) {
                            if reviewing {
                                reviewContent
                            } else {
                                Text("Scripted Talk demonstration")
                                    .font(.largeTitle.bold())
                                    .accessibilityAddTraits(.isHeader)
                                Text("English text and fixed fictional choices only. This is not speech recognition or AI. No microphone, audio, network request, or free-text response is used.")
                                    .font(.body)
                                    .padding(14)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .background(Palette.surface)
                                    .clipShape(RoundedRectangle(cornerRadius: 14))
                                ProgressView(value: Double(step + 1), total: 3)
                                    .accessibilityLabel("Scripted demo progress")
                                    .accessibilityValue("Question \(step + 1) of 3")
                                Text("Question \(step + 1) of 3")
                                    .font(.headline)
                                Text(draft.question(for: step))
                                    .font(.title3.weight(.semibold))
                                    .accessibilityAddTraits(.isHeader)
                                ForEach(choices.indices, id: \.self) { index in
                                    let isSelected = selectedIndex == index
                                    Button {
                                        draft.select(index, for: step)
                                    } label: {
                                        HStack(alignment: .center, spacing: 10) {
                                            Text(choices[index])
                                            Spacer(minLength: 4)
                                            if isSelected { Image(systemName: "checkmark.circle.fill") }
                                        }
                                    }
                                    .buttonStyle(ActionStyle(prominent: isSelected))
                                    .accessibilityValue(isSelected ? "Selected" : "Not selected")
                                }
                                if step > 0 {
                                    Button("Skip this question") { advance(skipping: true) }
                                        .buttonStyle(ActionStyle())
                                }
                                HStack(spacing: 10) {
                                    if step > 0 {
                                        Button("Back") { step -= 1 }
                                            .buttonStyle(ActionStyle())
                                    }
                                    Button(step == 2 ? "Review fictional note" : "Continue") { advance(skipping: false) }
                                        .buttonStyle(ActionStyle(prominent: true))
                                        .disabled(step == 0 && selectedIndex == nil)
                                }
                                .fixedSize(horizontal: false, vertical: true)
                            }
                        }
                        .padding(20)
                        .frame(maxWidth: 680)
                        .frame(maxWidth: .infinity)
                        .padding(.bottom, 40)
                    }
                    .background(Palette.page)
                    .onChange(of: reviewing) { _, isReviewing in
                        if isReviewing { scrollProxy.scrollTo("talk-review-top", anchor: .top) }
                    }
                }
            }
            .background(Palette.page)
            .toolbar(.hidden, for: .navigationBar)
            .foregroundColor(Palette.ink)
            .tint(Palette.teal)
        }
    }

    @ViewBuilder private var reviewContent: some View {
        Text("Review the sample before saving")
            .font(.title2.bold())
            .accessibilityAddTraits(.isHeader)
            .id("talk-review-top")
        Text("Fixed fictional choices only. No speech was captured or AI used.")
            .font(.callout)
        Text(verbatim: draft.noteText ?? "Choose a fictional event to create a sample.")
            .font(.body)
            .textSelection(.enabled)
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Palette.surface)
            .clipShape(RoundedRectangle(cornerRadius: 14))
        Button("Save fictional note to History") {
            guard let note = draft.noteText, model.addNote(note) else { return }
            onClose()
        }
        .buttonStyle(ActionStyle(prominent: true))
        .disabled(!model.canWrite || draft.noteText == nil)
        Button("Back to questions") { reviewing = false; step = 2 }
            .buttonStyle(ActionStyle())
        Button("Start over") { draft = NativeScriptedTalkDraft(); step = 0; reviewing = false }
            .buttonStyle(ActionStyle())
    }

    private func advance(skipping: Bool) {
        if skipping { draft.select(nil, for: step) }
        if step < 2 { step += 1 }
        else { reviewing = true }
    }
}
#endif

private extension Observation.Category {
    var kinds: [Observation.Kind] {
        Observation.Kind.allCases.filter { $0.category == self }
    }
}

private extension Observation.Kind {
    func title(languageCode: String = NativeLanguage.english.rawValue) -> String {
        NativeStrings.observationKindTitle(self, languageCode: languageCode)
    }

    var symbolName: String {
        switch self {
        case .note: return "text.alignleft"
        case .fall: return "figure.fall"
        case .nearFall: return "figure.run"
        case .freezing: return "snowflake"
        case .tremor: return "waveform.path"
        case .movement: return "figure.walk"
        case .otherSymptom: return "ellipsis"
        case .stiffness: return "figure.cooldown"
        case .slowness: return "figure.walk.motion"
        case .dyskinesia, .dystonia: return "figure.dance"
        case .balanceDifficulty: return "figure.stand"
        case .onState, .offState, .wearingOff, .medicationNotSure, .medication: return "pills"
        case .sleep: return "bed.double"
        case .fatigue: return "battery.25"
        case .energy: return "bolt"
        case .mood: return "heart"
        case .pain: return "cross.case"
        case .dizziness: return "circle.dashed"
        case .digestion: return "leaf"
        case .bladder: return "drop"
        case .speech: return "waveform"
        case .drooling: return "drop.circle"
        case .swallowing: return "mouth"
        case .memory: return "brain.head.profile"
        case .concentration: return "scope"
        case .exercise: return "figure.run"
        case .rehabilitation: return "figure.cooldown"
        case .custom: return "plus.circle"
        }
    }
}

private extension Observation.Origin {
    var sourceLabel: String {
        switch self {
        case .manual: return "Entered on this iPhone"
        case .appleHealth: return "Historical imported record"
        case .fictionalWatch: return "Fictional Apple Watch test"
        }
    }

    var analyticsLabel: String {
        switch self {
        case .manual: return "Entered on this iPhone"
        case .appleHealth: return "Historical imported record"
        case .fictionalWatch: return "Fictional Apple Watch test"
        }
    }
}
