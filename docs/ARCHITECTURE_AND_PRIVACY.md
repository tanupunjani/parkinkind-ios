# Architecture and privacy

The native V1 iPhone target uses SwiftUI views backed by `DiaryModel`, `ObservationService`, and local Observation/medication models. `ProtectedObservationVault` serializes records into encrypted files using CryptoKit AES-GCM with a device-only Keychain key. iOS file protection and backup exclusion reduce exposure of locally stored health observations. The user can explicitly export a separately passphrase-protected archive and select its destination; a Files provider may then retain a copy outside the app. Restoring an older export may restore an entry later deleted locally.

Voice capture uses AVFoundation and stays local. Language labels are metadata, not transcription. Generic reminders use UserNotifications; the app records Taken/Skip/Snooze only after a user action, never from notification dismissal. Descriptive Insights count recorded items and do not infer disease progression, medication effectiveness or missing-data meaning. Appointment reports select records and use the system print/PDF flow. Same-device caregiver authorship is explicit; the Help flow uses a reviewed, user-initiated Phone handoff.

The reviewed V1 target has no app account, diary backend, advertising SDK, analytics SDK or automatic health-data upload. The app does not collect support email submissions through its native code. Ordinary support email is not a secure channel for sending medical records. This document describes implementation, not a security certification or a legal privacy assurance.

The Watch source remains in Git for research and future work. It is not embedded in the V1 Release. Automatic fall detection, continuous monitoring, emergency escalation, clinical scoring, speech recognition, remote caregiver sync and AI medical advice are outside V1.
