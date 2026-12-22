# CarPlay

> Part of the AI reference. `CLAUDE.md` at the repo root says when to read each file.

**Written, and not on.** iOS shows an app on the car's screen only with
Apple's entitlement `com.apple.developer.carplay-audio`, which Abraham asks
for at [developer.apple.com/carplay](https://developer.apple.com/carplay)
(category: audio). Until it is granted the key stays out of
`Config/app.entitlements`: a build signed with it has no profile to match
and will not sign. The scene is not in the Info.plist
either (step 3 below). The code is otherwise whole.

**To turn it on**, once granted:

1. Turn CarPlay on for the App ID `com.lumenviae.app` and make its profiles
   again.
2. Add `<key>com.apple.developer.carplay-audio</key><true/>` to
   `Config/app.entitlements`.
3. Declare the car's scene. With the entitlement alone the app is not on the
   car's home screen (seen on the simulator, 21 Dec 2026): iOS reads the
   Info.plist before the app has run. Set
   `INFOPLIST_KEY_UIApplicationSceneManifest_Generation = NO` on the app
   target, both configurations, and add this to `Config/Info.plist`:

   ```xml
   <key>UIApplicationSceneManifest</key>
   <dict>
       <key>UIApplicationSupportsMultipleScenes</key>
       <true/>
       <key>UISceneConfigurations</key>
       <dict>
           <key>CPTemplateApplicationSceneSessionRoleApplication</key>
           <array>
               <dict>
                   <key>UISceneConfigurationName</key>
                   <string>CarPlay</string>
                   <key>UISceneClassName</key>
                   <string>CPTemplateApplicationScene</string>
                   <key>UISceneDelegateClassName</key>
                   <string>$(PRODUCT_MODULE_NAME).CarPlaySceneDelegate</string>
               </dict>
           </array>
       </dict>
   </dict>
   ```

4. Walk it in a real car or with a phone on a CarPlay unit, locked too, and
   open the app on the phone as well, since the manifest is the phone's too.
   Then ship. Everyone on that version sees it.

**On a simulator**: do steps 2 and 3 by hand and do not commit them, build,
then the Simulator's I/O, External Displays, CarPlay.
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
  same anonymous note. Put down inside that breath, it is counted then.

**One Rosary at a time.** `SpokenRosaryPlayer.underWay` is the one being
said, wherever it was begun. Another begun tells it to give way
(`spokenRosaryGivesWay`): one open on the phone pauses on its page, the
car's is put down with its place kept. One paused on the phone and taken up
again asks the same of the car's. A chant or a book taking the player
puts the car's down too, and leaves the audio session to it. When the car
goes, the Rosary is put down and Home offers it.

`AppDelegate` gives the scene in code too, by its role: the app may be
launched for the car alone, with the phone locked and no page drawn.
