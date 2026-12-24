# The Rosary: schedule, prayer day, mysteries, kinds of meditation

> Part of the AI reference. `CLAUDE.md` at the repo root says when to read each file;
> "above" and "below" may point to a section in another one.

## The Rosary Structure

### Mystery Types & Schedule

**The two schedules** (Settings → The Rosary → Daily Mysteries; Traditional unless chosen):

| Day | Traditional (default) | Modern (RVM 38, 2002) |
|-----|-----------------------|-----------------------|
| Sunday | By season — Joyful in Advent, Sorrowful in Lent, Glorious otherwise | The same |
| Monday | Joyful | Joyful |
| Tuesday | Sorrowful | Sorrowful |
| Wednesday | Glorious | Glorious |
| Thursday | Joyful | **Luminous** |
| Friday | Sorrowful | Sorrowful |
| Saturday | Glorious | **Joyful** |

> **Note:** Traditional is the pre-2002 schedule and the default; no install's day changes unless its user chooses Modern. The home grid shows the sets the week prays (`ScheduleService.weekCategories`, derived from the weekday rule, in the week's order from Monday) and then the Seven Sorrows: on Traditional that is the 2×2 of Joyful, Sorrowful, Glorious and the Sorrows, as it always was; on Modern the Luminous stand after the Glorious, the week's four Rosaries form the square, and the Seven Sorrows, a chaplet rather than one of the week's sets, span the row beneath them (an odd count gives its last card the whole row, never a half-width card beside an empty cell). `HomeViewModel.allCategories` is read fresh like `todaysCategory`, so the grid follows a change of schedule the moment Settings is left. The Luminous Mysteries are always available from the grid's VIEW ALL page or from Explore. **Modern keeps the seasonal Sunday:** RVM 38 gives Sunday to the Glorious but leaves room for the liturgical season, and with the custom kept the two schedules differ only on Thursday and Saturday, which is how the sheet describes them. The choice is `UserSettings.mysteryScheduleRaw` (`MysterySchedule`, raw values `traditional`/`modern`), read by `ScheduleService.category(for:)` as a default argument, so every surface that names or opens "today's mysteries" follows it without passing it along. **It is a per-user client preference:** the server's `LiturgicalCalendar` and the web copy keep the traditional schedule and are not changed by it. A debug build can be launched on another day with `SIMCTL_CHILD_LUMEN_VIAE_TODAY=2026-10-01` (`ScheduleService.today`).
>
> `ScheduleService` computes the seasons on device (Easter by Meeus/Jones/Butcher; Lent = Ash Wednesday up to Easter; Advent = the Sunday on or after Nov 27 through Dec 24) and its **Traditional** schedule is kept **identical to the server's `LumenViae.LiturgicalCalendar`** — Christmastide and Eastertide deliberately count as "ordinary" for this rule on both sides. Change the two together, along with the site copy (the web app's home, dashboard and category pages). The day names the app shows (`MysteryCategory.daysPrayed`, and `Mystery.daysPrayed`, which reads it) are computed from the rule by `ScheduleService.daysPrayed`, so they follow whichever schedule is chosen; `MysteryData` no longer carries them. The server's `mysteries.days_prayed` column is not decoded by the app, and as of Sept 2026 it (and `priv/repo/seeds.exs`) still carries older, non-traditional days — fix it there before anything shows it.
>
> `ScheduleService` also gives Septuagesima, Pentecost and Trinity Sunday (`septuagesima(year:)`, `pentecost(year:)`, `trinitySunday(year:)`), which the Chant Library's wheel cuts its six seasons at (`ChantYear`: Advent, Christmas to Septuagesima, Lent, Easter, Pentecost's octave, after Pentecost). **Those six are for display only** and decide nothing about which mysteries are prayed: that stays `season(for:)`'s Advent, Lent and ordinary, as the server reckons them.

### The Prayer Day

**Everything prayed is counted on one day, and it turns at four in the
morning, not at midnight** (`Models/PrayerDay.swift`, built on
`PrayerBook.dayBeginsAtHour`, the one constant). Night Prayers and a
late Rosary belong to the evening they close: said at half past twelve,
both count for the day before, and the day that follows still asks for
its own. The Rosary's history had turned at midnight and the Prayer
Book's offered at four, so a Rosary and Night Prayers said together
after midnight landed on two days, and the Chapel showed one offered
and the other not.

