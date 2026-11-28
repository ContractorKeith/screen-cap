# 0006. Every file in the app bundle is user-writable

- Status: Accepted
- Date: 2026-11-28
- Code: `scripts/bundle.sh` (`chmod -R u+w`), `scripts/check-bundle.sh`

## Context
SwiftPM copies some resources read-only (0444). A read-only file makes `xattr -d com.apple.quarantine` fail on it and blocks later updates from touching every file (#142).

## Decision
`bundle.sh` runs `chmod -R u+w` on the app; `check-bundle.sh` fails if any non-symlink file lacks user write permission.

## Consequences
Removing the chmod makes quarantine removal fail on users' machines.
