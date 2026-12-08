# ParkinKind

**Your journey. Your pace.**

<img src="screenshots/parkinkind-v1/brand-mark.png" alt="ParkinKind two-arch gradient bridge mark" width="140" /> <img src="screenshots/parkinkind-v1/app-icon.png" alt="ParkinKind iPhone app icon" width="140" />

ParkinKind is a native iPhone journal for recording personal observations in your own words and preparing a factual list for an appointment. It is designed around user choice, clear authorship, and local handling of sensitive entries.

The product addresses a simple problem: details that matter to a person can be difficult to recall at an appointment. ParkinKind’s goal is to make voluntary capture and later review straightforward without turning recorded experiences into a diagnosis or score. It is an independent product by Tanvi Punjani, developed across product design, native SwiftUI engineering, and privacy-conscious health technology.

![ParkinKind Home screen captured in the iOS Simulator. The displayed entries are synthetic examples.](screenshots/parkinkind-v1/store-6.9/02-home.jpg)

**Current status:** ParkinKind 1.0.0 build 1 passed external Beta App Review and is available through a limited TestFlight beta. It has not been released on the App Store. This repository is a sanitized source snapshot corresponding to internal release checkpoint `92f7a11`, with separate public Git history. A separate build 2 candidate remains local and has not been uploaded. [Release provenance](docs/RELEASE.md) explains the relationship. No clinical validation, regulatory clearance, or emergency-monitoring capability is claimed.

## Product

People can record movement, balance, sleep, mood, pain, digestion, speech, medication experiences, and other observations they choose. The app organizes saved entries; it does not interpret symptoms or infer a medical outcome.

The experience has four destinations: **Home**, **Track**, **Insights**, and **Visits**. History is available from Visits and Home. A user reviews each record, keeps or corrects its wording, and chooses which items belong in an appointment report.

## Current iPhone experience

These are direct captures of the current native Release configuration from the iOS Simulator. The example observations shown are synthetic. The nine-image set is portfolio and store-size candidate evidence, not an App Store Connect submission or final signed-build screenshot set.

| Home | Track |
|---|---|
| ![ParkinKind Home with accessible shortcuts](screenshots/parkinkind-v1/store-6.9/02-home.jpg) | ![Track screen with manual event and note actions](screenshots/parkinkind-v1/store-6.9/03-track.jpg) |

| Insights | Visits and report selection |
|---|---|
| ![Descriptive local entry counts in Insights](screenshots/parkinkind-v1/store-6.9/05-insights.jpg) | ![Visits screen with a selected demonstration entry](screenshots/parkinkind-v1/store-6.9/06-visits.jpg) |

The [6.9-inch screenshot candidate set](screenshots/parkinkind-v1/store-6.9/) includes welcome, Home, Track, History, Insights, Visits, report selection, Voice Note, and Help. Each image is a 1320 × 2868 JPEG captured from iPhone 18 Pro Max Simulator on iOS 27.2. These images predate the final motion changes; their four-tab layout and Velvet Sunrise identity are shared. `report-selection.jpg` shows selected entries, not a generated PDF. Older captures remain as [historical evidence](screenshots/parkinkind-v1/).

The [separate dark-appearance capture](screenshots/parkinkind-v1/dark-home-2026-11-30.png) was taken after setting the simulator’s system appearance to Dark and waiting for Home to render. It is 1179 × 2556 from the 6.3-inch simulator profile and is portfolio evidence, not part of the 6.9-inch candidate set.

## V1 capabilities

