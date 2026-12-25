# Releasing macontrol

Releases are signed with one self-signed certificate, "macontrol Self-Signed", made once on the
maintainer's Mac. macOS ties Full Disk Access to the app's designated requirement. With an ad hoc
signature that requirement is a hash of the exact build, so every rebuild and every update loses
the grant. With the certificate it is `identifier "dev.macontrol.Macontrol" and certificate leaf =
H"…"`, the same for every build signed with it. There is no paid Apple account (board journal
M-0045), so there is no notarization.

The maintainer builds, signs and publishes from their Mac, so the signing key never leaves it. GitHub
Actions can do the same when a `v*` tag is pushed, once it has the key (step 2 below). macOS tests run
on the maintainer's Mac before tagging. The Windows zip always comes from GitHub Actions, which builds
and tests every push on Windows (`.github/workflows/windows.yml`).

## One-time setup

1. Create the certificate:

   ```bash
   scripts/make-signing-cert.sh
   ```

   It opens no dialogs and does not touch the login keychain. It creates:

   | File | What it is |
   |---|---|
   | `~/Library/Keychains/macontrol-signing.keychain-db` | The identity, in its own keychain, added to your keychain search list. Never locks on a timer or on sleep; codesign may use the key without asking. |
   | `~/.config/macontrol/signing.env` | The keychain password and the .p12 password (0600). |
   | `~/.config/macontrol/macontrol-signing.p12` and `.p12.b64` | The identity as a .p12, and the same in base64 for GitHub (0600). Removed in step 3. |

   Running it again keeps the existing certificate. It unlocks the keychain, puts it back on the
   search list and re-checks that `codesign` signs without a prompt. None of these files are in
   the repo.

   A new certificate also needs its hash in `RELEASE_REQUIREMENT`, in `.github/workflows/release.yml`
   (see "If the key leaks").

2. Optional: give the certificate to GitHub, so that a pushed tag builds the release there. Run these
   yourself, as `Ege-BULUT` (`gh auth status`):

   ```bash
   gh secret set MACONTROL_SIGNING_P12 --repo Ege-BULUT/macontrol < ~/.config/macontrol/macontrol-signing.p12.b64
   (. ~/.config/macontrol/signing.env && printf %s "$MACONTROL_SIGNING_PASSWORD" | gh secret set MACONTROL_SIGNING_PASSWORD --repo Ege-BULUT/macontrol)
   gh variable set MACONTROL_RELEASE_ON_GITHUB --body true --repo Ege-BULUT/macontrol
   ```

   Without the variable the workflow skips the release. With it and without the secrets it fails: it
   never falls back to ad hoc signing.

3. Back up `macontrol-signing.p12` and `MACONTROL_SIGNING_PASSWORD` (in `signing.env`) offline,
   for example in a password manager. A lost certificate means every user grants Full Disk Access
   once more. Then remove both from this Mac:

   ```bash
   scripts/make-signing-cert.sh --remove-export
   ```

   It first checks that the keychain still opens with the password left in `signing.env` and
   still holds the identity; if not, it removes nothing. Then it deletes the .p12, the .p12.b64
   and the .p12 password. The keychain and its password stay, so local builds still sign.

   This removes the plain copies, not the key. The keychain file plus the password in
   `signing.env` are still a full copy, readable by anything running as you, and the keychain can
   be decrypted offline with that password (see "Who can sign as macontrol"). The script imports
   the key with `security import -x`, which blocks `security export`, not that offline read.
   `scripts/test-signing.sh` checks the scripts and the workflow's certificate check without
   touching a real keychain.

## Local builds

`scripts/signing-identity.sh` prints `macontrol Self-Signed` when this Mac has the certificate
(it unlocks the keychain first, so codesign never asks), otherwise `-` for ad hoc.
`bundle-app.sh` uses it when `SIGN_IDENTITY` is unset, and stops if the lookup fails:

```bash
scripts/bundle-app.sh                   # SIGN_IDENTITY=- scripts/bundle-app.sh signs ad hoc
codesign -d -r- build/Macontrol.app     # designated => identifier "dev.macontrol.Macontrol" and certificate leaf = H"…"
```

## Cutting a release

