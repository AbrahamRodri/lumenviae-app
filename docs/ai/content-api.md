# Content requirements and API endpoints

> Part of the AI reference. `CLAUDE.md` at the repo root says when to read each file;
> "above" and "below" may point to a section in another one.

## Content Requirements

> **Note:** Meditation sets and their narration are managed in the web app and served by the API; everything under "Bundled in the app" above ships in the app. The Prayer Book's words and the chant library are the server's, with a starting copy in the app, the chants' recordings and scores are fetched to the phone, and the server's changes to the paintings and the mysteries are laid over the app's own (`docs/ai/technical-notes.md`).

### Meditation Content Structure (from API)
- **Sets:** five meditations each (seven for the Seven Sorrows), in all
  five categories. As of Sept 2026 there are 23: Joyful 6, Sorrowful 5,
  Glorious 5, Luminous 4, Seven Sorrows 3.
- **Labels (live in API):** Each meditation set carries a `labels: [String]` array. The controlled vocabulary lives in the web app (`LumenViae.Rosary.Labels`) and is currently Intentions, Saints, Scriptural, Contemplative, Considerations. The iOS picker builds its multi-select filter chips from these and groups unfiltered browsing by each set's *first* label, so order labels primary-first. If a set arrives without `labels`, the picker gracefully falls back to a flat list. Favorites are on-device (not API).
- **Label wording is a display concern:** filtering and grouping match the raw API string, but the picker renders labels through `MeditationLabel.displayName` (`Models/MeditationSet.swift`). "Considerations" currently shows as **Reflections**, "Contemplative" as **Inside the Scene** (the bare adjective could not be told from Reflections), and "Scriptural" as **Gospel**, so that one thing on a mysteries' page is called Scriptural: the Scriptural Rosary above the sets. Rename in that map, not in the database; Explore's search matches both words.

### API Endpoints (as implemented in `APIService`)
```
GET /mysteries[?category=]              # Implemented but unused — the mysteries come from /v2/rosary-content
GET /meditation-sets?category=:category # [MeditationSetSummary] for a category
GET /meditation-sets/:id                # Full MeditationSet with meditations + audio_expires_at
GET /meditations/:id/audio[?voice=]     # Freshly signed narration URL + voice + expires_at
GET /voices                             # [NarrationVoice], default first
GET /rosary/audio[?voice=][&include=]   # Recorded prayers: the spoken Rosary's (prayers, announcements, verses), the Prayer Book's (include=book) and the Consecration's readings (include=consecration)
POST /completions                       # a finished Rosary: { meditation_set_id } or { form, category }, with prayed_aloud, app_version
POST /v2/events                         # JSON:API; one more of another devotion today: { event, app_version }
GET /v2/prayer-book                     # JSON:API; bare: version, updated_at; ?fields[prayer_book]=…,prayers,chapters
GET /v2/chant-library                   # JSON:API; bare: version, updated_at; ?fields[chant_library]=…,groups,chants
GET /v2/paintings                       # JSON:API; bare: version, updated_at; ?fields[painting_library]=…,paintings,assignments
GET /v2/rosary-content                  # JSON:API; bare: version, updated_at; ?fields[rosary_content]=…,mysteries
```
**What the app reports, whole** (`Models/PrayerReport.swift`, sent by
`Services/PrayerReporter.swift`). Two writes, each sent once as it happens,
fire and forget: nothing waits on one, and one that fails is dropped, never
retried or kept for later.

*A finished Rosary*, `POST /completions`, for every Rosary, at its AMEN:

