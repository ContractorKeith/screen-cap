# 0009. The Makefile adapts to Command Line Tools-only toolchains

- Status: Accepted
- Date: 2026-11-28
- Code: `Makefile` (`DEVELOPER_DIR_ACTIVE`, `LINT_ENV`, `test`)

## Context
With Command Line Tools only (no Xcode), Swift Testing lives outside SwiftPM's default search paths, so plain `swift test` runs 0 tests. SwiftLint looks for sourcekitd inside Xcode unless told where the toolchain is.

## Decision
`make test` detects the active developer dir and passes the Swift Testing paths explicitly in the CLT case. `make lint` sets `TOOLCHAIN_DIR` to the active developer dir.

## Consequences
Use `make test`, not bare `swift test`, on a CLT-only Mac. See AGENTS.md.
