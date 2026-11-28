# NNNN. Ad-hoc builds keep the default cdhash designated requirement

- Status: Accepted
- Date: 2026-11-28
- Code: `scripts/bundle.sh` (ad-hoc signing), `scripts/check-bundle.sh` (designated requirement check), `Tests/ScreenCapTests/BundleAndFileOpenTests.swift` (`bundleScriptKeepsTheDefaultAdHocRequirement`, `checkBundleRejectsAnIdentifierOnlyAdHocRequirement`)

## Context
codesign's default designated requirement for an ad-hoc signature is the cdhash. It changes every build, so macOS asks for Screen Recording again after each rebuild or update; the welcome window walks the user through that. Pinning the requirement to the identifier looks like a fix, but with no certificate to anchor to, any ad-hoc app claiming our identifier would inherit our Screen Recording (TCC) grant (#146).

## Decision
- Never pass `--requirements` or pin `designated =>` for ad-hoc builds. `bundle.sh` leaves the default.
- `check-bundle.sh` rejects any ad-hoc signature whose requirement is not its cdhash. It accepts only complete `cdhash H"..."` terms, never a weaker alternative hidden in a disjunction (#153).
- It captures `codesign -dv` output into a variable before matching, because `cmd | grep -q` can SIGPIPE `cmd`, which `pipefail` turns into a false "no match".

## Consequences
Anything weaker than the cdhash lets another ad-hoc app impersonate ScreenCap. Only Developer ID signing makes grants persist (see `release-signing-notarization-deferred`).
