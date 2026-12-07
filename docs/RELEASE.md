# Release provenance and beta status

**Last updated from project records: 7 December 2026.** This note records the confirmed build distinction; it is not a live App Store Connect status check.

## TestFlight build

ParkinKind 1.0.0 build 1 is the uploaded TestFlight baseline. Internal installation was reported successful, and external Beta App Review later approved limited external testing. No invitation link is published in this repository. The approved beta is not a public App Store release; Apple individual-account eligibility and privacy questions remain open.

## Local release candidate

Build 2 is a separate local release candidate prepared for QA. It has **not** been uploaded to App Store Connect, is not part of TestFlight, and is not available to testers. Its signed artifact and private QA evidence remain outside this public repository.

## Public source snapshot

This repository is a sanitized source snapshot associated with the build 1 source checkpoint `92f7a11`; it has separate public Git history and is not byte-identical to a signed archive. It does not contain signing keys, provisioning profiles, release binaries, private corporate records, or personal test records. Do not treat this source snapshot as build 2.

The production bundle identifier remains `org.pdbridge.private` for storage and signing continuity. Historical Xcode project and scheme names are technical identifiers. The Watch companion is not included as a tested V1 distribution feature.

## Release boundaries

- External Beta App Review approved build 1 for limited testing. A beta invitation is not a public App Store release or a determination on outstanding account and privacy questions.
- No public App Store release has occurred.
- The current product website, privacy policy and support page are at `https://parkinkind.com/`, `/privacy` and `/support`. Existing GitHub Pages privacy and support URLs remain operational for continuity.
- ParkinKind is a personal observation journal and appointment-preparation tool. It does not diagnose, recommend treatment or medication doses, detect falls automatically, continuously monitor, or provide emergency response.

No open-source license is granted by publication of the source.
