# Quality evidence and limits

The public GitHub Actions workflow checks source contracts and an unsigned iPhone Release build. Native contract tests cover report selection, corrections, medication records and storage behavior. The vault integration script uses a disposable isolated Keychain rather than the user's login Keychain.

Development evidence includes a 30 November Release screenshot UI pass (1/1) on iPhone 18 Pro Max Simulator, iOS 27.2, and synthetic 0-, 100-, and 2,000-record UI scenarios on iPhone 18 Pro Simulator. Historical QA notes record a 19/19 simulator run and an 18/19 physical iPhone 14 run followed by a targeted pass of the final scroll check. Founder reports of multilingual entry, PDF save/reopen, spoken VoiceOver, notification explanation and Help cancellation are identified as founder reports, not independently witnessed automated checks.

Motion changes were tested with Reduce Motion enabled and disabled; final physical QA confirmed the longer introduction was readable and that Reduce Motion bypassed the animated wordmark/tagline sequence. Single-run XCTest timings include automation waits and are not CPU, frame-rate, battery or clinical performance benchmarks. A SwiftUI invalid-frame warning during note-editor keyboard focus remains unlocalized and unsuppressed. WatchConnectivity end-to-end delivery, fluent translations, and locked-device vault behavior need more verification.

All published screenshots use synthetic demonstration entries. No real patient diary, audio, device identifier or local encrypted vault belongs in this repository.