| Prayed | Sent beside `prayed_aloud` and `app_version` |
|---|---|
| A server set's | `meditation_set_id` |
| The Scriptural Rosary | `form: scriptural`, `category` |
| The Audio Rosary (a novena day's too) | `form: no_meditation`, `category` |
| The Guided Rosary | `form: guided`, `category`; never aloud |
| The Seven Sorrows, any way without a server set | `form: seven_sorrows`, `category: seven_sorrows` |
| One of the app's own sets (a negative id) | `form: meditation_set`, `category`. **The server refuses this today** (400: that form needs a set), so it is not counted until the server takes one without |

`prayed_aloud` is true unless the Rosary was read as text (a set with no
recording, or a voice that could not begin). The server stores it with the
time, a city/region/country looked up from the request's IP through a
third-party service, and the IP truncated to /24.

*Another devotion*, `POST /v2/events`, which says that one was and never
which; the server adds one to the day's count for the platform and the
version, and keeps no time, place or address:

| `DevotionEvent` | Sent when |
|---|---|
| `prayer_book_order_prayed` | an order's last Amen (`PrayAlongView.finish`) |
| `prayer_book_prayer_prayed` | the Amen of a prayer opened alone, not each prayer of an order |
| `novena_day_prayed` | the AMEN of a novena day's Rosary, beside the Rosary's own |
| `consecration_day_completed` | a day completed the first time, not a reflection saved again |
| `chant_played` | a chant begins to sound: chosen, or come to in a set; the same chant again and again in a set is one |
| `missal_day_opened` | a day's Mass is on the page, once a day a visit |
| `office_hour_opened` | an hour's text is on the page, once an hour a visit |
| `reading_chapter_finished` | a chapter read to its end the first time (Spiritual Reading, True Devotion) |

**Beside the reports, while a Rosary is prayed together live**
(`TogetherConnection`, the API's `docs/PRAY_TOGETHER.md`): the host's
mysteries, form, voice, speed and closing prayers, and the prayer it has
reached. The server passes them on from memory and keeps nothing.

**Never reported:** the reader's own prayers and playlists (My Prayers), the
journal, the streak, places in books.

**Tests are not counted.** A debug, simulator, TestFlight or App Review
build sends `x-lumenviae-test: 1` with both (`AppBuild.isTest`), which the
server answers and does not count, and the unit tests' host sends nothing.
An App Store build must never send the header: its prayers would go
uncounted and nothing would say so.

No account, device or install identifier goes with either (the backend's
`docs/COMPLETION_ANALYTICS.md`). The privacy manifest
(`PrivacyInfo.xcprivacy`: Product Interaction and Coarse Location, not
linked, not tracking, for Analytics) and the in-app Privacy Policy
(`PrivacyPolicySheet` in `Views/Account/AccountView.swift`, "What Reaches
Us") say so, and App Store Connect's App Privacy answers must match them —
keep the three in step with any change to what is sent.
The spoken Rosary (`SimpleRosary.praysAloud`: every Rosary, but for a set
with no recording) says every prayer aloud and moves the beads with the
voice, in both players. `SpokenRosaryScript` (Models/SpokenRosary)
builds the script, pure; `SpokenRosaryPlayer` walks it and takes track
navigation while it runs, so the screens' own narration loading stands
aside; `RosaryAudioPack` saves each voice's clips under
OfflineContent/rosary/<voice>/ by the server's hashed file names, so a
reworded prayer is a new file and the pack prays offline once fetched.
The words must stay the server's: the prayer text in `RosaryPrayers` is
copied in `LumenViae.Rosary.PrayerAudio`, and the verses reach the server
as `Tools/ScripturalRosary/scriptural_rosary.json` - change both together.
The manifest's clips may carry timed `lines` (`TimedLine`), decoded
leniently so a malformed list leaves the clip untimed rather than failing
the manifest; a meditation's timings come from
`POST /api/v2/meditations/audio`, fetched beside the voice and handed to
the player (`refreshMeditationTimings`). While the opening and closing
prayers are said, the mystery's painting steps back under a deeper veil
(`OneRosaryPendantVeil`) and the pendant is drawn at the rail's head;
`PendantPlace` on each script segment says where on it the voice is, and
the Lock Screen shows the cross, rendered once. After the last Amen the
Rosary ends on the closing prayers, AMEN beckoning, and goes to its
completion screen by itself a breath later. While the voice says
the opening prayers, or waits on its recordings, it holds the hand
(`voiceHoldsHand`): only Back and Next, the pill and the Lock Screen move
the Rosary. On arrival PRAY is the word to begin, and the voice begins.
The script's order is the server's (`PrayerAudio.script/3`), and the
recorded prayer ids are twelve: the Rosary's eight plus
`act_of_contrition`, `sorrows_closing_prayer`, `memorare` and
`st_michael_prayer`. The Seven Sorrows are the Servite chaplet: Sign of
the Cross and Act of Contrition; per sorrow the announcement ("The First
Sorrow of Mary: The Prophecy of Simeon"), meditation or verses, Our
Father, seven Hail Marys and a Glory Be with no Fatima Prayer (the rail's
Glory Be bead and the words say so on screen too); then three
Hail Marys "in honor of her tears", `sorrows_closing_prayer` and the Sign
of the Cross. The four Rosaries may add `RosaryClosingExtra`s after
`rosary_closing_prayer`, off by default and chosen in Settings (After the
Rosary) or in a Rosary's own page's Voice & speed sheet
(`UserSettings.prayForHolyFather`, `prayMemorare`,
`praySaintMichael`), always said in this order: for the Pope's
intentions (Our Father, Hail Mary, Glory Be, captioned "For the Pope's
intentions"; the switch's line says what the intentions are, and the
Memorare's quotes its first words), Memorare,
Saint Michael; never in the chaplet. `OfflineContentService.downloadAll`
also fills the pack for the chosen voice (`SpokenRosaryScript.everyClip()`),
best-effort, so the first spoken Rosary prays offline. The pack reuses its
saved manifest while the links have more than five minutes to live and
refetches before downloading once they do not; offline it says what is on
disk, and with nothing saved in the chosen voice it says the Rosary in a
voice it has (the default first) rather than not at all, as a meditation
saved in another voice plays before silence. A meditation that will not
load is given the silent player's two fallbacks before it is passed over
(`SpokenRosaryHost.spokenMeditationFallbackURL`): a fresh link, then a copy
saved in another voice. A recording broken off by an interruption is taken
back on its next play - to its first word when it is under a minute (a
prayer, a verse), five seconds otherwise - and resume after an interruption
reads whether playback is wanted now, so a recording heard to its end never
comes back. While the spoken Rosary owns track navigation it also takes
Lock Screen and headphone play and pause, and headphones pulled out
(`setTrackNavigation(onTransport:)`), and a stream that fails part-way is
passed over (`onFail`). A move of the hand, a prayer step or a Lock Screen
arrow while the voice goes on is said once, for the place it came to
(`SpokenRosaryPlayer.sayCurrentSoon`), and counts as the Rosary going on
from that moment, so a pause right after it holds; the recording it
replaces, still sounding while the next is found, is never taken as the
new prayer's end. Walked back across a decade's end - two moves in one
turn - the Glory Be was once cut off after a breath, and a meditation
stepped onto while its link was fetched was cut off two seconds in, when
the announcement before it ended. Resume keeps the script step (`SpokenStep` on `InProgressPrayer`,
kept current through `SpokenRosaryHost.spokenRosaryReached`), used only if
the rebuilt script still has that prayer at that place, and only while
the hand still stands on the mystery and bead the snapshot was saved at:
taken up after the hand had moved on, the voice would carry it back there. Completions post
`prayed_aloud` (`POST /completions`).
A debug build takes `LUMEN_VIAE_API_BASE_URL` to try an undeployed server;
it redirects `APIService` only, since `OfficeAPIService` hard-codes
production.
Meditation audio arrives as `narrations` (one per voice) plus the legacy
`audio_url` on each meditation; the prayer flow asks `/meditations/:id/audio`
for a fresh one only once the set's have expired or a load has failed. Errors come in one envelope,
`{ "error": { "code", "message", "details"? } }` — `APIService.send` decides on
the status code and carries `code` on `APIError.serverError`. There is no
journal endpoint and none is planned — journal entries are local.
