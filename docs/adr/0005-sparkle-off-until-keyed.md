# 0005. Sparkle updates stay off until a real EdDSA public key is committed

- Status: Accepted
- Date: 2026-11-28
- Code: `scripts/appcast.sh`, `scripts/bundle.sh` (Sparkle embedding), `.github/workflows/release.yml` (disabled appcast step), `Casks/screen-cap.rb`, `App/Resources/Info.plist` (`SUPublicEDKey`), `App/Updates/UpdaterController.swift` (`UpdaterConfiguration`, `UpdaterController`), `Tests/ScreenCapTests/ShipTests.swift`, `Tests/ScreenCapTests/RegressionTests.swift` (`SettingsResetRegressionTests`)

## Context
Sparkle verifies updates against `SUPublicEDKey`. The key does not exist yet, so Info.plist carries the `REPLACE_WITH_...` placeholder (`UpdaterConfiguration.placeholderKey`). Sparkle ships as a dynamic framework.

Sparkle refuses unsigned updates. Info.plist ships a placeholder `SUPublicEDKey` until a real key is generated with Sparkle's `generate_keys`.

## Decision
- `bundle.sh` embeds `Sparkle.framework` into `Contents/Frameworks` with `ditto` (it keeps the framework's symlinks) and points the rpath at it.
- The updater is off while the key is the placeholder. `shippedInfoPlistKeepsTheUpdaterOff` (#135) runs the shipped plist through the real check; when a real key lands, flip it to `isEnabled` and delete the placeholder. The placeholder is not a UserDefaults key, so the settings-reset registry test removes it from the scanned keys.
- One-time setup on the maintainer machine: `swift package resolve` (downloads Sparkle's tools into `.build/artifacts`); run `.build/artifacts/sparkle/Sparkle/bin/generate_keys` (stores the private EdDSA key in the login Keychain and prints the public key); paste the public key into Info.plist as `SUPublicEDKey` and commit it. Back up the private key with `generate_keys -x <file>`: losing it means users cannot update.
- Per release: `make dmg && scripts/appcast.sh`, then attach `dist/appcast.xml` to the GitHub Release next to the DMG. The feed URL is `releases/latest/download/appcast.xml`. `appcast.sh` passes a download URL prefix so downloads resolve to the release asset for each version's tag.
- In `release.yml`, the disabled appcast step is enabled once the key is committed: export the private key with `generate_keys -x key.txt`, store it as the `SPARKLE_PRIVATE_KEY` secret, add a "Generate appcast" step running `echo "$SPARKLE_PRIVATE_KEY" | scripts/appcast.sh --ed-key-file -`, then add `dist/appcast.xml` to the `gh release create` file list.
- Add `auto_updates true` to the cask once the key is set and Sparkle updates in-app.
- `UpdaterConfiguration.isEnabled` requires a feed URL and a non-placeholder key. When disabled (dev builds, placeholder key) Sparkle never starts and "Check for Updates…" opens the GitHub releases page instead.

## Consequences
Shipping a build with a junk key would start Sparkle against it; the plist test fails first. Skipping the embed step crashes the app at launch because dyld cannot find Sparkle (the CI launch smoke test catches it). Starting Sparkle without a key shows errors on every launch.
