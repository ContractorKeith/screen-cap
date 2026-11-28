# NNNN. Ad-hoc builds need Screen Recording re-granted after every update

- Status: Accepted
- Date: 2026-11-28
- Code: `App/Onboarding/PermissionOnboarding.swift` (`ScreenRecordingPermission`, `PermissionRegrant`, `PermissionModel.updatedSinceGrant`), `App/AppDelegate.swift` (`PermissionRegrant.record`)

## Context
macOS ties a Screen Recording grant to the exact build (its cdhash) of an ad-hoc signed app. After an update or rebuild the ScreenCap toggle stays on but no longer matches (#141). Pinning an ad-hoc requirement to the identifier would let any ad-hoc app claim the grant, so it is refused on purpose (#146); only a Developer ID signature lets a grant carry over.

## Decision
At launch the app records the `CFBundleVersion` that had permission (`PermissionRegrant.record`). When a later build lacks permission, onboarding shows the re-grant steps expanded. Opening System Settings registers the app in the Screen Recording list (shows the system prompt once) and opens the pane. The stale entry is cleared with `tccutil reset ScreenCapture com.contractorkeith.screencap`, run by the user in Terminal; then Open System Settings adds a fresh entry.

## Consequences
Never pin an ad-hoc requirement to the identifier (#146); `check-bundle.sh` enforces it. The rule is pure and unit-tested.
