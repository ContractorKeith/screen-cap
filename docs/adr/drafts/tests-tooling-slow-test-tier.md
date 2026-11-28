# NNNN. Slow end-to-end suites form a separate nightly and release tier

- Status: Accepted
- Date: 2026-11-28
- Code: `Makefile` (`test`, `test-slow`, `SLOW_TESTS`), `.github/workflows/ci.yml`, `.github/workflows/nightly.yml`, `.github/workflows/release.yml`, `Packages/ScreenCapKit/Tests/ScreenCapKitTests/Tags.swift` and `Tests/ScreenCapTests/Tags.swift` (`Tag.slow`)

## Context
Full-size scrolling pages (6000 px Terminal captures, 400-line period-10 pages) and the whole redaction OCR matrix (every inspector setting at every text size) were too slow for every PR (#140), especially in debug builds. Per-pixel `combine` hashing and per-pixel maps are slow in debug, so fixtures also build rows and dither tiles in bulk.

## Decision
- Slow suites carry `.tags(.slow)` and are named `...SlowTests`. SwiftPM cannot filter by tag, so `make test` skips by name (`--skip SlowTests`) and `make test-slow` selects by name (`--filter SlowTests`).
- Both run `swift test --no-parallel`, like CI: CPU-heavy suites starve the cooperative thread pool and make blocking tests time out.
- PR CI runs the fast tier. `nightly.yml` runs the slow tier daily (cron `0 7 * * *`, UTC). `release.yml` runs it before every release.
- Fast-tier twins keep the regression guarded on smaller fixtures: a 100-line period-10 page instead of 400 lines, 100 Terminal rows instead of 200, a 20 + 50 + 20 line repeating page instead of 20 + 80 + 20, and only the weakest redaction settings at the smallest and largest text. The 20 unique lines on the repeating page must stay: with 10, steps near 385 px end in a seam.

## Consequences
A slow suite not named `...SlowTests` runs in the fast tier or never runs in the slow tier. Shrinking a fast-tier fixture below the sizes above stops it catching #98, #112 and #126.