- **Manual observations:** categorized movement, balance and freezing events; sleep, energy, mood and other user-defined notes.
- **Corrections and history:** search entries, preserve original wording across edits, record authorship, and delete or undo a recent deletion.
- **Medication records:** user-entered medication names, prescribed-dose text, and schedule times; explicit Taken, Skip, and Snooze actions. These actions record a user choice and do not verify ingestion or advise on dosing.
- **Voice notes:** optional local recording and playback, with an accessible input-level indicator. The user reviews before saving; the audio is not transcribed by the app.
- **Reminders:** generic local iOS reminders. Delivery may be delayed or missed; dismissing a notification does not record a dose.
- **Insights:** counts of saved entries by category and period. Missing records are unknown, not evidence of symptom-free time.
- **Appointment preparation:** select or set aside entries, inspect source and time context, preview the factual report, and use the system print/save flow for PDF.
- **Caregiver-assisted entry:** same-device entries can identify patient or caregiver authorship. Help contact details are temporary, reviewed, and open Phone only after an explicit user action.

## Architecture

~~~mermaid
flowchart TD
    V[SwiftUI screens] --> M[DiaryModel]
    M --> S[ObservationService]
    S --> O[Observation and medication records]
    S --> W[ProtectedObservationVault]
    W --> K[Device-only Keychain key]
    W --> F[Protected local encrypted files]
    M --> N[UserNotifications]
    M --> A[AVFoundation local recording and playback]
    M --> P[System print and PDF sheet]
    S --> B[User-directed encrypted export and restore]
    X[Optional Watch source] -. excluded from V1 Release .-> V
~~~

- **UI:** SwiftUI Home, Track, Insights, Visits, History, medication, Settings, and Help views.
- **Domain and storage:** Observation and medication models feed ObservationService; DiaryModel coordinates UI state and protected-storage availability.
- **Encryption:** the local vault uses CryptoKit AES-GCM and a device-only Keychain key, with file protection. The app excludes vault files from device backup. These implementation choices are not a security certification or a guarantee against every device compromise.
- **Export:** the user explicitly creates a passphrase-protected encrypted backup and chooses the Files destination. Copies handled by Files providers are outside the app’s control. A prior export may restore entries deleted from the current diary.
- **Local system features:** generic reminders use UserNotifications; optional audio stays local; reports use the iOS print/save interface. The inspected V1 app has no hosted diary or app account.

## Accessibility and language

The native interface uses SF system typography, Dynamic Type, larger Comfort Mode layouts, accessible labels and values, large primary touch targets, light and dark appearances, and right-to-left layout support. The [motion system](docs/design/PARKINKIND_MOTION.md) uses short, damped transitions and respects Reduce Motion. Fluent translation quality still requires human review.

Written observations accept Unicode text, so a person can enter Gujarati, Hindi, Urdu, or other scripts with the iPhone keyboard they choose. Earlier founder-reported iPhone QA covered entering, saving, reopening, searching, and editing fictional multilingual notes; it was not an independent language-quality review.

The interface-language picker contains English plus draft Gujarati, Hindi, and Urdu strings that have not been reviewed by fluent speakers. Treat this as partial, unfinished localization, not a fully translated interface. Urdu layout direction is supported in the app’s language setting, but this does not establish a fluent or complete Urdu experience.

Optional voice-note language tags are metadata for the original audio only (English, Gujarati, Hindi, Urdu, Kutchi, or unspecified). The current beta does not perform speech recognition, transcription, translation, automatic language conversion, or multilingual on-device AI. Future language technology is research only and is not part of this build.

The website’s language example and browser demo use fixed illustrative text. They do not accept or save visitor journal text, record audio, translate examples, or send content to an AI service.

## Engineering decisions

- **Keep content local:** there is no app login, diary sync service, analytics SDK, advertising SDK, or automatic upload of diary content in the inspected iPhone target.
- **Make time and source explicit:** reports distinguish user-entered recording time, source, and any event occurrence time available in an imported event.
- **Describe, do not infer:** Insights summarize recorded items only; no severity score, diagnosis, causation, progression prediction, or medication-effectiveness claim.
- **Retain Watch code without implying readiness:** Watch sources remain in the repository for future research. The companion is not embedded in the V1 iPhone Release, and Watch-to-iPhone delivery has not passed end-to-end physical testing.

## Build and checks

Requires a compatible Xcode with the iOS SDK. The public source has no developer team, certificate, or provisioning profile configured.

