# The Apple Watch app

> Part of the AI reference. `CLAUDE.md` at the repo root says when to read each file.

**Not shipped yet: the target is built by nothing and the iPhone app does
not carry it.** Xcode will not build or archive an app with a watch app in
it until the watchOS 26.2 Simulator runtime (23S303, about 3.9 GB) is on the
Mac, even for a device. Nobody has seen it run. See "To ship it" below.

`LumenViaeWatch/` (`com.lumenviae.app.watchkitapp`, watchOS 10): today's
mysteries, the Rosary left off, and the other sets (`TodayPage`); then the
Rosary on two pages side by side (`PrayPages`): the beads, moved by a tap
anywhere or the Digital Crown, and the prayer's words, which the Crown
scrolls. A light touch for each bead, a firmer one where a decade ends.
English and Spanish from the app's own catalog.

**One source.** The watch compiles the phone's own files (the target's
exceptions on the `app` folder in the project): `ScheduleService`,
`PrayerDay`, the mysteries, the prayers and `SpokenRosaryScript`, so the two
never name different mysteries or pray in another order.
`LumenViaeWatch/StandIns.swift` gives the few names those files ask for and
the watch has no use of. A shared file that starts to use a new type breaks
the watch build, not the phone's: add the stand-in. The check without the
runtime (it compiles everything but the icon):
`xcodebuild -project app.xcodeproj -target LumenViaeWatch -sdk watchos26.2 'EXCLUDED_SOURCE_FILE_NAMES=*.xcassets' CODE_SIGNING_ALLOWED=NO build`

**The rules** are in `app/Models/WatchRosary.swift`, tested by
`WatchRosaryTests`: the beads, the touches, the place (written at every
bead, kept for the prayer day), and the time (no bead counts for more than
three minutes).

**To the phone.** A finished Rosary goes by `transferUserInfo`, which waits
for the phone. `WatchLink` writes it down (`WatchInbox`), then records it
through `PrayerHistoryService.recordSession(id:…)`, once by its id, and
sends the same anonymous note a Rosary finished on the phone does
(`no_meditation` and its mysteries). It waits while the store is the empty
one in memory. The phone tells the watch its weekly schedule and whether the
opening prayers are said (`WatchChoices`).

**To ship it**
1. Install the runtime: Xcode > Settings > Components > watchOS 26.2, or
   `xcodebuild -downloadPlatform watchOS`.
2. In `project.pbxproj`, or Xcode's app target > General > Embedded Content,
   embed `LumenViaeWatch.app`: a `PBXBuildFile` for it with
   `RemoveHeadersOnCopy`; a `PBXCopyFilesBuildPhase` named "Embed Watch
   Content" on the `app` target with `dstPath =
   "$(CONTENTS_FOLDER_PATH)/Watch"` and `dstSubfolderSpec = 16`; and a
   `PBXTargetDependency` with its `PBXContainerItemProxy` on the target.
3. Run it on the simulator and a wrist: the Crown against the side-by-side
   pages, the touches, Always On, the longest mystery names in Spanish on
   the smallest watch.
4. App Store Connect wants watch screenshots, and the Privacy Policy and
   What's New a look. `Tools/dev asc bump` already keeps its version with
   the app's.
