# Keeping in iCloud

> Part of the AI reference. `CLAUDE.md` at the repo root says when to read each file.

Settings > A New or Second iPhone > Keep in iCloud (`CloudKeepingRows`)
keeps the reader's prayer the same on their iPhones, through files in their
own iCloud Drive. `app/Services/Keeping/`, tests in `CloudKeepingTests`.

**Off until turned on.** The Privacy Policy had promised that the journal
leaves the phone only in iCloud Backup, so nobody's is sent without their
asking. With it off, or with no iCloud, nothing is read or written and the
app is as it was.

**Never SwiftData's CloudKit.** The live store (`appApp.modelContainer`)
holds years of prayer, and opens in memory when it cannot open. It is set to
`cloudKitDatabase: .none`: left `.automatic`, the entitlement
`com.apple.developer.icloud-container-identifiers` ALONE turned mirroring on,
the models were refused and the app stood on an empty store (seen on the
simulator, 17 December 2026). Keeping needs only
`com.apple.developer.ubiquity-container-identifiers` and `icloud-services`
= `CloudDocuments`. Adding the iCloud capability in Xcode's editor may put
the other key back; `theLiveStoreHasNothingToDoWithCloudKit` fails if so.

**The files.** Container `iCloud.com.lumenviae.app`, folder `Keeping/` (not
`Documents/`, so Files never shows it). Each phone writes `<its number>.json`
and no other's, whole and coordinated, and reads the rest. `Keeping/Photos/`
holds the photos chosen for My Prayers, which never change once named.

**The rule** (`KeptRecords.swift`, pure). Everything is a record: kind, id,
when it changed, its fields or the mark that it was deleted. The union
stands; the newer change wins; a deletion is a change, so it never comes
back. Days prayed, chapters read, marks and favorites are a record each.
- What was on a phone before keeping began is `found`, not `changed`: it
  gives way to any change, and the longer-used phone's stands over a new
  one's.
- A change is dated after the one it was made to, whatever the clock says.
- A field or kind this version does not know is carried through. A new
  field needs no new `KeptFile.version`; raise that only when an older app
  must not read the file.
- A file that is missing, broken, newer or still on its way changes nothing.

**Finding changes.** No page reports its saves. The ledger
(`Application Support/Keeping/ledger.json`) holds each record and how it
last stood on the phone; looking again finds what changed or went. Nothing
is taken for deleted when the store opened in memory or is a new one, the
preferences were reset, or My Prayers' file could not be read: those are
filled again instead. Places in books, chapters and days are never deleted.

**When** (`CloudKeeper`). On coming to the front, on leaving, and when a
file arrives. Another phone's changes are taken up only while a tab's own
page stands bare (`ContentView.standsAtRest`, no sheet): the Rosary, the
readers and the editors hold what would change under them.
`.keptChangesArrived` tells a page that holds rows to read them again.

**Two phones, one thing.** A streak counts days, so one day prayed on both
is one day. Two consecrations begun for the same first day are joined.

**Not kept:** novenas (their intentions and reminders are the phone's),
which of My Intentions a prayer stands with (the list itself is kept),
daily reminders, the Angelus bell, sung sets and chants being learned, the
Rosary left off, recents and the day's reading measure.

**To keep something new:** a kind or a field in `KeptKind`, its reading and
its writing in `KeptStore`, `KeptPreferences` or `KeptMyPrayers`, a line in
the Settings row and the Privacy Policy, and a test.

**Outside the code:** the App ID needs the iCloud capability (iCloud
Documents) with the container `iCloud.com.lumenviae.app` before any device
or store build.
