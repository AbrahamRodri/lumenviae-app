# The Apple Watch app

> Part of the AI reference. `CLAUDE.md` at the repo root says when to read each file.

**Ships inside the iPhone app from 4.6** ("Embed Watch Content" on the
`app` target). Xcode will not build or archive the iPhone app without the
watchOS 26.2 Simulator runtime (23S303, 3.9 GB) on the Mac, even for a
device: `xcodebuild -downloadPlatform watchOS -architectureVariant arm64`
(asked for by `-buildVersion`, Apple answers that it is not available).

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
the watch build, not the phone's: add the stand-in. To build the watch app alone:
the `LumenViaeWatch` scheme.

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

**Seen on the simulator** (17 Dec 2026, 46 mm in English, 40 mm in
Spanish): beginning, both pages, the beads of a decade, the last Amen, the
place kept after the app is closed, the iPhone's settings arriving, and the
iPhone counting a note once. The simulator cannot carry `transferUserInfo`
(Apple's own warning), so a finished Rosary crossing to the iPhone, the
Crown, the touches and Always On want a real watch.

**Pictures for App Store Connect**: 416 by 496, no transparency, sent with
`Tools/dev asc screenshots --display-type APP_WATCH_SERIES_10`.
`Tools/dev asc bump` keeps its version with the app's.