Unsigned iPhone device-SDK build:

~~~sh
cd native
xcodebuild -project PDBridgeNative.xcodeproj \
  -scheme PDBridge -configuration Release \
  -destination 'generic/platform=iOS' \
  CODE_SIGNING_ALLOWED=NO build
~~~

Native contract checks and isolated vault integration:

~~~sh
node native/ios/Tests/project-check.mjs
node native/ios/Tests/scaffold-check.mjs
bash native/ios/Tests/run-vault-integration.sh
python3 native/project/verify_iphone_only_release.py
~~~

The shared GitHub Actions workflow runs source/contract checks and an unsigned iPhone Release build. Simulator and physical-device QA require a compatible Xcode/device environment and are distinct from the unsigned CI build. [Architecture and privacy](docs/ARCHITECTURE_AND_PRIVACY.md), [quality and limitations](docs/QUALITY_AND_LIMITATIONS.md), and [release provenance](docs/RELEASE.md) hold the detailed evidence.

## Verified evidence and limitations

The 30 November Release screenshot UI test passed 1/1 on iPhone 18 Pro Max Simulator running iOS 27.2. A separate Debug UI test passed with isolated encrypted synthetic diaries containing 0, 100, and 2,000 records on iPhone 18 Pro Simulator running iOS 27.2. The test measured UI-automation wall time to visible checkpoints:

| Records | Launch to Home | Track navigation | Save event | Visits → History | Insights | Report preview |
|---:|---:|---:|---:|---:|---:|---:|
| 0 | 6.75 s | 1.85 s | 3.52 s | 3.09 s | 2.43 s | Not available for an empty diary |
| 100 | 7.07 s | 2.03 s | 3.81 s | 4.68 s | 4.08 s | 15.02 s |
| 2,000 | 8.28 s | 2.44 s | 4.30 s | 5.27 s | 4.17 s | 14.92 s |

These are single simulator runs and include simulator startup, accessibility queries, scrolling, animations, and XCTest waits. The report preview path includes scrolling and previewing 20 selected entries; it does not build a 2,000-entry PDF. These are not instrumented CPU or memory profiles and do not establish a performance threshold.

The screenshot test also recorded a SwiftUI runtime warning: “Invalid frame dimension (negative or non-finite).” Simulator logs attribute it to the SwiftUI runtime in the ParkinKind process, while Xcode points to `PDBridgeApp.swift` without a source line. Code review did not confirm which application input, if any, produced the warning. It was not suppressed and no speculative fix was made; obtain a more actionable location if it recurs on the signed release candidate.

Historical QA notes record a 19/19 simulator UI run and an 18/19 physical iPhone 14 run followed by a targeted pass of the remaining scroll check. The founder also reported passing multilingual entry/paste/persistence, PDF save/reopen, spoken VoiceOver navigation, notification-state explanation, and safe Help cancellation checks on iPhone 14; these are founder-reported observations, not independently witnessed in this checkpoint. All UI-test diaries were isolated and synthetic. Physical development installation evidence is not equivalent to a distribution archive. Locked-state behavior of an ordinary user vault, fluent translation quality, and final release-build checks remain unverified.

ParkinKind V1 does not provide diagnosis, treatment or dose advice, automatic fall detection, continuous monitoring, emergency escalation, active HealthKit integration, speech transcription, external AI, or a medical-device connection. No real-time Watch transfer is claimed. Public App Store submission has not occurred; the individual-account eligibility and privacy questions remain open.

## Product and engineering documentation

- [Official ParkinKind website](https://parkinkind.com/)
- [Privacy policy](https://parkinkind.com/privacy.html)
- [Support](https://parkinkind.com/support.html)
- Existing [privacy](https://tanupunjani.github.io/pd-bridge-case-study/privacy.html) and [support](https://tanupunjani.github.io/pd-bridge-case-study/support.html) URLs remain available for the current beta build.

No open-source license is granted. Public visibility does not grant permission to reuse or commercially distribute this code or assets.
