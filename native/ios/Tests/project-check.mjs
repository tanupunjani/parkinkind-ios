import assert from "node:assert/strict";
import { readFileSync } from "node:fs";

const file = (path) => readFileSync(new URL(path, import.meta.url), "utf8");
const project = file("../../PDBridgeNative.xcodeproj/project.pbxproj");
const phone = file("../App/NativeViews.swift");
const design = file("../App/PDDesignSystem.swift");
const uiTests = file("../UITests/PDBridgeUITests.swift");
const designDocs = file("../../design/README.md");
const motionDocs = file("../../../docs/design/PARKINKIND_MOTION.md");
const publicPrivacy = file("../../../docs/ARCHITECTURE_AND_PRIVACY.md");
const talk = phone.slice(phone.indexOf("private struct ScriptedTalkDemoView"), phone.indexOf("private extension Observation.Kind"));
const watch = file("../../watch/PDBridgeWatchApp.swift");
const sender = file("../../watch/WatchTransfer.swift");
const receiver = file("../App/WatchInbox.swift");
const model = file("../App/DiaryModel.swift");
const appDelegate = file("../App/PDBridgeApp.swift");
const voiceCapture = model.slice(model.indexOf("final class LocalVoiceCapture"), model.indexOf("final class VoiceNotePlaybackController"));
const service = file("../ObservationService.swift");
const observation = file("../Observation.swift");
const analytics = file("../ObservationAnalytics.swift");
const backup = file("../ObservationBackup.swift");
const strings = file("../NativeStrings.swift");
const fallAdapter = file("../../watch/EntitlementGatedFallAdapter.swift");
const outbox = file("../../watch/FictionalWatchOutbox.swift");
const info = file("../../watch/Info.plist");
const buildCopy = file("../NativeStrings.swift");
const privacyManifest = file("../App/PrivacyInfo.xcprivacy");
const phoneInfo = file("../App/Info.plist");
const projectYAML = file("../../project.yml");

assert.match(project, /name = PDBridgeWatch;/, "The Watch target remains available for future validation");
assert.doesNotMatch(project, /PDBridgeWatch\.app in Embed Watch Content|Embed Watch Content/,
  "The V1 iPhone target does not package the unverified Watch companion");
assert.match(project, /PrivacyInfo\.xcprivacy in Resources/);
assert.match(project, /APP_DISPLAY_NAME = ParkinKind/);
assert.match(project, /MARKETING_VERSION = 1\.0\.0/);
assert.match(project, /DEVELOPMENT_TEAM = ""/,
  "Public source keeps signing-team selection local to each developer");
