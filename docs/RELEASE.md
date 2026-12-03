# Release provenance and status

ParkinKind V1.0.0 build 1 is the first TestFlight beta baseline. It was distribution-signed, uploaded, processed, and installed internally through App Store Connect. External Beta App Review was submitted and the last reported status was Waiting for Review. This source repository does not include a signed IPA or an external invitation link. Public App Store release has not occurred.

The signed build was prepared from the internal `codex/parkinkind-motion` checkpoint `92f7a11`. The public GitHub repository has a separate, intentionally sanitized history. Its initial ParkinKind snapshot was merged at `d663bca`; this subsequent source-sync branch carries the remaining motion, medication guidance and report-preview changes from `92f7a11`, omitting local signing team settings, credentials, build outputs and private administrative material. The public commit is therefore source-equivalent for the included iPhone files, not byte-identical to the signed archive.

The production bundle identifier remains `org.pdbridge.private` for storage and signing continuity. The Xcode project and scheme retain their historical `PDBridge` names. These are technical identifiers, not consumer branding. The Watch companion is excluded from the V1 iPhone Release and is not a tested distribution feature.

## Current gates

- External TestFlight access depends on Apple's Beta App Review and the outstanding individual-account eligibility inquiry. Do not imply approval or provide a shareable link until verified in App Store Connect.
- Public App Store submission requires its own approval and review. This beta source tag is a prerelease, not a public launch.
- The ParkinKind product-site preview is separate from the existing production privacy and support URLs. Do not redirect those links until replacements are live and checked.
- Spoken VoiceOver behavior and fluent translations merit additional human review; the SwiftUI invalid-frame warning remains unlocalized.

No open-source license is granted by publication of the source.
