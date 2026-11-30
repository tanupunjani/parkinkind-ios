# ParkinKind iOS implementation

ParkinKind is a native SwiftUI iPhone journal for voluntary observations and factual appointment preparation. V1 is frozen for reliability and release preparation. It is not diagnostic, treatment, emergency-monitoring, or automatic fall-detection software.

## App structure

- App/NativeViews.swift contains the four main destinations, capture, History, Insights, Visits, medication, Settings, and Help flows.
- App/DiaryModel.swift owns observable app state, coordinates storage, protected-data transitions, local voice staging, and local reminder actions.
- Observation.swift, ObservationAnalytics.swift, and ObservationService.swift define saved records, factual report selection, descriptive summaries, and domain operations.
- ProtectedObservationVault.swift implements the encrypted local vault; ObservationBackup.swift implements user-directed encrypted import/export.
- App/PDDesignSystem.swift and NativeStrings.swift hold the Velvet Sunrise tokens, reusable layout components, and native labels.
- App/PDBridgeApp.swift handles first-launch welcome and installs notification action handling.
- App/WatchInbox.swift and the Watch target source remain for future work. The iPhone V1 Release does not embed the Watch app and does not start WatchConnectivity.

## Storage and privacy behavior

The local vault uses CryptoKit AES-GCM with a device-only Keychain key and protected files. The vault directory is excluded from device backup. A user may create a passphrase-encrypted export and choose its destination; the app cannot remove exported copies. Audio is optional, remains local, is reviewed before saving, and is not transcribed. Reminder text is generic and notification delivery is not guaranteed.

These are implementation facts, not a security certification. The app has no login or hosted diary in the inspected V1 target. HealthKit, automatic fall detection, cloud synchronization, external AI, diagnosis, and treatment recommendations are not active.

## Accessibility and design

V1 uses the approved Velvet Sunrise palette, the two-arch ParkinKind identity, SF system typography, adaptive light/dark colors, Dynamic Type, Comfort Mode, accessible labels and values, large touch targets, and right-to-left layout support. The Gujarati, Hindi, and Urdu interface resources remain draft translations and require fluent review. Unicode note text is preserved as entered.

## Build and automated checks

From this directory:

~~~sh
cd ../../native
xcodebuild -project PDBridgeNative.xcodeproj \
  -scheme PDBridge -configuration Release \
  -destination 'generic/platform=iOS' \
  CODE_SIGNING_ALLOWED=NO build
~~~

From the repository root:

~~~sh
node native/ios/Tests/project-check.mjs
node native/ios/Tests/scaffold-check.mjs
bash native/ios/Tests/run-vault-integration.sh
python3 native/project/verify_iphone_only_release.py
~~~

The UI tests pass a random run identifier and use a separate protected vault and Keychain identity. They never open the ordinary diary. Release screenshot tests use clearly marked synthetic entries. A successful simulator test does not establish physical-device behavior.

## Release and validation status

The V1 Release app is iPhone-only. It retains the existing production bundle identifier. The public source snapshot intentionally contains no developer team, certificate, or provisioning profile. A verified Personal Team has been used for local development installation only; no paid distribution membership or App Store/TestFlight submission is recorded here.

The app has been installed and launched on an iPhone 14. Previously recorded physical checks include observation capture and report workflows; current release sign-off still requires manual review of the final signed build, microphone permission/recording, delivered and denied reminders, Files PDF save/reopen, spoken VoiceOver, and preservation across relaunch. The iPhone 14 is now reported on iOS 27.2.1. WatchConnectivity end-to-end delivery, automatic fall detection, and Samsung support remain unverified and outside V1.

Design documentation is in native/design/README.md. Release drafts, actual simulator screenshots, and acceptance notes live under docs/release/.