assert.match(projectYAML, /resources:[\s\S]*ios\/App\/Assets\.xcassets[\s\S]*ios\/App\/PrivacyInfo\.xcprivacy/);
assert.doesNotMatch(projectYAML, /target: PDBridgeWatch[\s\S]*embed: true/);
assert.match(project, /ObservationBackup\.swift in Sources/);
assert.match(project, /NativeStrings\.swift in Sources/);
assert.match(project, /ObservationAnalytics\.swift in Sources/);
assert.match(project, /FictionalWatchOutbox\.swift in Sources/);
assert.match(project, /EntitlementGatedFallAdapter\.swift in Sources/);
assert.doesNotMatch(project, /HealthKitFallSource\.swift in Sources/);
assert.doesNotMatch(project, /com\.apple\.developer\.health\.fall-detection/);
assert.match(info, /WKCompanionAppBundleIdentifier/);
assert.match(watch, /Send Fictional Test Event/);
assert.match(sender, /transferUserInfo\(event\.message\)/);
assert.match(sender, /sessionReachabilityDidChange[\s\S]*session\.isReachable[\s\S]*self\.flush\(\)/);
assert.match(sender, /case \.received:[\s\S]*has not been saved yet/);
assert.match(sender, /case \.stored, \.rejectedStale:[\s\S]*self\.finish\(receipt\)/);
assert.match(sender, /case \.rejectedStale: return "Rejected: this event predates diary deletion/);
assert.match(sender, /outbox\.complete\(receipt\.eventID, with: receipt\.state\)/);
assert.match(receiver, /service\.receiveWatch\(userInfo\)/);
assert.match(receiver, /send\(\.received, for: event\.id, through: session\)/);
assert.match(receiver, /send\(\.stored, for: event\.id, through: session\)/);
assert.ok(receiver.indexOf("let receipt = try service.receiveWatch(userInfo)") < receiver.indexOf("send(.stored"),
  "Storage receipt must follow successful service persistence");
assert.match(receiver, /catch \{[\s\S]*send\(\.retry, for: event\.id, through: session\)/);
assert.match(model, /UIAccessibility\.post\(notification: \.announcement/);
assert.match(model, /observations = \[\][\s\S]*lastRemoved = nil[\s\S]*sensitiveStateGeneration/);
assert.match(model, /protectedDataWillBecomeUnavailableNotification/);
assert.match(model, /protectedDataDidBecomeAvailableNotification/);
assert.match(phone, /onChange\(of: model\.sensitiveStateGeneration\)[\s\S]*query = ""[\s\S]*editing = nil/);
assert.match(model, /Deletion is incomplete[\s\S]*No entries are shown/);
assert.match(phone, /Retry deletion/);
assert.match(phone, /backup files saved elsewhere/);
assert.match(phone, /device-only deletion timestamp remains/);
assert.match(phone, /flash storage is not physically overwritten/);
assert.match(service, /archive = ObservationArchive\(observations: \[\], processedSourceKeys: \[\]\)[\s\S]*deletionPending = true[\s\S]*try vault\.deleteAll\(\)/);
assert.match(service, /guard !deletionPending else \{ throw ObservationServiceError\.deletionInProgress \}/);
assert.match(receiver, /was not saved\. It was not acknowledged/);
assert.match(receiver, /predates deletion[\s\S]*sent a rejection response/);
assert.match(buildCopy, /Fictional-data build\. Do not enter real health information\./);
assert.match(buildCopy, /static let demoWarning: String\? = nil/);
assert.match(buildCopy, /static let talkDemoAvailable = false/);
assert.match(buildCopy, /static let watchDemoAvailable = false/);
assert.match(phone, /if NativeBuildCopy\.talkDemoAvailable \{\s*Button\("Try scripted Talk demo \(English\)"\)/,
  "The scripted Talk entry point is hidden when the synthetic demo is disabled");
assert.match(phone, /#if PD_BRIDGE_SYNTHETIC_BUILD\s*private struct ScriptedTalkDemoView[\s\S]*?#endif/,
  "The scripted Talk view is compiled only into the synthetic demo build");
assert.match(appDelegate, /#if PD_BRIDGE_SYNTHETIC_BUILD\s*diary\.startWatch\(\)\s*#endif/,
  "WatchConnectivity is not started by the V1 Release app");
assert.match(buildCopy, /Fall recorded manually\./);
assert.match(privacyManifest, /NSPrivacyAccessedAPICategoryUserDefaults/);
assert.match(privacyManifest, /CA92\.1/);
assert.match(phoneInfo, /PDBridgePrivacyPolicyURL/);
assert.match(projectYAML, /PRIVACY_POLICY_URL: "https:\/\/tanupunjani\.github\.io\/pd-bridge-case-study\/privacy\.html"/);
assert.match(phone, /Link\("Privacy Policy", destination: url\)/);
assert.match(phone, /url\.scheme == "https", url\.host != nil/);
assert.match(privacyManifest, /<key>NSPrivacyTracking<\/key>\s*<false\/>/);
assert.match(phone, /Include in appointment/);
assert.match(phone, /fileExporter\(/);
assert.match(phone, /fileImporter\(/);
assert.match(phone, /\.rightToLeft/);
assert.match(phone, /LazyVGrid\(columns:/);
assert.match(phone, /NoticeBanner\(message: notice, tone: model\.noticeTone\)/);
assert.match(phone, /Edited · original wording preserved/);
assert.match(phone, /onOpenHistory/);
assert.match(phone, /Nothing selected for this appointment yet/);
assert.match(phone, /Saved in History, not in this report/);
assert.match(phone, /Add to this appointment/);
assert.match(phone, /Set aside from this appointment/);
assert.match(phone, /Keeps this entry in History but removes it from this appointment report/);
assert.match(observation, /Recorded in ParkinKind:/);
assert.match(phone, /Importing an older backup may restore entries deleted on this iPhone/);
assert.match(phone, /AppointmentReport\.text\(/);
assert.match(observation, /enum AppointmentReport/);
assert.match(observation, /observations\.filter \{\s*\$0\.confirmation == \.userConfirmed && \$0\.includeInAppointment/);
assert.match(observation, /static func orderedEntries\(from observations: \[Observation\]\)/);
assert.match(phone, /Create encrypted backup\?/);
assert.match(phone, /Import and merge this backup\?/);
assert.match(phone, /accessibilityHint\("Shows the original wording/);
assert.match(phone, /accessibilityHint\(NativeBuildCopy\.quickEventHint\)/);
assert.match(phone, /accessibilityLabel\("Search history entries"\)/);
assert.match(phone, /accessibilityValue\(statusFilter\.title/);
assert.match(phone, /history\.dateWindow/);
assert.match(phone, /history\.kindFilter/);
assert.match(phone, /history\.sourceFilter/);
assert.match(analytics, /enum ObservationHistoryQuery/);
assert.match(analytics, /recordedAt <= now && \(dateStart\.map \{ item\.recordedAt >= \$0 \} \?\? true\)/,
  "History excludes future save timestamps and applies date presets to recorded time");
assert.match(analytics, /sorted \{[\s\S]*recordedAt >/);
assert.match(phone, /Chart\(categoryCounts\)/,
  "Appointment has a visual count breakdown alongside its accessible numeric equivalent");
assert.match(phone, /appointment\.reportPreviewText/);
assert.match(phone, /factualReportText\(entries, languageCode: languageCode\)[\s\S]*printFactualReport\(reportText\)/,
  "Visible report preview and print action use one report string derived from the same selected entries");
assert.match(phone, /HistoryTimelineMarker\(isLast:/,
  "History presents chronological entries with a connected timeline marker");
assert.match(phone, /dynamicTypeSize\.isAccessibilitySize/);
assert.match(phone, /Try scripted Talk demo \(English\)/);
assert.match(phone, /Stop without saving/);
assert.match(phone, /Review fictional note/);
assert.match(phone, /Save fictional note to History/);
assert.match(phone, /Original wording is preserved exactly as entered/);
assert.match(phone, /accessibilityAddTraits\(\.updatesFrequently\)/);
assert.match(phone, /accessibilityElement\(children: \.combine\)/);
assert.match(phone, /accessibilityLabel\(message\)/);
assert.match(phone, /minHeight: comfortMode \? 72 : \(prominent \? 64 : 56\)/);
assert.match(phone, /private struct NativeBottomNavigation: View/);
assert.match(phone, /\("Home", "house"\)[\s\S]*\("Track", "plus\.circle"\)[\s\S]*\("Insights", "chart\.bar\.xaxis"\)[\s\S]*\("Visits", "calendar\.badge\.clock"\)/,
  "Four approved destinations remain visible in the native navigation");
assert.doesNotMatch(phone, /\("History", "calendar"\)/,
  "History is reached from Visits, not a standalone bottom tab");
assert.match(phone, /private struct HomeDashboardView: View[\s\S]*What would you like to do today\?[\s\S]*home\.action\.track[\s\S]*home\.action\.medication[\s\S]*home\.action\.voice[\s\S]*home\.action\.sleepMood[\s\S]*home\.action\.activity[\s\S]*home\.action\.help/,
  "Home presents the approved heading and six existing-workflow shortcuts");
assert.match(phone, /private struct VisitsNavigationRoot: View[\s\S]*AppointmentView\(onOpenHistory:[\s\S]*navigationDestination\(isPresented: \$showHistory\)[\s\S]*HistoryView\(\)/,
  "History remains directly accessible inside Visits");
assert.match(phone, /visits\.openHistory/);
assert.match(design, /struct PDBridgeArch: Shape/);
assert.match(design, /static let page = adaptive\(0xFBF5F4/);
assert.match(design, /static let teal = adaptive\(0x492641/);
assert.match(design, /static let blue = adaptive\(0x78405E/);
assert.match(phone, /\.font\(dynamicTypeSize\.isAccessibilitySize[\s\S]*system\(size: 12, weight: \.semibold, design: \.rounded\)[\s\S]*\.accessibilityLabel\(title\)/,
  "Accessibility-size navigation remains compact and keeps explicit screen-reader names");
assert.match(phone, /private var usesSingleColumn: Bool \{ comfortMode \|\| dynamicTypeSize\.isAccessibilitySize \}/,
  "Track cards reflow to one column in Comfort Mode and accessibility text sizes");
assert.match(phone, /ScrollViewReader \{ scrollProxy in[\s\S]*DemoBanner\(\)\.id\("home-top"\)[\s\S]*\.sheet\(item: \$activeSheet, onDismiss:[\s\S]*scrollProxy\.scrollTo\("home-top", anchor: \.top\)/,
  "Home returns to its start after note or Talk sheets are dismissed");
assert.doesNotMatch(phone, /TabView\(selection:/, "Core navigation must not use the floating translucent system tab bar");
assert.ok(phone.indexOf("NativeBottomNavigation(selectedTab:") > phone.indexOf("ZStack {"),
  "Navigation actions remain after main screen content in accessibility reading order");
assert.match(phone, /\.background\(Palette\.page\.ignoresSafeArea\(edges: \.bottom\)\)[\s\S]*\.overlay\(alignment: \.top\)/,
  "Bottom navigation extends only its page-colored background into the home-indicator area");
assert.match(phone, /\.toolbarBackground\(Palette\.page, for: \.navigationBar\)/);
assert.match(phone, /ToolbarItemGroup\(placement: \.keyboard\)[\s\S]*Hide keyboard[\s\S]*NativeStrings\.text\("Save"/);
assert.match(talk, /VStack\(spacing: 0\) \{[\s\S]*HStack[\s\S]*Button\("Stop without saving", action: onClose\)[\s\S]*ScrollViewReader[\s\S]*ScrollView \{/,
  "Talk controls sit in a fixed header outside the scrolling conversation content");
assert.match(talk, /Button\("Stop without saving", action: onClose\)[\s\S]*DemoBanner\(\)[\s\S]*ScrollView \{[\s\S]*Text\("Scripted Talk demonstration"\)/,
  "Fictional-data warning remains visible above the scrollable Talk content");
assert.match(talk, /onChange\(of: reviewing\)[\s\S]*scrollProxy\.scrollTo\("talk-review-top", anchor: \.top\)[\s\S]*Text\("Review the sample before saving"\)[\s\S]*id\("talk-review-top"\)/,
  "Talk final review opens at its heading rather than leaving it clipped above the viewport");
assert.match(talk, /\.toolbar\(\.hidden, for: \.navigationBar\)/,
  "Talk avoids translucent navigation content overlap");
assert.match(model, /func retryProtectedStorage\(\)/);
assert.match(model, /enum DiaryNoticeTone/);
assert.match(design, /enum ParkinKindMotion[\s\S]*case buttonPress[\s\S]*case selection[\s\S]*case cardExpansion[\s\S]*case screenTransition[\s\S]*case modalPresentation[\s\S]*case bottomSheet[\s\S]*case chartUpdate[\s\S]*case successConfirmation[\s\S]*case loadingTransition[\s\S]*case welcome[\s\S]*case logo/,
  "ParkinKind has the documented reusable motion token set");
assert.match(design, /guard !reduceMotion else \{ return nil \}/,
  "App-authored animation tokens are disabled when Reduce Motion is on");
assert.match(phone, /matchedGeometryEffect\(id: "parkinkind\.selected-tab"/,
  "Bottom-tab selection uses a native shared geometry transition");
assert.match(phone, /#available\(iOS 18\.0, \*\), !reduceMotion, useZoomHistoryTransition[\s\S]*navigationTransition\(\.zoom/,
  "Visits-to-History zoom is iOS 18+ only and disabled for Reduce Motion");
assert.match(phone, /chartAnimation = ParkinKindMotion\.animation\([\s\S]*reduceMotion \|\| snapshot\.uniqueEntryCount == 0/,
  "Empty-diary charts do not animate their zero-point date-window transition");
assert.match(phone, /accessibilityLabel\("Live microphone input level"\)[\s\S]*accessibilityValue\(model\.spokenLevel\)/,
  "The optional recording meter has one accessible label and spoken value");
assert.match(model, /newRecorder\.isMeteringEnabled = true[\s\S]*recorder\.updateMeters\(\)/,
  "The live meter reads recorder level data without adding speech recognition");
assert.match(uiTests, /func testMotionNavigationAndVoiceConsentBoundary\(\)/,
  "Motion regression covers navigation, chart selection, and the no-recording consent boundary");
assert.match(motionDocs, /Performance baseline[\s\S]*2,000 synthetic records/,
  "The motion system documents measured baselines and accessibility behavior");
assert.match(motionDocs, /Reduce Motion is checked/,
  "Motion documentation records the Reduce Motion behavior");
assert.match(model, /class LocalMedicationReminderController/);
assert.match(model, /UNCalendarNotificationTrigger\(dateMatching: schedule\.dateComponents, repeats: true\)/);
assert.match(model, /A reminder you scheduled is ready\./);
assert.match(model, /Delivery depends on iOS notification settings and may be delayed or missed\./);
assert.match(model, /requestAuthorization\(options: \[\.alert, \.sound\]\)/,
  "Notifications are requested only after a user enables the reminder");
assert.match(phone, /Daily journal reminder/);
assert.match(phone, /does not give dosing advice or confirm a dose/);
assert.match(phone, /Button\(NativeStrings\.text\("Caregiver or help", languageCode: languageCode\)\)/);
assert.match(phone, /does not monitor emergencies[\s\S]*local emergency services directly/);
assert.match(phone, /TextField\("Caregiver name", text: \$caregiverName\)/);
assert.match(phone, /TextField\("Phone number", text: \$caregiverPhone\)/);
assert.match(phone, /Button\("Review call details"\)/);
assert.match(phone, /private struct HelpView: View[\s\S]*@Environment\(\\.dismiss\) private var dismiss[\s\S]*Button\("Done"\) \{ dismiss\(\) \}/,
  "The caregiver help sheet has an explicit accessible exit action");
assert.match(phone, /Button\("Open Phone"\)[\s\S]*openCaregiverCall\(\)/,
  "Opening the Phone handoff requires an explicit review-screen action");
assert.match(phone, /Button\("Cancel", role: \.cancel\)[\s\S]*clearCallDetails\(\)/,
  "Cancel leaves the call review without retaining the temporary details");
assert.match(phone, /components\.scheme = "tel"/);
assert.doesNotMatch(phone, /CNContactPickerViewController|CNContactStore/,
  "V1 uses the tested manual Help entry rather than the native contact picker");
assert.match(voiceCapture, /case \.undetermined:[\s\S]*AVAudioApplication\.requestRecordPermission/,
  "Microphone permission is requested only from the explicit Start action");
assert.match(model, /isExcludedFromBackup = true/);
assert.match(model, /FileProtectionType\.complete/);
assert.match(phone, /Save voice note/);
assert.match(phone, /VoiceNotePlayerView/);
assert.match(observation, /struct LocalReminderSchedule/);
assert.match(backup, /CCKeyDerivationPBKDF/);
assert.match(backup, /AES\.GCM\.seal/);
assert.match(backup, /AES\.GCM\.open/);
assert.match(strings, /draft, unreviewed/);
assert.match(strings, /drafts\[language\]\?\[key\] \?\? key/);
assert.match(strings, /struct NativeScriptedTalkDraft/);
assert.match(strings, /private\(set\) var eventIndex: Int\?/);
assert.match(strings, /Selected from fixed sample choices; no speech was captured, transcribed, or interpreted\./);
assert.match(watch, /accessibilityValue\(transfer\.status\)/);
assert.match(watch, /Pending fictional Watch events/);
assert.match(outbox, /Unsupported fictional outbox version/);
assert.match(outbox, /mutating func acknowledge/);
assert.match(outbox, /class FictionalWatchOutboxStore/);
assert.match(outbox, /\.completeFileProtectionUntilFirstUserAuthentication/);
assert.match(sender, /outboxStore\.save\(outbox\)/);
assert.doesNotMatch(sender, /UserDefaults\.standard/);
assert.match(fallAdapter, /PD_BRIDGE_FALL_DETECTION_ENTITLEMENT_GRANTED/);
assert.match(fallAdapter, /isAvailable/);
assert.doesNotMatch(project + fallAdapter.match(/#else[\s\S]*?#endif/)[0], /requestAuthorization/);
assert.doesNotMatch(phone + strings + model, /SFSpeechRecognizer|URLSession|SpeechTranscriber|AVAudioEngine/);
assert.doesNotMatch(sender + receiver, /AVAudioSession|AVAudioRecorder|requestRecordPermission/);
assert.match(observation, /enum Category: String, Codable, CaseIterable, Identifiable[\s\S]*case movement, fallsBalance, medicationExperience, sleepEnergy, moodFeelings/,
  "Observation categories cover expanded Parkinson's-related voluntary tracking");
assert.match(observation, /struct MedicationPlan: Codable, Equatable, Identifiable/);
assert.match(observation, /struct MedicationDoseDetails: Codable, Equatable/);
assert.match(service, /func saveMedicationPlan\([\s\S]*func recordMedicationDose\([\s\S]*func correctMedicationDose\(/,
  "Medication schedule, explicit dose action, and correction are persisted as one local diary flow");
assert.match(model, /class MedicationScheduleNotificationController/);
assert.match(model, /Dismissing the notification or choosing Open never records a dose/);
assert.match(model, /case MedicationNotificationAction\.taken:[\s\S]*status: \.taken[\s\S]*case MedicationNotificationAction\.skipped:[\s\S]*status: \.skipped/);
assert.match(phone, /private struct StructuredObservationCaptureView/);
assert.match(phone, /capture\.keyboardDone/);
assert.match(phone, /private struct MedicationSchedulesView/);
assert.match(phone, /medication\.keyboardDone/);
assert.match(phone, /appointment\.period/);
assert.match(phone, /appointment\.customStart/);
assert.match(phone, /appointment\.customEnd/);
assert.match(phone, /appointment\.categoryFilter/);
assert.match(phone, /Chart\(counts\)/,
  "Insights show expanded observation categories and expose a text equivalent");
assert.match(observation, /Recorded by: \\\(item\.details\.author\.label\)/);
assert.match(backup, /medicationPlans: archive\.medicationPlans/);
assert.match(publicPrivacy, /medication models/i);
assert.match(publicPrivacy, /passphrase-protected archive/i);
assert.match(design, /static let page = adaptive\(0xFBF5F4, dark: 0x211923\)/);
assert.match(design, /static let ink = adaptive\(0x342535, dark: 0xFAF2F5\)/);
assert.match(designDocs, /Velvet Sunrise/);
assert.match(designDocs, /\#FBF5F4[\s\S]*\#211923[\s\S]*\#342535/);
assert.match(uiTests, /func testStructuredSleepCaptureAndAppointmentCategoryFilter/);
assert.match(uiTests, /func testMedicationScheduleDoseLogSurvivesRelaunch/);
console.log("Native project and disabled-permission checks: passed");