The prayer day decides the history and the streak
(`PrayerHistoryService`: `sessions(on:)` is the prayer day an instant
falls in, `sessions(onPrayerDay:)` a day by its date), the Prayer
Record's calendar, week row and TODAY, the Chapel's Today tile, focus
and flame ("Prayed today", the week's ring), `StreakWidget`, milestones,
the Pray button's Continue (`InProgressPrayer.isContinued`), and the
Prayer Book's offered (`PrayerBookStore`). A prayer day is named by its
calendar date's midnight — 12:30 AM on a Wednesday is Tuesday's, named
Tuesday 00:00 — so it drops into a calendar grid and a `Set<Date>`;
`PrayerDay.interval(of:)` runs from four to four, 23 hours when the
clocks spring forward within it and 25 when they fall back, and the turn
is read off the wall clock, so both changes leave it at four. Sessions
are stored with the moment they ended, as they always were, and counted
into days on read: nothing stored changes, and past history is recounted
by the rule. `PrayerDayClock` holds today's prayer day as
`CanonicalClock` holds the hour — asleep to the next turn, refreshed on
foreground — and the Chapel and the Prayer Record read it, so they roll
over at four while they are open; home's hour row already redraws at
four on `PrayerBookHourSchedule`.

**What the Church's calendar decides stays on the calendar day:** which
mysteries are today's (so a Rosary begun at 12:30 AM on a Wednesday
prays Wednesday's mysteries and counts for Tuesday), the Missal's and
the Office's dates, the liturgical seasons and feasts (the Chapel's day
strip, which at 1 AM names the new day's feast over a Chapel still
counting the evening's prayers), the consecration's day numbering, the
journal's TODAY, and the day's reading measure (`ReadingDayMeter`),
which is reading rather than prayer. The Rosary's resume and the guided
Rosary's kept place expire after 24 hours, not at a day's turn, and are
unchanged.

### The Mysteries of Each Set

These are the app's own names (`Data/MysteryData.swift`). The server's
`mysteries.name` words five of them differently — The Coronation of Mary,
The Baptism of Jesus, and the fourth to seventh Sorrows (Mary Meets Jesus
on the Way to Calvary · Jesus Dies on the Cross · Mary Receives the Dead
Body of Jesus in Her Arms · Jesus is Placed in the Tomb) — and a CSV import
must match the **server's** names exactly. The console keeps the app's
name beside its own, and the app takes a change to it from
`GET /api/v2/rosary-content`.

**Joyful Mysteries:**
1. The Annunciation
2. The Visitation
3. The Nativity
4. The Presentation
5. The Finding in the Temple

**Sorrowful Mysteries:**
1. The Agony in the Garden
2. The Scourging at the Pillar
3. The Crowning with Thorns
4. The Carrying of the Cross
5. The Crucifixion

**Glorious Mysteries:**
1. The Resurrection
2. The Ascension
3. The Descent of the Holy Spirit
4. The Assumption
5. The Coronation

**Luminous Mysteries** *(Available, not in default rotation):*
1. The Baptism in the Jordan
2. The Wedding at Cana
3. The Proclamation of the Kingdom
4. The Transfiguration
5. The Institution of the Eucharist

**Seven Sorrows of Mary** (Special devotion):
1. The Prophecy of Simeon
2. The Flight into Egypt
3. The Loss of Jesus in the Temple
4. Mary Meets Jesus Carrying the Cross
5. The Crucifixion
6. Jesus Taken Down from the Cross
7. The Burial of Jesus

### Kinds of Meditation

There is no "type" field and no default kind. A meditation set is a
server-authored set of five (seven for the Sorrows) carrying `labels`
from the web app's vocabulary (`LumenViae.Rosary.Labels`): Considerations
(shown as **Reflections**), Contemplative (shown as **Inside the
Scene**, the title onboarding's Kinds of Meditation gives it), Saints,
Scriptural (shown as **Gospel**), Intentions —
see Content Requirements below. As of Sept 2026 the Saints sets are
Liguori, Ignatius, Chrysostom, Newman, Augustine and Aquinas, beside
Sheen, Emmerich, Agreda, Faber and Guéranger. **No
set carries Intentions**: the backend's curation guide
(`docs/MEDITATION_CURATION_GUIDE.md`) admits only verbatim text from
public-domain editions, so originally written vocation sets ("As a
Father", "In Times of Suffering") are not planned — don't build UI that
waits for them. The quick act's "today's Rosary" picks one of the day's
sets at random.

The Rosary is **one prayer in three forms**, chosen on each mysteries'
page: with a meditation set, as **the Scriptural Rosary** — a verse for
every Hail Mary, no meditation — or as **the Audio Rosary**, every
prayer said aloud with no readings between (it was the Rosary Aloud,
then the Holy Rosary, which a newcomer could not tell from the Rosary,
then the Rosary Said Aloud, whose "said aloud" a regular reader found
confusing (Oct 2026); the mysteries' page lists it under OTHER WAYS TO PRAY
as **No Meditation** · "Every prayer said aloud, nothing read between",
since every Rosary is now said aloud and this one only leaves the
meditation out — Abraham, 5 Nov 2026: "audio rosary should just be say
no meditation on the select screen"). Every page reads its name from
`ScripturalRosaryViewModel.displayName` (`holyRosaryName`). The forms are
`RosaryForm` (`Models/RosaryForm.swift`); the Scriptural Rosary is not a
kind of meditation, and the filter's "Scriptural" label reads as
**Gospel** so that one thing on the page is called Scriptural. The app
once looked as though it held four Rosaries — Pray with a Meditation, the
Scriptural Rosary, the Rosary Aloud, and an "Every prayer aloud" switch
that quietly made a fourth of the first — each with its own door in a
different place.
