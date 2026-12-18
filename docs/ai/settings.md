# Settings and About

> Part of the AI reference. `CLAUDE.md` at the repo root says when to read each file;
> "above" and "below" may point to a section in another one.

### Settings & About Screens

Split in two, each behind its own glyph in the home masthead, so the
informational pages are never the settings page's attic:

**`AccountView`** (`AppRoute.settings`, the home masthead's **ph-faders**) — the
app-wide toggles and choices (the readers keep their own — the Missal's
and the Office's Aa sheets, the reading goal on a book's page), set in
the Chapel's own voice: a Cinzel plate
("Settings / Choose how the app looks, sounds and reminds you."), then
outlined sections with
glyph-led kickers (`AccountSection` — no filled card surfaces, same as
the page they serve):

- **Appearance** — theme (re-themes live). An **App Icon** section follows it
  (`AppIconPickerRows`): two icons, Our Lady (the primary, the painted
  Madonna) and Nativity (`AppIconNativity`, the arch and star over the
  Nativity). The four alternates in the logo on other grounds (Marian
  Blue, Midnight, Sorrowful, Vellum) stay in the binary and are not
  offered; `appApp` puts a device left on one back to the primary at
  launch.
- **Prayer Experience** — text size (a new install starts it from the
  phone's own text size, `UserSettings.startTextSizeFromPhone`, as the introduction opens; an
  install read in before keeps its own), prayer language (English by
  default; the app's first face is the one most users read), and the
  narration voice (`NarrationVoiceRow`, the server's list; the same
  choice stands in the player's playback sheet): how every page that
  prays looks and who reads it
- **The Rosary** — two rows, since every Rosary is said aloud and the
  beads always hang (the Audio and Counting pills went with the One
  Rosary switch, Nov 2026). **Opening and Closing Prayers**, Skip | Show
  (`OpeningPrayersChoice`, `userSettings.showsOpeningPrayers`, Show by
  default, a pill over a line saying what the chosen one does,
  `RosaryChoiceSettingsRow`): whether a set read as text begins and ends
  on the pendant; said aloud, the voice says them whatever is chosen.
  Then **After the Rosary**, one row ("None chosen", or the chosen
  names) opening the prayers said after the closing prayer (For the
  Pope's intentions, Memorare, Saint Michael), never in the chaplet
- **Prayers Tab** — the Prayer Book's one choice, its **Audio**,
  Silent | Audio, the pray-along switch's own words, in the same row and
  pill (`PrayerBookAudio`), which sets `PrayerBookStore.praysAloud`. It is kept apart from the
  Rosary's Audio on purpose: the Rosary's choice decides whether the
  voice leads every prayer or reads the meditation alone, the book's
  whether it speaks at all. Until the reader chooses, the pill shows
  Silent, as the book is. Drawing the row chooses nothing; a tap on
  either segment does, the lit one too
- **Devotion** — Daily Prayers (→ `RuleEditorSheet`; hidden while the
  Chapel is archived), Prayer Record, Journal,
  Daily Mysteries (Traditional | Modern → `MysteryScheduleSheet`, the row
  under Daily Prayers), Daily Reminders (toggle, time, sound), The Angelus Bell, What Brings
  You to the Rosary (decides the reminder copy pool)
- **A New or Second iPhone** — Keep in iCloud (`CloudKeepingRows`,
  `icloud.md`): off until turned on, with a line on where it all is
- **Offline** — download every meditation set and audio file

**`AboutView`** (`AppRoute.about`, the home masthead's **ph-info**) — the app's
colophon: the wordmark as masthead, then About Lumen Viae, Sources &
Credits (`SourcesCreditsSheet`: every painting in the order the Rosary
prays them, then the texts, recordings and type, each with its maker,
edition and licence, read from `Data/SourcesAndCredits.swift`, which
`Tools/ContentSourcing/build_credits.py` GENERATES from `sources.py` —
edit the record there and rerun, never the Swift), Privacy
Policy, Help & Support, Send Feedback, and the footer (version, "For
the greater glory of God", the Ad Majorem Dei Gloriam in English). **App Introduction** — which re-runs onboarding —
stands above Privacy Policy behind `#if DEBUG`: it is for development,
since a reader has seen the introduction and needs no door back to it.
It runs in a **`fullScreenCover`**, never a sheet; onboarding is the
app's first face, and a sheet's inset top, rounded rim and drag-away
made the re-run a panel over the settings instead of the screen a new
reader meets. The sheets
it presents still live in AccountView.swift (the feedback form in FeedbackView.swift) alongside the shared row
components (`ActionRow`, `ToggleRow`, `AccountFooter`…).
