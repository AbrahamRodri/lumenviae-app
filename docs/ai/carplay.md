# CarPlay

> Part of the AI reference. `CLAUDE.md` at the repo root says when to read each file.

**Written, and not on.** iOS shows an app on the car's screen only with
Apple's entitlement `com.apple.developer.carplay-audio`, which Abraham asks
for at [developer.apple.com/carplay](https://developer.apple.com/carplay)
(category: audio). Until it is granted the key stays out of
`Config/app.entitlements`: a build signed with it has no profile to match
and will not sign. Nothing else keeps the code from running.

**To turn it on**, once granted: turn CarPlay on for the App ID
`com.lumenviae.app`, make its profiles again, add
`<key>com.apple.developer.carplay-audio</key><true/>` to
`Config/app.entitlements`, walk it in a real car or with a phone on a
CarPlay unit, locked too, then ship. Everyone on that version sees it.

**On a simulator**: add the key by hand and do not commit it, build, then
the Simulator's I/O, External Displays, CarPlay.
`xcrun simctl io <udid> screenshot --display=external` takes its picture.

**What is there** (`app/CarPlay`), all heard and never read:

- `CarPlaySceneDelegate` draws it. **Rosary**: Continue the Rosary when one
  was left off today or is under way, today's mysteries in the three forms
  (With Meditations, the Scriptural Rosary, No Meditation), then the other
  sets, each opening the same three. **Chant**: tonight's song to Mary,
  Favourites, Played lately, Sets of chants, All chants. Then the system's
  Now Playing; its arrows move a mystery, as the Lock Screen's do.
- `CarMenu` is what the lists hold, as values the tests read. A car may show
  as few as twelve rows, and a template may stand five deep.
- `CarRosary` holds the Rosary's model, since the player holds its host
  weakly and no page does. It keeps the place at every bead, and counts the
  Rosary a breath after the last Amen, as the phone's pages do (Abraham, 17
  Nov 2026: "it should just finish"): the prayer record, the widgets, the
  same anonymous note.

**One Rosary at a time.** `SpokenRosaryPlayer.underWay` is the one being
said, wherever it was begun. Another begun tells it to give way
(`spokenRosaryGivesWay`): one open on the phone pauses on its page, the
car's is put down with its place kept. A chant or a book taking the player
puts the car's down too, and leaves the audio session to it. When the car
goes, the Rosary is put down and Home offers it.

The scene is given in code (`AppDelegate`, by the scene's role), not in the
Info.plist: the app may be launched for the car alone, with the phone locked
and no page drawn.
