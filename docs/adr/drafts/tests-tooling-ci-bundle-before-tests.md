# NNNN. CI builds the bundle before running tests and smoke-tests the launch

- Status: Accepted
- Date: 2026-11-28
- Code: `.github/workflows/ci.yml`, `.github/workflows/release.yml`, `Tests/ScreenCapTests/BundleAndFileOpenTests.swift` (`ciBuildsBundleBeforeTesting`)

## Context
The bundle and security regression tests (#157) execute against `build/ScreenCap.app`. A missing or stale bundle fails them in CI.

## Decision
`make bundle` runs before `make test` in both ci.yml and release.yml, then `scripts/check-bundle.sh`, then a launch smoke test: the bundled binary with `--capture bogus --quit` must exit 3 ("not started") on its own, proving dyld finds the embedded Sparkle without needing Screen Recording permission. A bad `--region` with `--quit` must also exit 3, a usage error rather than the interactive overlay (#119, #135).

## Consequences
Reordering the steps fails `ciBuildsBundleBeforeTesting`. Dropping the smoke test lets a bundle that crashes at launch pass CI.
