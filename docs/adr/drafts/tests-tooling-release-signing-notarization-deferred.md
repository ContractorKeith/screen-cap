# NNNN. Developer ID signing and notarization stay disabled until there is an Apple Developer account

- Status: Accepted
- Date: 2026-11-28
- Code: `scripts/bundle.sh` (`SIGN_IDENTITY`), `scripts/dmg.sh` (first-launch note), `.github/workflows/release.yml` (disabled steps)

## Context
There is no Apple Developer account, so releases are ad-hoc signed and not notarized. macOS 15 dropped right-click > Open as a way past Gatekeeper (#128).

## Decision
- `bundle.sh` signs ad hoc by default. Setting `SIGN_IDENTITY="Developer ID Application: <Name> (<TEAMID>)"` switches to the Developer ID path, with hardened runtime and a timestamp. Sparkle's nested helpers (Autoupdate, Updater.app, XPC services) are signed first, on their own.
- The DMG carries "If ScreenCap won't open.txt" explaining how to get past Gatekeeper.
- `release.yml` keeps the signing and notarization steps ready but disabled. To enable them, uncomment, add the secrets, and pass `SIGN_IDENTITY` to the DMG step.

Disabled signing step (imports the certificate into a temporary keychain):

```yaml
- name: Import signing certificate
  env:
    MACOS_CERTIFICATE: ${{ secrets.MACOS_CERTIFICATE }}         # base64 .p12
    MACOS_CERTIFICATE_PWD: ${{ secrets.MACOS_CERTIFICATE_PWD }}
  run: |
    KEYCHAIN="$RUNNER_TEMP/signing.keychain-db"
    KEYCHAIN_PWD="$(uuidgen)"
    echo "$MACOS_CERTIFICATE" | base64 --decode > "$RUNNER_TEMP/cert.p12"
    security create-keychain -p "$KEYCHAIN_PWD" "$KEYCHAIN"
    security set-keychain-settings -lut 21600 "$KEYCHAIN"
    security unlock-keychain -p "$KEYCHAIN_PWD" "$KEYCHAIN"
    security import "$RUNNER_TEMP/cert.p12" -P "$MACOS_CERTIFICATE_PWD" -A -t cert -f pkcs12 -k "$KEYCHAIN"
    security set-key-partition-list -S apple-tool:,apple: -k "$KEYCHAIN_PWD" "$KEYCHAIN"
    security list-keychains -d user -s "$KEYCHAIN" login.keychain
    echo "SIGN_IDENTITY=Developer ID Application: <Name> (${{ secrets.APPLE_TEAM_ID }})" >> "$GITHUB_ENV"
```

Disabled notarization step (enable together with signing, after the DMG is built):

```yaml
- name: Notarize and staple
  env:
    APPLE_ID: ${{ secrets.APPLE_ID }}
    APPLE_TEAM_ID: ${{ secrets.APPLE_TEAM_ID }}
    APPLE_APP_PASSWORD: ${{ secrets.APPLE_APP_PASSWORD }}   # app-specific password
  run: |
    codesign --force --timestamp --sign "$SIGN_IDENTITY" "dist/ScreenCap-$VERSION.dmg"
    xcrun notarytool submit "dist/ScreenCap-$VERSION.dmg" \
      --apple-id "$APPLE_ID" --team-id "$APPLE_TEAM_ID" --password "$APPLE_APP_PASSWORD" --wait
    xcrun stapler staple "dist/ScreenCap-$VERSION.dmg"
```

## Consequences
With Developer ID the default designated requirement is anchored to Apple and the team ID, so Screen Recording grants persist across updates and cannot be forged (contrast `adhoc-designated-requirement`). Until then users re-grant after every update and rely on the Gatekeeper note. Remove the DMG note when notarization lands.
