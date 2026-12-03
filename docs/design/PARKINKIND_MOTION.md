# ParkinKind motion and interaction system

Status: included in the publishable ParkinKind V1 source snapshot, derived from the internal motion branch.
Baseline captured: 2026-11-30 on iPhone 18 Pro Simulator, iOS 27.2.

## Principles

- Motion is short, highly damped, and attached to a user action or state change.
- The system Reduce Motion setting disables app-authored animation. Primary controls remain stationary and immediately actionable.
- Native sheets and the keyboard keep their platform-managed presentation and dismissal behavior.
- No continuous decoration, shaking, flashing, parallax, gesture-only navigation, or animation delay on capture, medication actions, deletion, or report actions.
- No haptic feedback is added in this pass; selection and confirmation remain visible and accessible without requiring vibration.

## Tokens

The reusable source is `ParkinKindMotion` in `native/ios/App/PDDesignSystem.swift`. Callers use `animation(_:reduceMotion:)`; it returns no animation when Reduce Motion is enabled.

| Token | Default | Intended use |
| --- | --- | --- |
| `buttonPress` | 0.20 s spring, damping 0.94 | Subtle press/release response on the established button style |
| `selection` | 0.30 s spring, damping 0.92 | Tab and segmented selection |
| `cardExpansion` | 0.34 s spring, damping 0.94 | Appointment report preview expansion |
| `screenTransition` | 0.28 s spring, damping 0.96 | Cross-fade between the four retained tab roots |
| `modalPresentation` | 0.36 s spring, damping 0.94 | Default for future app-owned content transitions inside a modal; the OS owns sheet entry/exit |
| `bottomSheet` | 0.40 s spring, damping 0.96 | Default for future app-owned content transitions inside a sheet; the OS owns sheet entry/exit |
| `chartUpdate` | 0.40 s spring, damping 0.96 | Insights and appointment chart values; compact metric changes |
| `successConfirmation` | 0.18 s ease-out | Success and correction feedback; announcements are posted immediately |
| `loadingTransition` | 0.20 s ease-in-out | Permission-wait button label |
| `welcome` | 0.46 s spring, damping 0.96 | Welcome content and transition into Home |
| `logo` | 0.56 s spring, damping 0.97 | Welcome mark opacity and minimal scale entrance |
| `audioMeter` | 0.14 s ease-out | Small microphone input meter changes while recording |

All spring damping is high to avoid overshoot. The small welcome scale begins at 0.97 and settles without delaying the Get started action. The system zoom transition to History is used only when opened from Visits, on iOS 18 or later, and while Reduce Motion is off; all other routes use the normal native push.

## Implemented use

- `ActionStyle`: restrained press opacity and 0.985 scale; no scale change under Reduce Motion.
- Bottom navigation: matched-geometry selected capsule plus a short screen cross-fade. Tab labels and selected traits are unchanged.
- Visits → History: native zoom transition on supported systems, with a standard navigation push fallback.
- Insights and report charts: value changes animate without altering the underlying counts or selection.
- Appointment report preview: damped expansion; review/save actions are not delayed.
- Notices and metric values: short confirmation/count transitions; VoiceOver announcements remain immediate.
- Welcome: mark appears with a small opacity/scale transition, without an artificial startup wait.
- Cold launch: the native white logo screen hands off to a skippable, short mask reveal of the approved gradient bridge mark, wordmark, and tagline. The diary loads behind it. A notification launch bypasses the introduction; resuming from background never creates a new one.
- Settings: Preview welcome experience opens the existing welcome view without changing its completion flag or the encrypted diary.
- Voice recording: an accessible, approximate input-level visual meter updates only after the user starts recording. It reads AVAudioRecorder's level meter; it is not a waveform, speech recognition, transcription, or audio storage path. Audio remains subject to the existing review/save flow.

## Accessibility and motion safety

