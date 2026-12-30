# Building FreeTab from source

These instructions cover building the app, packaging it as a `.app` bundle and
`.dmg`, and what you need to know about code signing and macOS privacy
permissions.

## Requirements

- **macOS 13 (Ventura) or later**
- **Xcode 15+** or the **Command Line Tools** (`xcode-select --install`) —
  Swift 5.9 or newer
- No third-party dependencies — the project is pure Swift Package Manager

## Quick build (binary only)

```bash
git clone <your-repo-url>
cd AltTabPro
swift build -c release
.build/release/FreeTab &
```

The bare binary runs, but with two limitations:

- The menu bar shows a fallback glyph instead of the FreeTab icon (icon assets
  live in the app bundle's `Resources`).
- There is no `Info.plist`, so the app isn't marked as a background agent
  (`LSUIElement`) and behaves slightly differently.

For the real thing, use the packaging script below.

## Packaging: `.app` and `.dmg`

`Scripts/make_release.sh` does everything: build → assemble `FreeTab.app`
(Info.plist, app icon `.icns`, menu bar PNG) → code sign → optional `.dmg`.

```bash
Scripts/make_release.sh          # → build/FreeTab.app
Scripts/make_release.sh --dmg    # → build/FreeTab.app + dist/FreeTab-<version>.dmg
```

Environment variables:

| Variable | Default | Purpose |
|---|---|---|
| `SIGN_IDENTITY` | `-` (ad-hoc) | Code-signing identity. See "Code signing" below. |

The script reads the version from `Packaging/Info.plist`
(`CFBundleShortVersionString`) — bump it there (and in the "About" section of
`Sources/AltTabPro/PreferencesView.swift`) when releasing.

## Code signing — and why it matters for permissions

macOS grants privacy permissions (Accessibility, Screen Recording, …) **per app
identity**, which is derived from the code signature:

- **Ad-hoc signing (`SIGN_IDENTITY="-"`)** — the identity is a hash of the
  binary, so *every rebuild looks like a brand-new app*. macOS forgets your
  grant and prompts again. Fine for a one-off local build, annoying for
  development.
- **A stable signing identity** — the identity comes from the certificate, not
  the binary, so grants **survive every rebuild**. This is what the FreeTab
  developer machine uses.

### Creating a stable self-signed certificate (developer machines)

One-time setup; produces an identity that lasts years:

```bash
# 1. Generate a key + self-signed certificate with the codeSigning extension.
mkdir -p ~/freetab-sign && cd ~/freetab-sign
cat > openssl.cnf <<'EOF'
[req]
distinguished_name = req_dn
x509_extensions = v3_ext
prompt = no
[req_dn]
CN = FreeTab Dev Code Signing
[v3_ext]
keyUsage = critical, digitalSignature
extendedKeyUsage = codeSigning
basicConstraints = CA:FALSE
subjectKeyIdentifier = hash
EOF
openssl req -x509 -newkey rsa:2048 -sha256 -days 3650 -nodes \
  -keyout key.pem -out cert.pem -config openssl.cnf

# 2. Bundle key + certificate into a p12 and import it into your login keychain.
openssl pkcs12 -export -inkey key.pem -in cert.pem -out identity.p12 -passout pass:freetab
security import identity.p12 -k ~/Library/Keychains/login.keychain-db \
  -P freetab -T /usr/bin/codesign -A
```

Then build with that identity:

```bash
SIGN_IDENTITY="FreeTab Dev Code Signing" Scripts/make_release.sh --dmg
```

After the first launch and one Accessibility grant, permissions persist across
all future rebuilds.

### Notarization (public distribution)

Apps distributed outside the Mac App Store that aren't notarized by Apple
trigger a Gatekeeper warning on other Macs ("can't be checked for malicious
software"). Users can still install with right‑click → **Open** (documented in
the README). To remove the warning entirely you would need an Apple Developer
account ($99/year), a `Developer ID Application` certificate, and
`notarytool` — out of scope for this project, but the packaging script's
`SIGN_IDENTITY` hook is where such a certificate would plug in.

## Runtime permissions

| Permission | Required? | Why |
|---|---|---|
| **Accessibility** | Yes | Enumerating other apps' windows (titles, minimized state), un-minimizing and raising windows on switch |
| **Screen Recording** | No | Only needed for native window-thumbnail capture; the app currently shows app icons instead |
| **Input Monitoring** | No | The hotkey uses Carbon `RegisterEventHotKey` and passive event monitors that never consume input |

Grant Accessibility in **System Settings → Privacy & Security → Accessibility**
if the first-launch prompt was dismissed.

## Project structure notes

- `Package.swift` — SwiftPM manifest; product name `FreeTab`, target
  `AltTabPro` (historical name), platform macOS 13+.
- `Packaging/Info.plist` — bundle template. `LSUIElement = true` makes the app
  a menu bar background agent (no Dock icon, no launch windows).
- `Packaging/FreeTab.png` — source icon (1254×1254). The script generates
  `AppIcon.icns` (all sizes) and a 36×36 menu bar asset from it with `sips` /
  `iconutil`.
- The development log is written to `/Users/cshabazian/FreeTabApp/switcher_log.txt`
  when that directory exists (developer machines); elsewhere logging is
  silently skipped.

## Releasing a new version

1. Bump `CFBundleShortVersionString` and `CFBundleVersion` in
   `Packaging/Info.plist`.
2. Bump the version shown in Settings (`Sources/AltTabPro/PreferencesView.swift`,
   "About" group).
3. `SIGN_IDENTITY="<your identity>" Scripts/make_release.sh --dmg`
4. Test the built `.dmg` on a clean user account if possible.
5. Tag the release: `git tag v<version> && git push --tags`.