1. On main: set `VERSION` in `scripts/bundle-app.sh`, and add a `## 0.2.0, <date>, preview`
   section to `CHANGELOG.md`. That section becomes the release notes.
2. Run `swift test` and commit.
3. Push, and wait until the Windows workflow is green for that commit. Its `windows` artifact holds
   `mctl-<version>-windows-x86_64.zip`.
4. Build, check the signature against the pinned requirement, and zip:

   ```bash
   scripts/bundle-app.sh release
   codesign --verify --strict --test-requirement="=$(sed -n "s/.*RELEASE_REQUIREMENT: '\(.*\)'/\1/p" .github/workflows/release.yml)" build/Macontrol.app
   ditto -c -k --norsrc --noextattr --keepParent build/Macontrol.app dist/Macontrol-0.2.0.zip
   gh run download --name windows --dir dist/windows "$(gh run list --workflow windows.yml --commit "$(git rev-parse HEAD)" --json databaseId --jq '.[0].databaseId')"
   find dist/windows -name '*.zip' -exec mv {} dist/ \;
   scripts/sign-windows.sh dist/mctl-0.2.0-windows-x86_64.zip
   (cd dist && for zip in *-0.2.0*.zip; do shasum -a 256 "$zip" > "$zip.sha256"; done)
   ```

5. Tag, push the tag, and publish with this version's section of `CHANGELOG.md` as the notes:

   ```bash
   git tag v0.2.0 && git push origin v0.2.0
   awk '/^## 0.2.0,/ { f = 1; next } /^## / { f = 0 } f' CHANGELOG.md > dist/notes.md
   gh release create v0.2.0 dist/*-0.2.0*.zip dist/*-0.2.0*.zip.sha256 dist/*-0.2.0*.zip.sig --verify-tag --title "Macontrol 0.2.0" --notes-file dist/notes.md
   ```

   From 0.4.0 on, every copy of macontrol reads this list at every start and offers what it finds: publish with all
   files at once, under exactly these names. `sign-windows.sh` needs `macontrol-signing.p12`; if step 3 above removed it,
   put it back from the backup for the release. Without the `.sig`, `mctl.exe` refuses the update.

   A tag with a suffix (`v0.2.0-beta.1`) is a pre-release (`--prerelease`), and the site never serves it.

With `MACONTROL_RELEASE_ON_GITHUB` set, pushing the tag is enough for the Mac zip.
`.github/workflows/release.yml`, on a `macos-26` runner with Xcode 26.6 (Swift 6.3):

- imports the two secrets into a temporary keychain, deleted at the end;
- runs `scripts/bundle-app.sh release` with `SIGN_IDENTITY="macontrol Self-Signed"`, checks the
  version, and checks the app with `codesign --verify --strict` against `RELEASE_REQUIREMENT`, the
  designated requirement pinned in the workflow. A build signed with any other certificate fails;
- zips the app with `ditto --norsrc --noextattr` (no `._` entries, so `unzip` keeps the signature
  intact) to `Macontrol-<version>.zip`, writes `Macontrol-<version>.zip.sha256`;
- creates the GitHub Release with both files, or replaces the files if the release already exists.

There is no build cache: GitHub restores one only for the same tag, and it would put old build
output into the build the release key signs. The cost of one run is not measured yet; check it on
the first run's summary page. The job stops after 15 minutes.

## Publishing the download

The site serves the Mac zip itself and links the Windows zip on the GitHub release. After the release
exists:

```bash
scripts/deploy-site.sh
```

`scripts/board-sync.sh` runs it too, after every board change. It serves the newest release of
one line, `SITE_RELEASE` in the script (`0.4` now), whose tag has no suffix. A tag with a suffix
(`v0.2.0-beta.1`) is a candidate and is never served. It writes the version, size, date and SHA-256
into the pages, redirects `/downloads/latest.zip` to the versioned file, and deploys
macontrol.vercel.app. The screenshots and the changelog come from the served tag (`git archive`),
so fetch the tag into your clone first (`git fetch --tags`), or the deploy stops.

