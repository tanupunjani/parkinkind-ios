import SwiftUI
import UIKit

final class PDBridgeAppDelegate: NSObject, UIApplicationDelegate {
    // Evaluate before DiaryModel opens the vault. Existing diaries and saved
    // preferences predate the welcome marker and must open directly to Home.
    let showWelcomeAtLaunch = WelcomeGate.shouldShowAtLaunch()
    private(set) var openedFromNotification = false
    let diary: DiaryModel
    private let medicationActionHandler: MedicationNotificationActionHandler

    override init() {
        let model = DiaryModel()
        diary = model
        medicationActionHandler = MedicationNotificationActionHandler(model: model)
        super.init()
    }

    func application(_ application: UIApplication,
                     didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil) -> Bool {
        openedFromNotification = launchOptions?[.remoteNotification] != nil
            || launchOptions?[.localNotification] != nil
        medicationActionHandler.install()
#if PD_BRIDGE_SYNTHETIC_BUILD
        diary.startWatch()
#endif
        return true
    }
}

@main
struct PDBridgeApp: App {
    @UIApplicationDelegateAdaptor(PDBridgeAppDelegate.self) private var delegate

    var body: some Scene {
        WindowGroup {
            RootExperience(showWelcome: delegate.showWelcomeAtLaunch,
                           showBrandIntro: !delegate.openedFromNotification
                            && !ProcessInfo.processInfo.arguments.contains("-parkinkind.skipBrandIntro"))
                .environmentObject(delegate.diary)
        }
    }
}

private enum WelcomeGate {
    static let key = "pdbridge.welcomeCompleted.v1"

    static func shouldShowAtLaunch(defaults: UserDefaults = .standard,
                                   applicationSupport: URL? = FileManager.default.urls(
                                    for: .applicationSupportDirectory, in: .userDomainMask).first) -> Bool {
        if defaults.object(forKey: key) != nil { return !defaults.bool(forKey: key) }
        let hasEarlierPreference = ["pdbridge.language", "pdbridge.comfortMode",
            "pdbridge.medicationReminder.enabled", "pdbridge.medicationReminder.hour"].contains {
                defaults.object(forKey: $0) != nil
            }
        let hasEarlierDiary = applicationSupport.map {
            FileManager.default.fileExists(atPath: $0
                .appendingPathComponent("PD Bridge Observations", isDirectory: true)
                .appendingPathComponent("observations-v1.bin").path)
        } ?? false
        if hasEarlierPreference || hasEarlierDiary {
            defaults.set(true, forKey: key)
            return false
        }
        return true
    }
}

private struct RootExperience: View {
    @State private var showWelcome: Bool
    @State private var previewWelcome = false
    @State private var showBrandIntro: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    init(showWelcome: Bool, showBrandIntro: Bool) {
        _showWelcome = State(initialValue: showWelcome)
        _showBrandIntro = State(initialValue: showBrandIntro)
    }

    var body: some View {
        ZStack {
            if showWelcome || previewWelcome {
                WelcomeView {
                    if showWelcome { UserDefaults.standard.set(true, forKey: WelcomeGate.key) }
                    withAnimation(ParkinKindMotion.animation(.screenTransition, reduceMotion: reduceMotion)) {
                        showWelcome = false
                        previewWelcome = false
                    }
                }
            } else {
                MainTabs(onPreviewWelcome: { previewWelcome = true })
            }
            if showBrandIntro && !reduceMotion && !UIAccessibility.isReduceMotionEnabled {
                BrandIntroductionView(onComplete: { showBrandIntro = false })
                    .zIndex(1)
            }
        }
        .onAppear {
            if reduceMotion || UIAccessibility.isReduceMotionEnabled { showBrandIntro = false }
        }
    }
}

private struct BrandIntroductionView: View {
    let onComplete: () -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var reveal: CGFloat = 0
    @State private var wordmarkVisible = false
    @State private var taglineVisible = false
    @State private var finishing = false

    var body: some View {
        GeometryReader { geometry in
            ZStack {
                Color.white.ignoresSafeArea()
                VStack(spacing: 18) {
                    PDBridgeMark()
                        .frame(width: 164, height: 136)
                        .mask(alignment: .leading) {
                            Rectangle().frame(width: 164 * reveal)
                        }
                    Text("ParkinKind")
                        .font(.system(size: 37, weight: .bold, design: .rounded))
                        .foregroundStyle(PDColors.teal)
                        .opacity(wordmarkVisible ? 1 : 0)
                        .offset(y: wordmarkVisible ? 0 : 8)
                    Text("Your journey. Your pace.")
                        .font(.title3)
                        .foregroundStyle(PDColors.teal)
                        .opacity(taglineVisible ? 1 : 0)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                Button("Skip introduction") { onComplete() }
                    .buttonStyle(.plain)
                    .font(.body.weight(.semibold))
                    .foregroundStyle(PDColors.teal)
                    .frame(minWidth: 56, minHeight: 56)
                    .padding(.horizontal, 20)
                    .padding(.top, 12)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
                    .accessibilityIdentifier("brand.skipIntroduction")
            }
            .frame(width: geometry.size.width, height: geometry.size.height)
            .opacity(finishing ? 0 : 1)
            .task {
                guard !reduceMotion && !UIAccessibility.isReduceMotionEnabled else {
                    onComplete()
                    return
                }
                withAnimation(.easeInOut(duration: 0.80)) { reveal = 1 }
                try? await Task.sleep(for: .milliseconds(650))
                guard !Task.isCancelled else { return }
                withAnimation(.easeOut(duration: 0.45)) { wordmarkVisible = true }
                try? await Task.sleep(for: .milliseconds(420))
                guard !Task.isCancelled else { return }
                withAnimation(.easeOut(duration: 0.40)) { taglineVisible = true }
                if ProcessInfo.processInfo.arguments.contains("-parkinkind.holdBrandIntroForUITest") { return }
                try? await Task.sleep(for: .milliseconds(2_000))
                guard !Task.isCancelled else { return }
                withAnimation(.easeOut(duration: 0.30)) { finishing = true }
                try? await Task.sleep(for: .milliseconds(300))
                guard !Task.isCancelled else { return }
                onComplete()
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel("ParkinKind. Your journey. Your pace.")
    }
}
