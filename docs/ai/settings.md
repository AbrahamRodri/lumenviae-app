# Settings and About

> Part of the AI reference. `CLAUDE.md` at the repo root says when to read each file;
> "above" and "below" may point to a section in another one.

### Settings

One gear on Home (`ph-gear-six`) opens everything the app has to say or
ask about itself. Settings had been one long page of nine sections, each
row with a line of explanation, beside a second glyph for About; Abraham,
24 Dec 2026: "remove clutter", "especially the icons they are some are
custom and weird keep standards where possible", and he chose "C. Your
prayer first" and "One gear".

**`AccountView`** (`AppRoute.settings`) fits one screen: the Prayer Record
and the Journal as two paintings, then a door to each short page, with
what is chosen there only where it is worth knowing at a glance (the
reminder's time, the app's language).

**The pages** (`AppRoute.settingsPage(SettingsDoor)`, drawn by
`SettingsDoorPage`; in `SettingsPages.swift` unless named):

- **Appearance** (`appearance`): the three themes as small pages in their
  own colours, text size with a line of the Hail Mary at that size, and
  the app icon (`AppIconPickerRows`: Our Lady, the primary, and Nativity,
  `AppIconNativity`; the four other alternates stay in the binary
  unoffered, and `appApp` puts a device left on one back at launch). A new
  install starts its text size from the phone's
  (`UserSettings.startTextSizeFromPhone`).
- **Voice & Music** (`sound`): the narration voice (the server's list; the
  player's Voice sheet sets the same), the music under the Rosary, and
  Say Prayers Aloud, whether the Prayers tab speaks at all
  (`PrayerBookStore.chooseAloud`, off until chosen, the pray-along page's
  Silent | Audio).
- **The Rosary** (`rosary`): Daily Mysteries (Traditional, Modern),
  Opening and Closing Prayers (`showsOpeningPrayers`: a set read as text
  begins and ends on the pendant; said aloud, the voice says them whatever
  is chosen), and After the Rosary's three prayers (`RosaryClosingExtra`,
  never in the chaplet). Daily Prayers stands here only if the Chapel
  comes back.
- **Reminders** (`reminders`): the daily reminder with its time and sound,
  What Brings You to the Rosary (which words the reminders, and stands
  whether they are on or off), Routine Reminders (the one switch over the
  routine's own, `RoutineStore.remindersEnabled`), the Angelus bell, and, only while the phone
  refuses them, the row that opens the iPhone's Settings.
- **Language** (`language`): the app's (the iPhone's own page for it; in
  Spanish the AI and beta notice always stands beneath) and the prayers'.
- **iCloud & Offline** (`keeping`): Keep in iCloud (`CloudKeepingRows`,
  `icloud.md`) and Save for Offline (`OfflineContentRows`).
- **Help & About** (`AppRoute.about`, `AboutView`): the logo's mark, one
  sentence, Help, Send Feedback, What's New, Privacy Policy, Sources & Credits, the
  version. **App Introduction**, which runs onboarding again, stands there
  behind `#if DEBUG`, in a `fullScreenCover` and never a sheet, since it is
  the app's first face.
  - **Help** (`help`, `HelpPage`): the questions folded, one open at a
    time. Their answers name buttons and settings, so change them with the
    app's words.
  - **What's New** (`whatsNew`, `WhatsNewPage`): every version's notes, by
    painting and name, each a door (`built-first-run.md`).
  - **Privacy Policy** (`privacy`, `PrivacyPolicyPage`).
  - **Sources & Credits** (`credits`, `SourcesCreditsPage`): Paintings,
    Texts or Licenses; a row says what a thing is and who made it and
    unfolds to where it is from and its terms. Read from
    `Data/SourcesAndCredits.swift`, which
    `Tools/ContentSourcing/build_credits.py` GENERATES from `sources.py`:
    edit the record there and rerun, never the Swift.
  - **Send Feedback** is a sheet (`FeedbackView.swift`).

**How the pages are set** (`SettingsKit.swift`): `SettingsPage` (Back in
the bar, the title in Cinzel, no line under it), `SettingsGroup` (a filled
card, `SettingsRule` between rows), and the rows `SettingsDoorRow`,
`SettingsToggleRow`, `SettingsChoiceRow`, `SettingsActRow`,
`SettingsFoldRow`. A row is one line: its name and what is chosen. A
`SettingsNote` stands under a group only for what its rows cannot say.
Glyphs stand on the doors alone, and are the ones other apps use, all
Phosphor but the voice's (`lv-voice`; Abraham: "the voice one is fine").

Debug builds open a page with `LUMEN_VIAE_ROUTE=settings:<page>`.