Reduce Motion is checked from SwiftUI's `accessibilityReduceMotion` environment for the views that animate. `DiaryModel` also checks UIKit's current Reduce Motion value before animating a notice, so model-originated confirmations do not bypass the preference. Large controls, tab reading order, static labels, recording consent, and the explicit stop/review step are unchanged. The live meter exposes one concise label and a coarse level value; its bars are hidden from individual VoiceOver traversal and it does not announce each sample.

The physical iPhone 14 test confirmed that, with Reduce Motion enabled, the updated build proceeds from the native launch screen directly to Home. Both SwiftUI and UIKit read the setting as enabled during the diagnostic run. The native white launch screen still appears briefly; it is not the app-authored brand animation. Simulator/XCUITest does not automate the system Motion switch in this checkpoint.

## Performance baseline

The existing isolated UI test `testResponsivenessAcrossFictionalDiarySizes` ran against separate per-run encrypted test vaults with 0, 100, and 2,000 synthetic records. The stages are XCUITest wall-clock measurements, including launch and accessibility synchronization; they are not pure animation latency or microbenchmark timings. `report_ms=0` for the empty fixture means the report stage was skipped because no entry was available.

| Fictional records | Startup ms | Tab navigation ms | Save ms | History ms | Insights ms | Report ms |
| ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 0 | 6,767 | 1,908 | 3,636 | 2,840 | 2,482 | skipped |
| 100 | 7,336 | 2,021 | 3,942 | 4,758 | 4,106 | 15,290 |
| 2,000 | 8,255 | 2,501 | 4,358 | 5,310 | 4,237 | 15,292 |

The detailed baseline test results and recordings were retained locally during development; temporary result paths are not part of this public source repository.

The signed simulator after run passed the same 0, 100, and 2,000 record fixture test. The added chart update stage makes the total journey longer but is measured separately:

| Fictional records | Startup ms | Tab navigation ms | Save ms | History ms | Insights ms | Chart update ms | Report ms |
| ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 0 | 5,296 | 1,724 | 3,711 | 3,282 | 2,578 | 742 | skipped |
| 100 | 5,713 | 1,866 | 3,388 | 4,661 | 4,065 | 848 | 12,293 |
| 2,000 | 6,227 | 2,062 | 4,064 | 5,254 | 3,558 | 1,728 | 12,564 |

These are one run per fixture and include XCTest synchronization; differences are not sufficient to claim a measured speedup or 60 FPS. The unsigned simulator attempt failed Keychain access with `-34018`; rerunning with local ad hoc signing passed, with the original save assertion intact. Animated empty Insights charts produced a cluster of SwiftUICore invalid-frame warnings; chart animation now stays off for an empty diary, and the focused navigation rerun produced no such warning. The Release screenshot pass reproduced one separate warning while focusing the note editor keyboard. Xcode associated it with SwiftUICore and no actionable app source line. It is not suppressed.

## Evidence and remaining measurement limits

- Focused UI tests passed for cold launch/welcome preview, motion navigation, diary/report, dark/Comfort/Urdu layouts, medication records, and the Release screenshot set. The source and permission contract check also passed.
- A 15-second local Instruments Time Profiler trace of simulator cold launch recorded 2,422 app samples, including 1,843 on the main thread. The potential-hangs table contained one 734 ms SpringBoard event and no ParkinKind event. This short trace does not establish frame rate or battery use.
- Instruments' Animation Hitches template returned “Hitches is not supported on this platform” for the simulator. No FPS or 60 FPS claim is made.
- Current Release screenshots and introduction/navigation recordings were retained as local development evidence. They are not published here because the recordings have not completed a frame-by-frame privacy review.
- The isolated local QA Release build was installed and opened on a physical iPhone 14. Home and Settings → Preview welcome were captured on the device. The first animation was too fast to read; a longer version was installed and the founder confirmed it was readable. Xcode's CoreDevice screen-record feature reported unsupported for this phone, so physical video is not claimed.
