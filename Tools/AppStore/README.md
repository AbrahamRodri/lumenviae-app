# App Store Connect

`Tools/AppStore/asc.py` (or `Tools/dev asc …`) releases the app from the
command line. It shows where a release stands, bumps the version, archives
and uploads the build, writes the App Store's What's New, sends builds to
TestFlight and submits a version for review.

```bash
Tools/dev asc status       # start here
Tools/dev asc --help       # every command
```

## Rules

- **Every command that changes something is a dry run unless given
  `--confirm`.** This covers App Store Connect, the developer account's
  signing and `project.pbxproj`. A dry run prints exactly what it would do
  (each request's method, path and body, or the xcodebuild command) and
  does nothing. Read-only commands (`setup`, `status`, `versions`,
  `builds`, `groups`, `versioning`, `listing`) take no flag.
- **Submitting for review: a Claude session must ask Abraham in chat, and
  have his yes for that version, before it runs `submit --confirm`. It
  must ask every time.** A yes for one version is not a yes for the next.
  The dry run (`submit 4.1` without `--confirm`) is always fine. It shows
  what would be sent, and should be pasted into the question.
- The API key never enters the repository, a log or a terminal. The tool
  reads the key file, signs short-lived tokens (19 minutes; Apple allows
  20) and never prints the key or a token.

## One-time setup (Abraham)

1. In App Store Connect, go to **Users and Access → Integrations → App
   Store Connect API → Team Keys**. Generate a key with the **App
   Manager** role. **Admin** is needed only if Xcode must create a
   distribution certificate for cloud signing on the first archive. Note
   the **Key ID** and the **Issuer ID** shown above the list.
2. Download the key (`AuthKey_<KEYID>.p8`; Apple allows one download) and
   put it where Apple's tools look:

   ```bash
   mkdir -p ~/.appstoreconnect/private_keys
   mv ~/Downloads/AuthKey_*.p8 ~/.appstoreconnect/private_keys/
   chmod 600 ~/.appstoreconnect/private_keys/AuthKey_*.p8
   ```

3. Write `~/.appstoreconnect/config.json` (outside the repo):

   ```json
   { "key_id": "ABC123DEFG", "issuer_id": "69a6de70-xxxx-xxxx-xxxx-xxxxxxxxxxxx" }
   ```

   The environment can be used instead: `ASC_KEY_ID`, `ASC_ISSUER_ID`, and
   optionally `ASC_KEY_PATH`.
4. Check it: `Tools/dev asc setup`, then `Tools/dev asc status`.

The repository's `.gitignore` refuses `*.p8` as a guard. The key still
belongs in `~/.appstoreconnect`, never in the repository.

## Keeping the version current

`Tools/dev asc versioning` (read-only; `asc status` ends with the same
summary) compares the project with App Store Connect and the repository.
It reports:

- whether `MARKETING_VERSION` is past the version live on the store
- whether App Store Connect has that version yet
- whether `CURRENT_PROJECT_VERSION` is past the highest build uploaded
- whether CHANGELOG.md has a `## <version>` section
- whether the in-app `WhatsNewRelease` has notes for it

It ends by listing anything to do before the next upload. `--strict` makes
that list exit 1. `archive` and `upload` refuse a build number App Store
Connect already has, instead of letting Apple reject it after the upload.

**Claude sessions keep this current.** At the start of any release work,
or whenever a session changes what the next version will hold, it runs
`asc versioning` and applies what it lists. A build behind App Store
Connect is fixed with `bump --next-build --confirm`. A version already
live gets `bump --version X.Y --confirm` after asking Abraham which number
the next version should carry. A missing CHANGELOG section gets one. The
session then commits the bump with the change it belongs to.

## A release, step by step

```bash
# 0. Where things stand, and what to fix first
Tools/dev asc versioning

# 1. The version and build number (the app, widgets and watch together; shows the diff)
Tools/dev asc bump --version 4.1 --build 1            # dry run
Tools/dev asc bump --version 4.1 --build 1 --confirm
# ...commit the bump with the release's other changes

# 2. Archive and upload (Release, generic iOS device, automatic signing)
Tools/dev asc archive --confirm      # .build/archives/LumenViae-4.1-1.xcarchive
Tools/dev asc upload --confirm       # Apple processes it for some minutes
Tools/dev asc builds                 # wait for VALID

# 3. TestFlight, if wanted
Tools/dev asc groups
Tools/dev asc testflight 1 --version 4.1 --group "Friends" --notes "Try the new Chant Library." --confirm

# 4. The App Store version and its notes
Tools/dev asc create-version 4.1 --confirm
Tools/dev asc whats-new 4.1 --file notes.txt --confirm
Tools/dev asc attach-build 4.1 1 --confirm

# 5. Review: dry run, show Abraham, and only on his yes:
Tools/dev asc submit 4.1
Tools/dev asc submit 4.1 --confirm
```

`bump --next-build` takes one past the higher of the project's build
number and the highest build App Store Connect holds. Xcode's own uploads
renumber builds, so the project's number can trail far behind: the project
said 5 while App Store Connect held 61. A new upload of the same version
needs a new build number.

## The store listing and screenshots

```bash
# What the store shows for a version (read-only)
Tools/dev asc listing 4.1

# Description, keywords and promotional text: only what changed is sent
Tools/dev asc set-listing 4.1 --description-file description.txt \
    --keywords-file keywords.txt --promo-file promo.txt          # dry run, with a diff
Tools/dev asc set-listing 4.1 ... --confirm

# The screenshots: capture and frame them, then replace the set
Tools/AppStore/screenshots/capture.sh --out .build/screenshots
Tools/dev asc screenshots 4.1 --dir .build/screenshots           # dry run
Tools/dev asc screenshots 4.1 --dir .build/screenshots --confirm

# The app preview video, one language at a time (the old one goes once the new is processed)
Tools/dev asc preview 4.5 --file preview.mp4 --locale en-US            # dry run
Tools/dev asc preview 4.5 --file preview.mp4 --locale en-US --confirm

# The creative assets of iOS 27: the product page header and the search
# results asset, an image or a video each, through the App Asset Library
Tools/dev asc creative-specs                                             # read-only: sizes, groups, placement types
Tools/dev asc creative 4.5 --header header.mp4 --search search.mp4 --locale en-US            # dry run
Tools/dev asc creative 4.5 --header header.mp4 --search search.mp4 --locale en-US --confirm
```

- The limits are checked before anything is sent: description 4000
  characters, keywords 100 (comma separated, no spaces after the commas),
  promotional text 170.
- Promotional text can change at any time. The description, keywords and
  screenshots change only while the version is editable. A version
  waiting for review has to be pulled back first with `asc cancel-review
  4.1 --confirm`, and then sent again with `asc submit`, which needs
  Abraham's yes as always.
- `screenshots` takes every `.png` in the directory, in file-name order
  (`01.png`, `02.png` …), at most ten, each the size its display type
  takes (`APP_IPHONE_67`, the default: 1320x2868 or 1290x2796) and with no
  alpha channel. For each it reserves the file in the set, uploads its
  parts to the URLs Apple returns, and commits it with its MD5, then
  waits until Apple has processed every new one (`COMPLETE`) and puts
  them in order. A set holds at most ten: while the old and the new
  together fit, the old are deleted only once the new are processed;
  when they would be more than ten (5 old and 8 new), the old are deleted
  first and the set stands empty until the new are in. If an upload
  fails, the new screenshots already added are deleted again, so the set
  is the old one, or empty when the old went first; run it again.

### Making the screenshots

`Tools/AppStore/screenshots/capture.sh` makes the whole set again for a
release. It builds the Debug app on its own iPhone 17 Pro Max simulator
("LumenViae Screenshots", 6.9", so a capture is 1320x2868), sets the
status bar to 9:41 with a full battery, answers the first-run questions,
and opens each scene with the debug launch variables (`LUMEN_VIAE_TAB`,
`LUMEN_VIAE_ROUTE`, `LUMEN_VIAE_CHANT`, `LUMEN_VIAE_TODAY`; see
`AppRouter.launchRoute`), so nothing is tapped. It then frames each
capture with `frame.swift`: the navy ground, a two-line headline in EB
Garamond, a gold line under it, and the screen in an iPhone, matching the
3.0 set.

The scenes, their launch variables and their words are in `scenes.txt`,
one line each. Change a headline there and rerun with `--frame-only` to
frame the captures again without the simulator. `--only 03` does one
scene. The captures are kept in `<out>/raw/`.

## Two different What's New

- **The App Store's What's New** is the text on the App Store page,
  set with `asc whats-new`. It lives in App Store Connect.
- **The app's own What's New sheet** (`app/Views/WhatsNew/`, described in
  `docs/ai/built-first-run.md`) is shown inside the
  app after an update. It appears only for a version that
  `WhatsNewRelease.all` lists, matching `MARKETING_VERSION` exactly. Add a
  `WhatsNewRelease` in the app's code for a version that should show one.
  `asc bump` reminds you when the version changes.

Both are short, and written together from CHANGELOG.md when a version is
ready (Abraham, 24 Dec 2026, on the old ones: "plain and super wordy"):

1. Choose the three things a reader will notice most. They are the sheet's
   cards: a name, a painting and a line of 40 characters at most
   (`WhatsNewNotesTests` holds it to that).
2. For the App Store, write one headline that names the first of them, then
   at most four short lines, one thing to a line, the same names as in the
   app. `asc whats-new` prints a note when the text runs longer.
3. Everything else stays in CHANGELOG.md.

## What it uses

- Apple's App Store Connect API (`/v1/apps`, `appStoreVersions`,
  `appStoreVersionLocalizations`, `builds`, `betaGroups`,
  `betaBuildLocalizations`, `reviewSubmissions`, `reviewSubmissionItems`,
  `appScreenshotSets`, `appScreenshots`).
- `xcodebuild archive` and `xcodebuild -exportArchive` with an
  `app-store-connect` / `upload` export. Both are authenticated with the
  API key (`-authenticationKeyPath/ID/IssuerID`, `-allowProvisioningUpdates`),
  so no Apple ID password is involved. The archive and upload logs are kept
  in `.build/archives/`.
- `openssl` for the ES256 signature (its DER output is converted to the
  raw r||s that JWS needs). Otherwise only the Python standard library.
- Export compliance: the target already sets
  `ITSAppUsesNonExemptEncryption = NO`, so builds need no compliance answer.

## Tests

```bash
python3 Tools/AppStore/test_asc.py
```

The tests sign with a P-256 key made in a temporary directory and check
each signature with openssl, along with the token's header and claims
(`aud` appstoreconnect-v1, a lifetime of at most 20 minutes). They also
check the bump (every shipped target and not the tests, a dry run unless confirmed) and that
a dry run sends nothing. The listing commands run against a fake App
Store Connect: only changed fields are sent, the limits hold, and
screenshots are uploaded in file-name order, the old ones deleted after
the new ones are processed or, when the set would hold more than ten,
before, and a failed upload takes its new screenshots out again. They do not reach App Store Connect. The first
real call is `asc setup` with Abraham's key.
