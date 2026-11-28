# 0001. Ad-hoc builds keep the default cdhash requirement, so Screen Recording is re-granted after every update

- Status: Accepted
- Date: 2026-11-28
- Code: `scripts/bundle.sh` (ad-hoc signing), `scripts/check-bundle.sh` (designated requirement check), `Tests/ScreenCapTests/BundleAndFileOpenTests.swift` (`bundleScriptKeepsTheDefaultAdHocRequirement`, `checkBundleRejectsAnIdentifierOnlyAdHocRequirement`), `App/Onboarding/PermissionOnboarding.swift` (`ScreenRecordingPermission`, `PermissionRegrant`, `PermissionModel.updatedSinceGrant`), `App/AppDelegate.swift` (`PermissionRegrant.record`)

## Context
codesign's default designated requirement for an ad-hoc signature is the cdhash. It changes every build, so macOS ties a Screen Recording grant to the exact build of an ad-hoc signed app: after an update or rebuild the ScreenCap toggle stays on but no longer matches (#141), and macOS asks for Screen Recording again. The welcome window walks the user through that.

Pinning the requirement to the identifier looks like a fix, but with no certificate to anchor to, any ad-hoc app claiming our identifier would inherit our Screen Recording (TCC) grant (#146). That is refused on purpose. Only a Developer ID signature lets a grant carry over.

## Decision
- Never pass `--requirements` or pin `designated =>` for ad-hoc builds. `bundle.sh` leaves the default.
- `check-bundle.sh` rejects any ad-hoc signature whose requirement is not its cdhash. It accepts only complete `cdhash H"..."` terms, never a weaker alternative hidden in a disjunction (#153).
- It captures `codesign -dv` output into a variable before matching, because `cmd | grep -q` can SIGPIPE `cmd`, which `pipefail` turns into a false "no match".
- At launch the app records the `CFBundleVersion` that had permission (`PermissionRegrant.record`). When a later build lacks permission, onboarding shows the re-grant steps expanded. Opening System Settings registers the app in the Screen Recording list (shows the system prompt once) and opens the pane. The stale entry is cleared with `tccutil reset ScreenCapture com.contractorkeith.screencap`, run by the user in Terminal; then Open System Settings adds a fresh entry.

## Consequences
Anything weaker than the cdhash lets another ad-hoc app impersonate ScreenCap. Never pin an ad-hoc requirement to the identifier (#146); `check-bundle.sh` enforces it. Only Developer ID signing makes grants persist (see ADR 0002). The re-grant rule is pure and unit-tested.