The page copy describes one line, and the copy and `SITE_RELEASE` change in one commit. The 0.2 copy
landed on main before v0.2.0 was tagged, so until the v0.2.0 release exists every deploy stops with
"no v0.2.x release in Ege-BULUT/macontrol", the one `board-sync.sh` runs included: the board is still
pushed, and the live site keeps its last 0.1.1 deploy. To preview the copy before the tag, run
`scripts/deploy-site.sh --dry-run --zip <a local Macontrol-0.2.0.zip>`: without the tag, a dry run takes
the screenshots and the changelog from HEAD instead. A real deploy still needs the tag.

## Releasing the Android app

It has version numbers and tags of its own, `android-v<version>`, so that "latest" on GitHub and the site's Mac download
stay with the Mac release.

1. On main: raise `versionCode` and set `versionName` in `android/app/build.gradle.kts`, add a `## Android 0.3.0, <date>, preview`
   section to `CHANGELOG.md`, and wait until the Android workflow is green.
2. Build and sign, install the file on an emulator, and go through it once:

   ```bash
   scripts/release-apk.sh
   ```

3. Tag and publish:

   ```bash
   git tag android-v0.3.0 && git push origin android-v0.3.0
   awk '/^## Android 0.3.0,/ { f = 1; next } /^## / { f = 0 } f' CHANGELOG.md > dist/notes.md
   gh release create android-v0.3.0 dist/macontrol-android-0.3.0.apk dist/macontrol-android-0.3.0.apk.sha256 --verify-tag --latest=false --title "macontrol 0.3.0 for Android" --notes-file dist/notes.md
   ```

4. Set `ANDROID_RELEASE` in `scripts/deploy-site.sh` and the link in `README.md`, and deploy the site.

The key is `~/.config/macontrol/android-signing.p12`, with its password in `android-signing.env` beside it; the first run of
the script made both. Back up the two files. Android installs an update only if it has the same signature, so without the
key every user must uninstall first, which also loses their History (the Trash folder stays).

## What users see

- **First launch (expected, not yet tested with a downloaded self-signed build):** macOS says it
  cannot verify the app, because it is not notarized. They allow it once in System Settings >
  Privacy & Security > Open Anyway (macOS 15 and later), or Control-click > Open (macOS 14). Only
  the `spctl --assess` rejection of the self-signed app has been checked, not a quarantined
  download. The site's install page walks through this.
- **Full Disk Access:** granted once. An update signed with the same certificate satisfies the
  requirement macOS stored, so the grant stays. The first certificate-signed release after the ad
  hoc v0.1.x builds needs one more grant. (Checked with `codesign --verify -R` on a changed build;
  not yet tested with a real grant through an update.)

## Who can sign as macontrol

A Full Disk Access grant trusts the certificate, not a build. Any binary signed with the key and
the identifier `dev.macontrol.Macontrol` gets the grant on every user's Mac that granted it (checked:
a re-signed copy of `/bin/ls` satisfies the requirement).

- **On the maintainer's Mac,** the keychain never locks, its password is in `signing.env`, and
  codesign may use the key without a prompt. So any program you run can sign as macontrol, and can
  copy the key: the keychain file and `signing.env` are both readable by anything running as you.
  Step 3 removes only the .p12 and its password, not this. A separate local certificate for dev
  builds, with the release key only in the GitHub secrets and the offline backup, would close it:
  open decision (T-0081).
- **On GitHub,** the key is in the two secrets and in a temporary keychain for one job.

## If the key leaks

A self-signed certificate cannot be revoked, and a new certificate does not remove the grants that
name the old one. Users must remove Macontrol from System Settings > Privacy & Security > Full Disk
Access themselves, so say so in the release notes and on the site. Then rotate:

```bash
security delete-keychain ~/Library/Keychains/macontrol-signing.keychain-db
/bin/rm -f ~/.config/macontrol/signing.env ~/.config/macontrol/macontrol-signing.p12 ~/.config/macontrol/macontrol-signing.p12.b64
scripts/make-signing-cert.sh
codesign -d -r- build/Macontrol.app     # after a local signed build: the new requirement
```

Put the new `designated =>` text in `RELEASE_REQUIREMENT` in `.github/workflows/release.yml` and
commit it, set both secrets again, and release. Users grant Full Disk Access once more. The same
steps apply if the certificate is lost.
