//
//  ChantLibraryTests.swift
//  Lumen Viae Tests
//
//  The Chant Library's ways in: every chant has a kind, every id the
//  curation names is a chant the app carries, the year is cut into
//  seasons with no gap and no overlap, the feasts fall on their days,
//  an occasion unrolls to the chants it sings, the lines a chant may
//  carry gate what steps by the line, the search folds accents and
//  ligatures, and the reader's shelf keeps what they put on it.
//

import Foundation
import Testing
@testable import app

@MainActor
struct ChantLibraryTests {

    private let calendar = Calendar.current

    private func day(_ year: Int, _ month: Int, _ day: Int, hour: Int = 12) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: day, hour: hour))!
    }

    // MARK: - The curation

    @Test func everyChantHasAKind() {
        for chant in ChantCatalog.all {
            #expect(ChantLibraryData.forms[chant.id] != nil, "\(chant.id) has no kind")
        }
        #expect(Set(ChantLibraryData.forms.keys).isSubset(of: Set(ChantCatalog.all.map(\.id))))
        let counted = ChantForm.allCases.reduce(0) { $0 + $1.chants.count }
        #expect(counted == ChantCatalog.all.count)
    }

    @Test func theKindsAreTheBoardsCounts() {
        #expect(ChantForm.shortChant.chants.count == 30)
        #expect(ChantForm.hymn.chants.count == 36)
        #expect(ChantForm.sequence.chants.count == 7)
        #expect(ChantForm.litany.chants.count == 5)
        #expect(ChantForm.psalm.chants.count == 5)
        #expect(ChantForm.everydayPrayer.chants.count == 21)
    }

    @Test func theLengthsAreTheBoardsCounts() {
        #expect(ChantLength.underAMinute.chants.count == 20)
        #expect(ChantLength.aFewMinutes.chants.count == 76)
        #expect(ChantLength.aLongWhile.chants.count == 8)
    }

    @Test func everyIdTheCurationNamesIsAChant() {
        var named: [String] = []
        named += ChantLibraryData.seasonChants.values.flatMap { $0 }
        named += ChantLibraryData.seasonSignatures.values
        named += ChantLibraryData.feasts.map(\.chantID)
        named += ChantLibraryData.weekdays.flatMap(\.chantIDs)
        named += ChantLibraryData.months.flatMap(\.chantIDs)
        named += ChantLibraryData.learningPaths.flatMap(\.chantIDs)
        named += Array(ChantLibraryData.paintings.keys)
        for block in ChantLibraryData.occasions.flatMap(\.blocks) {
            for step in block.steps {
                if case .chant(let id) = step.chant { named.append(id) }
            }
        }
        for id in named {
            #expect(ChantCatalog.chant(id) != nil, "\(id) is not in the catalog")
        }
        for month in ChantLibraryData.months {
            if let occasion = month.occasionID { #expect(ChantOccasion.occasion(occasion) != nil, "\(occasion)") }
            if let feast = month.feastID { #expect(ChantFeast.feast(feast) != nil, "\(feast)") }
        }
        #expect(Set(ChantLibraryData.weekdays.map(\.weekday)) == Set(1...7))
    }

    @Test func everyChantHasAPaintingInTheApp() {
        for chant in ChantCatalog.all {
            let name = ChantCatalog.painting(for: chant)
            #expect(ImageCacheService.shared.image(named: name) != nil, "\(chant.id): \(name)")
        }
        for occasion in ChantLibraryData.occasions {
            #expect(ImageCacheService.shared.image(named: occasion.painting) != nil, "\(occasion.id)")
        }
        // A painting asked for by subject draws its stand-in until its
        // imageset arrives, and never a blank
        var subjects = Array(ChantLibraryData.subjectPaintings.keys)
        subjects += ChantLibraryData.weekdays.map(\.painting)
        subjects += ChantSeason.allCases.map(\.painting)
        subjects += ChantLibraryData.feasts.compactMap(\.painting)
        for subject in subjects {
            let name = ChantCatalog.painting(subject: subject)
            #expect(ImageCacheService.shared.image(named: name) != nil, "\(subject) falls back to \(name)")
        }
    }

    @Test func everyWorkOfTonightHasItsLine() {
        for antiphon in MarianAntiphon.allCases {
            guard let chant = ChantCatalog.chants(forPrayer: antiphon.prayerID).first else { continue }
            #expect(ChantLibraryData.tonightLines[chant.workKey] != nil, "\(chant.workKey)")
        }
    }

    // MARK: - The year

    @Test func theSeasonsCutTheYearWithNoGap() {
        for year in [2025, 2026, 2027, 2031] {
            let church = ChantYear(containing: day(year, 6, 1))
            #expect(church.seasons.first?.start == church.start)
            #expect(church.seasons.last?.end == church.end)
            for (a, b) in zip(church.seasons, church.seasons.dropFirst()) {
                #expect(a.end == b.start, "\(year): \(a.value) ends where \(b.value) begins")
                #expect(a.start < a.end, "\(year): \(a.value) is empty")
            }
            #expect(church.antiphons.first?.start == church.start)
            #expect(church.antiphons.last?.end == church.end)
        }
    }

    @Test func theSeasonsFallWhereTheCalendarPutsThem() {
        #expect(ChantYear(containing: day(2026, 10, 1)).season(on: day(2026, 10, 1)) == .afterPentecost)
        #expect(ChantYear(containing: day(2026, 12, 1)).season(on: day(2026, 12, 1)) == .advent)
        #expect(ChantYear(containing: day(2026, 12, 25)).season(on: day(2026, 12, 25)) == .christmas)
        // Easter 2027 is 28 March: Septuagesima is 24 January
        #expect(ChantYear(containing: day(2027, 1, 23)).season(on: day(2027, 1, 23)) == .christmas)
        #expect(ChantYear(containing: day(2027, 1, 24)).season(on: day(2027, 1, 24)) == .lent)
        #expect(ChantYear(containing: day(2027, 3, 28)).season(on: day(2027, 3, 28)) == .easter)
        #expect(ChantYear(containing: day(2027, 5, 16)).season(on: day(2027, 5, 16)) == .pentecost)
        #expect(ChantYear(containing: day(2027, 5, 23)).season(on: day(2027, 5, 23)) == .afterPentecost)
    }

    @Test func theWheelsBoundariesAreTheSchedules() {
        // Easter 2027 is the 28th of March
        let monthAndDay: (Date?) -> [Int] = { date in
            guard let date else { return [] }
            return [self.calendar.component(.month, from: date), self.calendar.component(.day, from: date)]
        }
        #expect(monthAndDay(ScheduleService.septuagesima(year: 2027)) == [1, 24])
        #expect(monthAndDay(ScheduleService.pentecost(year: 2027)) == [5, 16])
        #expect(monthAndDay(ScheduleService.trinitySunday(year: 2027)) == [5, 23])
        let church = ChantYear(containing: day(2027, 3, 1))
        #expect(church.span(of: .lent)?.start == ScheduleService.septuagesima(year: 2027))
        #expect(church.span(of: .pentecost)?.start == ScheduleService.pentecost(year: 2027))
        #expect(church.span(of: .afterPentecost)?.start == ScheduleService.trinitySunday(year: 2027))
    }

    @Test func theWheelCountsTheDaysToAdvent() {
        let today = day(2026, 10, 1)
        let next = ChantYear(containing: today).daysUntilNextSeason(from: today)
        #expect(next.season == .advent)
        #expect(next.days == 59)
    }

    @Test func theAntiphonsChangeWhereThePrayerBookSays() {
        let church = ChantYear(containing: day(2027, 6, 1))
        for span in church.antiphons {
            #expect(PrayerBook.antiphon(on: span.start) == span.value)
            let lastDay = calendar.date(byAdding: .day, value: -1, to: span.end)!
            #expect(PrayerBook.antiphon(on: lastDay) == span.value)
        }
    }

    @Test func theMassIsSungWhole() throws {
        let mass = try #require(ChantLibraryData.learningPaths.first { $0.id == "mass" })
        let sundays = try #require(ChantLibraryData.learningPaths.first { $0.id == "sunday_mass" })
        let shelves = ChantCatalog.groups.filter { ["asperges", "mass", "creed"].contains($0.id) }
        #expect(shelves.count == 3)
        #expect(mass.chantIDs.allSatisfy { ChantLibraryData.forms[$0] == .everydayPrayer })
        // The two Masses' paths hold the sprinkling, the Ordinary and the
        // Creed: Mass VIII with Credo III, and Mass XI after the
        // sprinkling with holy water. The Vidi aquam is the Easter
        // season's sprinkling, sung in place of the Asperges, on no path.
        let sections = Set(shelves.flatMap { ChantCatalog.chants(in: $0) }.map(\.id))
        #expect(Set(mass.chantIDs + sundays.chantIDs) == sections.subtracting(["vidi_aquam"]))
        #expect(sundays.chantIDs.first == "asperges_me")
        // The Prayer Book's Nicene Creed is sung as Credo III
        #expect(ChantCatalog.chants(forPrayer: "nicene_creed").map(\.id) == ["credo_iii"])
        // Thursday's set sings the whole Pange Lingua, never its last two
        // verses again as the Tantum Ergo
        let thursday = try #require(ChantLibraryData.weekdays.first { $0.weekday == 5 })
        #expect(thursday.chantIDs.contains("pange_lingua"))
        #expect(!thursday.chantIDs.contains("tantum_ergo"))
    }

    @Test func theMovableFeastsFallOnTheirDays() {
        let king = ChantFeast.feast("christ_the_king")!.date(in: 2027)!
        #expect(calendar.component(.weekday, from: king) == 1)
        #expect(calendar.component(.month, from: king) == 10)
        #expect(calendar.component(.day, from: king) >= 25)

        // 2027: the 3rd of January is a Sunday; 2023: no Sunday between the
        // 2nd and the 5th (the 1st and the 8th were), so the 2nd
        #expect(calendar.component(.day, from: ChantFeast.feast("holy_name")!.date(in: 2027)!) == 3)
        #expect(calendar.component(.day, from: ChantFeast.feast("holy_name")!.date(in: 2023)!) == 2)

        let corpus = ChantFeast.feast("corpus_christi")!.date(in: 2027)!
        #expect(calendar.component(.weekday, from: corpus) == 5)
    }

    // MARK: - Occasions

    @Test func aSungRosaryIsFiftyTwoMinutes() {
        let rosary = ChantOccasion.occasion("sung_rosary")!
        let minutes = rosary.duration() / 60
        #expect(minutes > 51 && minutes < 53)
        #expect(rosary.sequence().filter { $0.id == "ave_maria" }.count == 53)
    }

    @Test func benedictionIsItsFourChantsInOrder() {
        let benediction = ChantOccasion.occasion("benediction")!
        #expect(benediction.sequence().map(\.id) == ["o_salutaris", "tantum_ergo", "divine_praises", "adoremus"])
        #expect(ChantQueue.occasion(benediction).position == "1 of 4")
    }

    @Test func aQueueRemembersTheStepEachEntryCameFrom() {
        let rosary = ChantOccasion.occasion("sung_rosary")!
        let queue = ChantQueue.occasion(rosary)
        #expect(queue.entries.count == queue.origins.count)
        #expect(queue.entries.count == rosary.sequence().count)
        // The decade's Ave Maria is step 6, sung ten times in each of five
        // rounds; the page's step numbers are the queue's
        let numbers = ChantSetPage.stepNumbers(of: rosary)
        #expect(numbers[2][1] == 6)
        #expect(queue.origins.filter { $0 == 6 }.count == 50)
        #expect(queue.source == "occasion:sung_rosary")
    }

    /// The Rosary stands in parts, each decade one of them, and is listed
    /// with a decade's ten Ave Marias on one line
    @Test func theRosarysPartsAreItsDecades() throws {
        let queue = ChantQueue.occasion(ChantOccasion.occasion("sung_rosary")!)
        #expect(queue.partCount == 8)
        #expect(queue.parts.count == queue.entries.count)
        let tens = queue.runs.filter { $0.count == 10 }
        #expect(tens.map(\.part) == [2, 3, 4, 5, 6])
        #expect(queue.runs.reduce(0) { $0 + $1.count } == queue.entries.count)

        // The third Ave Maria of the second decade
        let second = try #require(tens.dropFirst().first)
        let there = queue.at(second.first + 2)
        #expect(there.part == 3)
        #expect(there.run == second)
    }

    @Test func aListOfChantsIsAPartAChant() {
        let chants = Array(ChantCatalog.all.prefix(3))
        let queue = ChantQueue.chants(chants, title: "Three")
        #expect(queue.partCount == 3)
        #expect(queue.at(2).part == 2)
        #expect(queue.runs.count == 3)
    }

    /// One chant put in a set twice over is two lines of it
    @Test func aSetsItemsAreItsParts() {
        let set = ChantSet(name: "Test", items: [
            ChantSet.Item(kind: .pause(note: "Kneel.", seconds: 0)),
            ChantSet.Item(kind: .chant(id: "ave_maria", times: 3)),
            ChantSet.Item(kind: .chant(id: "ave_maria", times: 1)),
            ChantSet.Item(kind: .pause(note: "", seconds: 60))
        ])
        let queue = ChantQueue.set(set)
        #expect(queue.parts == [0, 0, 0, 1, 2])
        #expect(queue.runs.map(\.count) == [3, 1, 1])
        #expect(queue.runs.map(\.first) == [0, 3, 4])
    }

    /// The player hears of a set's change whichever page made it
    @Test func aChangeToASetIsToldToWhoeverSingsIt() {
        let defaults = UserDefaults(suiteName: "ChantLibraryTests.\(UUID().uuidString)")!
        let shelf = ChantShelfStore(defaults: defaults)
        let set = shelf.newSet(named: "Evening", with: "adoro_te")
        _ = shelf.newSet(named: "Morning")
        var heard: [(ChantSet, ChantSet)] = []
        shelf.setChanged = { heard.append(($0, $1)) }
        shelf.addChant("ave_verum", to: set.id)
        #expect(heard.count == 1)
        #expect(heard.first?.0.items.count == 1)
        #expect(heard.first?.1.items.count == 2)
    }

    /// The set being sung, changed: it goes on from where it stood
    @Test func aSetChangedWhileItIsSungKeepsItsPlace() {
        let salve = ChantSet.Item(kind: .chant(id: "salve_regina_simple", times: 1))
        let aves = ChantSet.Item(kind: .chant(id: "ave_maria", times: 3))
        let gloria = ChantSet.Item(kind: .chant(id: "gloria_patri", times: 1))
        let old = ChantSet(name: "Test", items: [salve, aves, gloria])
        let second = ChantQueue.set(old).at(2)

        // Moved to the head, on the same Ave Maria
        var moved = old
        moved.items = [aves, salve, gloria]
        #expect(second.following(old, changedTo: moved).index == 1)
        #expect(second.following(old, changedTo: moved).nextChant?.id == "ave_maria")

        // Taken out while it sounds: it ends, then what followed it
        var without = old
        without.items = [salve, gloria]
        let left = second.following(old, changedTo: without)
        #expect(left.entry?.chant?.id == "ave_maria")
        #expect(left.entries.count == 3)
        #expect(left.nextChant?.id == "gloria_patri")
        // And once it has gone by, the set is the reader's again
        var renamed = without
        renamed.name = "Evening"
        #expect(left.at(2).following(without, changedTo: renamed).entries.count == 2)

        // The last one taken out: nothing follows
        var short = old
        short.items = [salve]
        #expect(!ChantQueue.set(old).at(4).following(old, changedTo: short).hasNext)
    }

    @Test func aSetUnrollsItsRepeatsAndKeepsItsSilences() {
        let set = ChantSet(name: "Test", items: [
            ChantSet.Item(kind: .pause(note: "Kneel.", seconds: 0)),
            ChantSet.Item(kind: .chant(id: "ave_maria", times: 3)),
            ChantSet.Item(kind: .pause(note: "Silent prayer", seconds: 600)),
            ChantSet.Item(kind: .chant(id: "gloria_patri", times: 1))
        ])
        let queue = ChantQueue.set(set)
        #expect(queue.entries.count == 5)
        #expect(queue.entries.compactMap(\.chant).count == 4)
        #expect(set.chantCount == 2)
        #expect(set.pauseCount == 2)
        #expect(set.summary.hasPrefix("2 chants and 2 pauses"))
    }

    // MARK: - Lines

    /// A chant given the lines a file in Tools/ChantLines would give it
    private func timed() -> Chant {
        var chant = ChantCatalog.chant("salve_regina_simple")!
        chant.lines = [
            ChantLine(latin: "Salve, Regína, mater misericórdiæ,", english: "Hail, holy Queen, Mother of mercy,", start: 0, end: 7.4),
            ChantLine(latin: "vita, dulcédo, et spes nostra, salve.", english: "our life, our sweetness and our hope, hail.", start: 7.9, end: 14.2),
            ChantLine(latin: "Ad te clamámus, éxsules fílii Hevæ.", english: "To thee do we cry, poor banished children of Eve.", start: 14.8, end: 21.0, part: 0)
        ]
        return chant
    }

    /// A chant whose lines have not been timed — a chant that arrives
    /// before its file in Tools/ChantLines — steps by no line and takes its
    /// words from the Prayer Book
    @Test func aChantWithoutLinesFallsBackToTheWholeChant() {
        var chant = ChantCatalog.chant("salve_regina_simple")!
        chant.lines = []
        #expect(!chant.hasLines)
        #expect(chant.lineIndex(at: 0) == nil)
        #expect(chant.lineIndex(at: 10) == nil)
        #expect(chant.bookPrayer != nil)
        #expect(chant.words?.latin == chant.bookPrayer?.latin)
        #expect(chant.words?.english == chant.bookPrayer?.english)
    }

    /// Every chant that has lines has them as the generator checked them:
    /// in order, none overlapping the one before, none starting before the
    /// recording or ending after it, each on a part its score has
    @Test func everyTimedChantsLinesHoldTogether() {
        for chant in ChantCatalog.all where chant.hasLines {
            var previousEnd: TimeInterval = 0
            for (index, line) in chant.lines.enumerated() {
                let place = "\(chant.id), line \(index + 1)"
                #expect(line.start >= 0, "\(place) starts before the recording")
                #expect(line.end > line.start, "\(place) ends before it starts")
                #expect(line.start >= previousEnd - 0.001, "\(place) overlaps the line before")
                if chant.duration > 0 {
                    #expect(line.end <= chant.duration + 0.5, "\(place) ends after the recording")
                }
                if let part = line.part {
                    #expect(chant.score.indices.contains(part), "\(place) names part \(part)")
                }
                #expect(!line.latin.isEmpty && !line.english.isEmpty, "\(place) has no words")
                previousEnd = line.end
            }
        }
    }

    /// The chants timed today, by name: a chant added later without its
    /// timings does not fail this, and one of these losing its lines does
    @Test func theTimedChantsKeepTheirLines() {
        let timed = [
            "ad_regias", "adeste_fideles", "adoramus_te", "adoremus", "adoro_te",
            "agnus_de_angelis", "agnus_orbis_factor", "alma_redemptoris",
            "alma_redemptoris_simple", "angelus", "anima_christi", "asperges_me",
            "attende_domine", "audi_benigne", "aurora_caelum", "ave_maria",
            "ave_maria_antiphon", "ave_maris_stella", "ave_maris_stella_feasts",
            "ave_regina_simple", "ave_regina_solemn", "ave_verum", "christus_vincit",
            "concordi_laetitia", "cor_jesu", "creator_alme", "credo_iii",
            "credo_in_deum", "da_pacem", "dies_irae", "divine_praises", "ecce_panis",
            "en_clara_vox", "flos_carmeli", "gloria_de_angelis", "gloria_orbis_factor",
            "gloria_patri", "in_nomine_patris", "inviolata", "jesu_dulcis_memoria",
            "jesu_nostra_redemptio", "jesu_redemptor", "kyrie_de_angelis",
            "kyrie_orbis_factor", "lauda_sion", "litany_holy_name", "litany_loreto",
            "litany_sacred_heart", "litany_saints", "litany_st_joseph", "lucis_creator",
            "magnificat", "media_vita", "memorare", "miserere", "o_adonai_magnificat",
            "o_clavis_magnificat", "o_emmanuel_magnificat", "o_filii", "o_gloriosa",
            "o_mi_jesu", "o_oriens_magnificat", "o_radix_magnificat",
            "o_rex_magnificat", "o_sacrum_convivium", "o_salutaris",
            "o_sapientia_magnificat", "o_vos_omnes", "omni_die", "pange_lingua",
            "panis_angelicus", "parce_domine", "pater_noster", "puer_natus",
            "quem_terra", "regina_caeli_simple", "regina_caeli_solemn", "rorate_caeli",
            "salve_festa_dies", "salve_mater", "salve_regina_simple",
            "salve_regina_solemn", "salvete_christi_vulnera", "sancte_michael",
            "sanctus_de_angelis", "sanctus_orbis_factor", "stabat_mater", "sub_tuum",
            "tantum_ergo", "te_deum", "te_deum_simple", "te_joseph", "te_matrem",
            "te_saeculorum", "tota_pulchra", "ubi_caritas", "ut_queant_laxis",
            "veni_creator", "veni_emmanuel", "veni_sancte_reple",
            "veni_sancte_spiritus", "vexilla_regis", "victimae_paschali", "vidi_aquam"
        ]
        #expect(timed.count == 104)
        for id in timed {
            #expect(ChantCatalog.chant(id)?.hasLines == true, "\(id) has lost its lines")
        }
    }

    @Test func aTimedChantKnowsItsLine() {
        let chant = timed()
        #expect(chant.hasLines)
        #expect(chant.lineIndex(at: 0) == 0)
        #expect(chant.lineIndex(at: 3) == 0)
        // Between two lines, the one just sung
        #expect(chant.lineIndex(at: 7.6) == 0)
        #expect(chant.lineIndex(at: 8) == 1)
        #expect(chant.lineIndex(at: 30) == 2)
        #expect(abs(chant.lines[2].length - 6.2) < 0.0001)
        #expect(chant.words?.latin?.components(separatedBy: "\n").count == 3)
    }

    // MARK: - Search

    @Test func searchFoldsAccentsAndLigatures() {
        #expect(SearchText.fold("Cæli") == "caeli")
        #expect(SearchText.fold("Regína") == "regina")
        // The two settings of a work sung for one prayer stand together
        let chants = ChantSearch.chants(singingPrayerMatching: SearchText.needle("hail, holy queen")).map(\.id)
        let salve = chants.drop { $0 != "salve_regina_simple" }.prefix(2)
        #expect(Array(salve) == ["salve_regina_simple", "salve_regina_solemn"])
    }

    @Test func aPrayerFindsTheChantThatSingsIt() {
        let chants = ChantSearch.chants(singingPrayerMatching: SearchText.needle("glory"))
        #expect(chants.contains { $0.id == "gloria_patri" })
    }

    @Test func aChantIsFoundByItsWordsOncePerChant() {
        let chants = ChantSearch.chants(withWordsMatching: SearchText.needle("spes nostra")).map(\.id)
        #expect(chants.contains("salve_regina_simple"))
        #expect(Set(chants).count == chants.count)
        // Too short to search the words by
        #expect(ChantSearch.chants(withWordsMatching: "sa").isEmpty)
    }

    // MARK: - A tap on a chant

    /// Wherever a chant is listed, a tap opens its page: the library home's
    /// cards, a sung set's listed chants, and a hit in the words of search,
    /// timed to a line or not. Only the play disc sings it where it stands.
    @Test func aTapOnAChantOpensItsPage() throws {
        let tonight = try #require(ChantCatalog.antiphonOfTheSeason())
        #expect(ChantTap.route(to: tonight) == .chant(id: tonight.id))

        let occasion = try #require(ChantOccasion.occasion(ChantLibraryView.tileOccasionIDs[0]))
        let listed = occasion.distinctChants().prefix(ChantSetCard.listed)
        #expect(!listed.isEmpty)
        for chant in listed {
            #expect(ChantTap.route(to: chant) == .chant(id: chant.id))
        }

        let found = try #require(ChantSearch.chants(withWordsMatching: SearchText.needle("salve")).first)
        #expect(ChantTap.route(to: found) == .chant(id: found.id))
    }

    @Test func aSettingTheTitleAlreadySaysIsNotSaidAgain() throws {
        let credo = try #require(ChantCatalog.chant("credo_iii"))
        #expect(credo.distinctSetting == nil)
        #expect(credo.fullTitle == "Credo III")
        #expect(credo.settingName == nil)
        // A name keeps its capitals mid-line; a plain phrase is lower-cased
        #expect(try #require(ChantCatalog.chant("kyrie_de_angelis")).settingMidLine == "Mass of the Angels")
        #expect(try #require(ChantCatalog.chant("salve_regina_simple")).settingMidLine == "simple melody")
        #expect(try #require(ChantCatalog.chant("salve_regina_solemn")).settingName == "Solemn")
    }

    @Test func theCanticlesAreNotCalledPsalms() throws {
        #expect(try #require(ChantCatalog.chant("magnificat")).kindName == "Canticle")
        #expect(try #require(ChantCatalog.chant("te_deum")).kindName == "Canticle")
        #expect(try #require(ChantCatalog.chant("miserere")).kindName == "Psalm")
        #expect(try #require(ChantCatalog.chant("salve_regina_simple")).kindName == "Short chant")
        #expect(try #require(ChantCatalog.chant("dies_irae")).kindName == "Feast poem")
        for id in ChantLibraryData.kindNames.keys {
            #expect(ChantCatalog.chant(id) != nil, "\(id) names a chant the catalog lacks")
        }
    }

    @Test func theLibrarySpeaksPlainly() {
        // Chrome a newcomer reads: no Church jargon standing alone
        let jargon = /(?i)\b(antiphon|sequence|cantor|tone|vespers|lauds|matins|eastertide|septuagesima|passiontide|purification|holy ghost|holy souls|versicle|collect)\b/
        var chrome: [String] = ChantSeason.allCases.map(\.note)
        chrome += ChantForm.allCases.map(\.singular)
        chrome += ChantLibraryData.weekdays.flatMap { [$0.headline, $0.devotion, $0.collective] }
        chrome += ChantLibraryData.learningPaths.flatMap { [$0.title, $0.note] }
        chrome += ChantLibraryData.occasions.flatMap { [$0.title] + $0.blocks.compactMap(\.rubric) }
        chrome += ChantLibraryData.feasts.map(\.name)
        chrome += ChantCatalog.all.flatMap { [$0.detail, $0.setting ?? ""] }
        chrome += ChantHour.allCases.map { $0.headline(on: day(2026, 10, 1)) }
        for line in chrome {
            #expect(line.firstMatch(of: jargon) == nil, "\(line)")
        }
        // The forms' notes may name their Church word, since they explain it
        #expect(ChantForm.shortChant.note.hasPrefix("Antiphons:"))
        #expect(ChantHour.noon.headline(on: day(2026, 4, 20)).contains("Queen of Heaven"))
        #expect(ChantHour.noon.headline(on: day(2026, 10, 1)).contains("Angelus"))
    }

    @Test func theWordsLoseTheirMarks() {
        #expect(SearchText.clean("℣. Ora pro nobis, sancta Dei Génitrix.") == "Ora pro nobis, sancta Dei Génitrix.")
        #expect(SearchText.clean("[Let us pray.]") == "")
    }

    // MARK: - The shelf

    private func store() -> ChantShelfStore {
        ChantShelfStore(defaults: UserDefaults(suiteName: "ChantLibraryTests.\(UUID().uuidString)")!)
    }

    @Test func aChantLearnedIsTheLearnersWord() {
        let shelf = store()
        #expect(shelf.step(of: "sub_tuum") == nil)
        shelf.begin("sub_tuum")
        #expect(shelf.step(of: "sub_tuum") == .listen)
        shelf.setStep(.singAlong, for: "sub_tuum")
        #expect(shelf.latestInProgress?.step == .singAlong)
        shelf.markLearned("sub_tuum")
        #expect(shelf.isLearned("sub_tuum"))
        #expect(shelf.step(of: "sub_tuum") == nil)
        // Practising it again is not unlearning it
        shelf.begin("sub_tuum")
        #expect(shelf.isLearned("sub_tuum"))
        shelf.unmarkLearned("sub_tuum")
        #expect(shelf.step(of: "sub_tuum") == .onYourOwn)
    }

    @Test func aSetIsKeptAndChanged() {
        let defaults = UserDefaults(suiteName: "ChantLibraryTests.\(UUID().uuidString)")!
        let shelf = ChantShelfStore(defaults: defaults)
        let set = shelf.newSet()
        #expect(set.name == "My set")
        #expect(shelf.newSet().name == "My set 2")
        shelf.addChant("adoro_te", to: set.id)
        shelf.addPause(note: "Silent prayer", seconds: 600, to: set.id)
        shelf.addChant("tantum_ergo", to: set.id)
        let tantum = shelf.set(set.id)!.items[2].id
        shelf.moveItem(tantum, before: shelf.set(set.id)!.items[1].id, in: set.id)
        #expect(shelf.set(set.id)!.items[1].chant?.id == "tantum_ergo")
        shelf.toggleFavorite("adoro_te")

        // Read back by a store of its own
        let again = ChantShelfStore(defaults: defaults)
        #expect(again.set(set.id)?.items.count == 3)
        #expect(again.isFavorite("adoro_te"))
    }

    @Test func anOccasionKeptIsASetWithItsRubrics() {
        let shelf = store()
        let kept = shelf.saveOccasion(ChantOccasion.occasion("benediction")!)
        #expect(kept.chantCount == 4)
        #expect(kept.pauseCount == 4)
        #expect(ChantQueue.set(kept).entries.count == 4)
    }

    @Test func anOccasionIsKeptOnceAndLetGo() {
        let shelf = store()
        let benediction = ChantOccasion.occasion("benediction")!
        shelf.toggleKeeping(benediction)
        let kept = shelf.keptSet(of: benediction)
        #expect(kept != nil)
        // Kept already, it is not kept twice
        #expect(shelf.saveOccasion(benediction).id == kept?.id)
        #expect(shelf.sets.count == 1)
        shelf.toggleKeeping(benediction)
        #expect(shelf.keptSet(of: benediction) == nil)
        #expect(shelf.sets.isEmpty)
    }

    @Test func aKeptSetIsLetGoOnlyWhileItIsTheOccasionsOwnCopy() {
        let shelf = store()
        let benediction = ChantOccasion.occasion("benediction")!
        #expect(shelf.toggleKeeping(benediction) == .kept)
        #expect(shelf.toggleKeeping(benediction) == .letGo)
        #expect(shelf.sets.isEmpty)

        // Changed since it was kept: asked about, and kept until answered
        shelf.toggleKeeping(benediction)
        let kept = shelf.keptSet(of: benediction)!
        shelf.addChant("adoro_te", to: kept.id)
        let changed = shelf.set(kept.id)!
        #expect(shelf.toggleKeeping(benediction) == .askFirst(changed))
        #expect(shelf.set(kept.id) != nil)

        // Renamed is changed too, though its chants are as they were
        shelf.removeItem(changed.items.last!.id, from: kept.id)
        shelf.rename(kept.id, to: "Our Benediction")
        #expect(shelf.toggleKeeping(benediction) != .letGo)
        #expect(shelf.set(kept.id) != nil)
    }

    /// Before Bed hangs the painting Night Prayers hangs, so the bedtime
    /// prayer shows one picture wherever it is opened
    @Test func beforeBedHangsNightPrayersPainting() {
        let night = PrayerBookPainting.hour(PrayerBook.order(PrayerBook.nightOrderID)!)
        #expect(ChantOccasion.occasion("before_bed")?.painting == night.asset)
        #expect(night.caption == "The Penitent Magdalen")
    }

    /// Before Bed sings the season's antiphon: kept in Advent with the Alma
    /// Redemptoris, it is still its own copy in Lent, when the Ave Regina
    /// is sung, and a second tap lets it go without asking
    @Test func aCopyKeptInOneSeasonIsStillTheOccasionsOwnInAnother() {
        let shelf = store()
        let beforeBed = ChantOccasion.occasion("before_bed")!
        let advent = day(2026, 12, 6)
        let lent = day(2027, 3, 1)
        #expect(shelf.toggleKeeping(beforeBed, on: advent) == .kept)
        let kept = shelf.keptSet(of: beforeBed)!
        let antiphon = kept.items.compactMap { $0.chant }.last
        #expect(antiphon.map { ChantCatalog.chants(forPrayer: PrayerBook.antiphon(on: advent).prayerID).contains($0) } == true)
        #expect(PrayerBook.antiphon(on: advent) != PrayerBook.antiphon(on: lent))
        #expect(shelf.toggleKeeping(beforeBed, on: lent) == .letGo)
        #expect(shelf.sets.isEmpty)
    }

    /// A kept set a later build has written into is not taken for the
    /// occasion's untouched copy: what it holds there cannot be seen here
    @Test func aKeptSetALaterBuildWroteIntoIsAskedAbout() throws {
        let defaults = UserDefaults(suiteName: "ChantLibraryTests.\(UUID().uuidString)")!
        let benediction = ChantOccasion.occasion("benediction")!
        let kept = ChantShelfStore(defaults: defaults).saveOccasion(benediction)
        let encoded = try JSONSerialization.jsonObject(with: JSONEncoder().encode([kept]))
        var sets = try #require(encoded as? [[String: Any]])
        sets[0]["reminder"] = "Thursday evening"
        defaults.set(try JSONSerialization.data(withJSONObject: sets), forKey: "chantShelf.sets")

        let shelf = ChantShelfStore(defaults: defaults)
        #expect(!shelf.isUntouchedCopy(shelf.set(kept.id)!, of: benediction))
        #expect(shelf.toggleKeeping(benediction) == .askFirst(shelf.set(kept.id)!))
        #expect(shelf.set(kept.id) != nil)
    }

    @Test func aShelfKeepsTheFieldsALaterBuildWrote() throws {
        let defaults = UserDefaults(suiteName: "ChantLibraryTests.\(UUID().uuidString)")!
        let set = ChantSet(name: "Holy hour", items: [ChantSet.Item(kind: .chant(id: "adoro_te", times: 1))])
        let encoded = try JSONSerialization.jsonObject(with: JSONEncoder().encode(set))
        var object = try #require(encoded as? [String: Any])
        object["colour"] = "violet"
        var items = try #require(object["items"] as? [[String: Any]])
        items[0]["note"] = "Kneel"
        object["items"] = items
        defaults.set(try JSONSerialization.data(withJSONObject: [object]), forKey: "chantShelf.sets")
        let record: [String: Any] = ["chantID": "sub_tuum", "step": 2, "touched": 0, "reminder": "evening"]
        defaults.set(try JSONSerialization.data(withJSONObject: [record]), forKey: "chantShelf.learning")

        let shelf = ChantShelfStore(defaults: defaults)
        shelf.rename(set.id, to: "A holy hour")
        shelf.addChant("tantum_ergo", to: set.id)
        shelf.setStep(.singAlong, for: "sub_tuum")

        let writtenSets = try JSONSerialization.jsonObject(with: try #require(defaults.data(forKey: "chantShelf.sets")))
        let sets = try #require(writtenSets as? [[String: Any]])
        #expect(sets.count == 1)
        #expect(sets[0]["name"] as? String == "A holy hour")
        #expect(sets[0]["colour"] as? String == "violet")
        let writtenItems = try #require(sets[0]["items"] as? [[String: Any]])
        #expect(writtenItems.count == 2)
        #expect(writtenItems[0]["note"] as? String == "Kneel")
        #expect(writtenItems[1]["note"] == nil)

        let writtenLearning = try JSONSerialization.jsonObject(with: try #require(defaults.data(forKey: "chantShelf.learning")))
        let learning = try #require(writtenLearning as? [[String: Any]])
        #expect(learning.first?["step"] as? Int == ChantLearningStep.singAlong.rawValue)
        #expect(learning.first?["reminder"] as? String == "evening")

        // Put down and begun again, it is a new record, and inherits
        // nothing of the old one
        shelf.stopLearning("sub_tuum")
        shelf.setStep(.listen, for: "sub_tuum")
        let rewritten = try JSONSerialization.jsonObject(with: try #require(defaults.data(forKey: "chantShelf.learning")))
        let fresh = try #require(rewritten as? [[String: Any]])
        #expect(fresh.first?["step"] as? Int == ChantLearningStep.listen.rawValue)
        #expect(fresh.first?["reminder"] == nil)
    }

    @Test func anOccasionKeptBeforeSetsSaidSoIsKnown() throws {
        let defaults = UserDefaults(suiteName: "ChantLibraryTests.\(UUID().uuidString)")!
        let benediction = ChantOccasion.occasion("benediction")!
        // Kept as an earlier build kept it, with no occasion named
        var older = ChantShelfStore(defaults: defaults).saveOccasion(benediction)
        older.occasionID = nil
        defaults.set(try JSONEncoder().encode([older]), forKey: "chantShelf.sets")

        let shelf = ChantShelfStore(defaults: defaults)
        #expect(shelf.keptSet(of: benediction)?.id == older.id)
        // A set of the reader's own that only shares an occasion's name is
        // not that occasion kept
        let visit = ChantOccasion.occasion("visit")!
        shelf.newSet(named: visit.title)
        #expect(shelf.keptSet(of: visit) == nil)
        shelf.toggleKeeping(benediction)
        #expect(shelf.sets.map(\.name) == [visit.title])
    }

    @Test func anOccasionKeptInItsOldWordsIsStillItsOwnCopy() throws {
        let defaults = UserDefaults(suiteName: "ChantLibraryTests.\(UUID().uuidString)")!
        let blessing = ChantOccasion.occasion("benediction")!
        #expect(blessing.title == "Adoration and Blessing")
        // Kept by an earlier build, under the title and notes it had then
        let former = Dictionary(uniqueKeysWithValues: ChantLibraryData.formerWords.map { ($1, $0) })
        var older = ChantShelfStore(defaults: defaults).saveOccasion(blessing)
        older.occasionID = nil
        older.name = "Benediction"
        older.items = older.items.map { item in
            var item = item
            if case .pause(let note, let seconds) = item.kind {
                item.kind = .pause(note: former[note] ?? note, seconds: seconds)
            }
            return item
        }
        #expect(older.items.contains { $0.kind == .pause(note: "The Blessed Sacrament is set on the altar. Kneel.", seconds: 0) })
        defaults.set(try JSONEncoder().encode([older]), forKey: "chantShelf.sets")

        let shelf = ChantShelfStore(defaults: defaults)
        let kept = try #require(shelf.keptSet(of: blessing))
        #expect(shelf.isUntouchedCopy(kept, of: blessing))
        #expect(shelf.toggleKeeping(blessing) == .letGo)
        #expect(shelf.sets.isEmpty)
    }

    @Test func aNewSetIsNamedOrBegunWithItsChant() {
        let shelf = store()
        #expect(shelf.nextSetName == "My set")
        #expect(shelf.newSet(named: "  Holy hour ").name == "Holy hour")
        let begun = shelf.newSet(with: "adoro_te")
        #expect(begun.name == "My set")
        #expect(begun.items.first?.chant?.id == "adoro_te")
        #expect(shelf.newSet(named: "").name == "My set 2")
    }

    @Test func learningPutDownLeavesNoTrace() {
        let shelf = store()
        shelf.setStep(.readAlong, for: "sub_tuum")
        shelf.stopLearning("sub_tuum")
        #expect(shelf.step(of: "sub_tuum") == nil)
        #expect(shelf.latestInProgress == nil)
        #expect(shelf.inProgressCount == 0)
    }

    @Test func aShelfKeepsWhatItCannotRead() throws {
        let defaults = UserDefaults(suiteName: "ChantLibraryTests.\(UUID().uuidString)")!
        let good = try JSONSerialization.jsonObject(with: JSONEncoder().encode(ChantSet(name: "Holy hour")))
        let stored: [Any] = [good, ["written": "by a later build"]]
        defaults.set(try JSONSerialization.data(withJSONObject: stored), forKey: "chantShelf.sets")

        let shelf = ChantShelfStore(defaults: defaults)
        #expect(shelf.sets.map(\.name) == ["Holy hour"])

        // A change writes the entry it could not read back beside the rest
        shelf.newSet(named: "Family prayer")
        let written = try #require(defaults.data(forKey: "chantShelf.sets"))
        let object = try JSONSerialization.jsonObject(with: written)
        let elements = try #require(object as? [Any])
        #expect(elements.count == 3)
        #expect(ChantShelfStore(defaults: defaults).sets.map(\.name) == ["Holy hour", "Family prayer"])
    }

    @Test func aShelfSetsAsideWhatIsNoListAtAll() {
        let defaults = UserDefaults(suiteName: "ChantLibraryTests.\(UUID().uuidString)")!
        let damaged = Data("not a list".utf8)
        defaults.set(damaged, forKey: "chantShelf.sets")
        let shelf = ChantShelfStore(defaults: defaults)
        #expect(shelf.sets.isEmpty)
        #expect(defaults.data(forKey: "chantShelf.sets.unreadable") == damaged)
    }

    @Test func theSpeedIsShownAsItSounds() {
        #expect(ChantPlayer.speedLabel(0.75) == "¾×")
        #expect(ChantPlayer.speedLabel(1) == "1×")
    }

    @Test func recentlyPlayedHoldsEachChantOnce() {
        let shelf = store()
        shelf.notePlayed("angelus")
        shelf.notePlayed("magnificat")
        shelf.notePlayed("angelus")
        #expect(shelf.recent.map(\.chantID) == ["angelus", "magnificat"])
    }

    // MARK: - The day

    @Test func theHoursTurnWhenThePrayerBooksDo() {
        for hour in 0..<24 {
            let now = day(2026, 10, 1, hour: hour)
            let next = day(2026, 10, 1, hour: hour).addingTimeInterval(3600)
            let chantTurns = ChantHour.present(at: now) != ChantHour.present(at: next)
            let bookTurns = PrayerBook.dayOrderMoment(at: now) != PrayerBook.dayOrderMoment(at: next)
            #expect(chantTurns == bookTurns, "at \(hour):00")
        }
    }

    @Test func theHoursStandInTheirPlaces() {
        #expect(ChantHour.present(at: day(2026, 10, 1, hour: 21)) == .night)
        #expect(ChantHour.present(at: day(2026, 10, 1, hour: 2)) == .night)
        #expect(ChantHour.present(at: day(2026, 10, 1, hour: 7)) == .morning)
    }
}

// MARK: - Former wording

@MainActor
struct ChantFormerWordingTests {

    /// Every occasion's words as the shelf sets them now
    private var currentWords: Set<String> {
        var words: Set<String> = []
        for occasion in ChantLibraryData.occasions {
            words.insert(occasion.title)
            words.insert(occasion.note)
            for block in occasion.blocks { if let rubric = block.rubric { words.insert(rubric) } }
        }
        return words
    }

    @Test func everyRewordingLeadsToWordsTheOccasionsUseNow() {
        let current = currentWords
        for (old, new) in ChantLibraryData.formerWords {
            #expect(current.contains(new), "\"\(old)\" leads to \"\(new)\", which no occasion says")
        }
    }

    @Test func noRewordingIsItselfReworded() {
        for new in ChantLibraryData.formerWords.values {
            #expect(ChantLibraryData.formerWords[new] == nil, "\(new)")
            #expect(ChantLibraryData.currentWording(of: new) == new)
        }
    }

    @Test func formerWordsAreNoLongerUsed() {
        let current = currentWords
        for old in ChantLibraryData.formerWords.keys {
            #expect(!current.contains(old), "\(old)")
        }
    }
}

// MARK: - The library's home

@MainActor
struct ChantLibraryHomeTests {

    @Test func everyChantIsOnTheBrowsePage() {
        let listed = Set(ChantCatalog.groups.flatMap { ChantCatalog.chants(in: $0) }.map(\.id))
        #expect(listed == Set(ChantCatalog.all.map(\.id)))
        #expect(ChantBrowseScope.all.chants == nil)
    }

    @Test func theSectionsFollowTheParishBookOfChant() {
        #expect(ChantCatalog.groups.map(\.id) == [
            "asperges", "mass", "creed", "sequences", "requiem", "hymns",
            "ourLady", "seasons", "canticles", "litanies", "benediction", "rosary"
        ])
        let mass = ChantCatalog.groups.first { $0.id == "mass" }
        #expect(mass?.parts.map(\.title) == ["Mass VIII, De Angelis", "Mass XI, Orbis factor"])
        #expect(mass?.parts.allSatisfy { $0.note != nil } == true)
        let seasons = ChantCatalog.groups.first { $0.id == "seasons" }
        #expect(seasons?.parts.map(\.title) == [
            "Advent", "Christmas", "Lent", "Holy Thursday", "Good Friday", "Easter", "Ascension"
        ])
        // The four songs to Mary open her section
        let ourLady = ChantCatalog.groups.first { $0.id == "ourLady" }.map { ChantCatalog.chants(in: $0) } ?? []
        let antiphons: Set<String> = ["alma_redemptoris", "ave_regina_caelorum", "regina_caeli", "hail_holy_queen"]
        #expect(ourLady.prefix(8).allSatisfy { !antiphons.isDisjoint(with: $0.prayerIDs) })
    }

    @Test func everyChantStandsOnceInItsOwnSection() {
        var seen: [String] = []
        for group in ChantCatalog.groups {
            #expect(!group.parts.isEmpty, "\(group.id) has no parts")
            for part in group.parts {
                #expect(!part.chantIDs.isEmpty, "\(group.id) has an empty part")
                for id in part.chantIDs {
                    let chant = ChantCatalog.chant(id)
                    #expect(chant != nil, "\(group.id) lists \(id), which the catalog lacks")
                    #expect(chant?.groupID == group.id, "\(id) is listed under \(group.id)")
                    seen.append(id)
                }
            }
        }
        #expect(seen.count == Set(seen).count)
        #expect(Set(seen) == Set(ChantCatalog.all.map(\.id)))
    }

    @Test func theMassOfTheAngelsIsItsOrdinary() {
        let mass = ChantBrowseScope.massOfTheAngels.chants ?? []
        #expect(mass.map(\.id) == ["kyrie_de_angelis", "gloria_de_angelis", "sanctus_de_angelis", "agnus_de_angelis"])
        #expect(mass.allSatisfy { $0.groupID == "mass" && $0.setting == ChantBrowseScope.massSetting })
    }

    @Test func theTilesOpenSetsThatExist() {
        for id in ChantLibraryView.tileOccasionIDs {
            #expect(ChantOccasion.occasion(id) != nil, "No occasion \(id)")
        }
        #expect(!(ChantBrowseScope.group("ourLady").chants ?? []).isEmpty)
        // The home's Songs to Mary keeps its own chants, in its own order
        let songs = ChantLibraryData.songsToMary
        #expect(songs.allSatisfy { ChantCatalog.chant($0) != nil })
        #expect(songs.first == "salve_regina_simple")
        #expect(songs.contains("magnificat") && !songs.contains("angelus"))
    }

    @Test func songsToMarySeeAllOpensTheShelf() {
        let scope = ChantBrowseScope.songsToMary
        #expect(scope.title == "Songs to Mary")
        #expect(scope.chants?.map(\.id) == ChantLibraryData.songsToMary)
    }

    @Test func aSetSaysItsChantsAndItsLength() {
        #expect(ChantSetCard.summary(count: 4, duration: 431) == "4 chants · 7 min")
        #expect(ChantSetCard.summary(count: 1, duration: 20) == "1 chant · 1 min")
    }

    @Test func theSetBuildingSheetsCountEveryRepeat() {
        // Salve Regina sung three times in one entry, then once more, and a pause
        var set = ChantSet(name: "Thursday holy hour")
        set.items = [
            ChantSet.Item(kind: .chant(id: "salve_regina_simple", times: 3)),
            ChantSet.Item(kind: .pause(note: "Silent prayer", seconds: 60)),
            ChantSet.Item(kind: .chant(id: "salve_regina_simple", times: 1)),
            ChantSet.Item(kind: .chant(id: "sub_tuum", times: 1))
        ]
        #expect(set.count(of: "salve_regina_simple") == 4)
        #expect(set.count(of: "sub_tuum") == 1)
        #expect(set.count(of: "tantum_ergo") == 0)
        // The foot counts what the rings count, repeats included
        #expect(set.sungCount == 5)
        #expect(set.tally.hasPrefix("In the set: 5 chants · "))

        #expect(ChantSet(name: "Empty").tally == "Nothing in the set yet")
        var pausesOnly = ChantSet(name: "Silence")
        pausesOnly.items = [ChantSet.Item(kind: .pause(note: "", seconds: 300))]
        #expect(pausesOnly.tally == "Nothing in the set yet")

        // Under half a minute still says a minute, as the set cards do
        var short = ChantSet(name: "Short")
        short.items = [ChantSet.Item(kind: .chant(id: "in_nomine_patris", times: 1))]
        #expect(short.duration < 30)
        #expect(short.tally == "In the set: 1 chant · 1 min")
    }

    private func defaults() -> UserDefaults {
        UserDefaults(suiteName: "ChantLibraryHomeTests.\(UUID().uuidString)")!
    }

    @Test func anOldSectionIsLetGo() {
        for legacy in ["today", "seasons", "occasions", "types", "learn", "saved", "nonsense"] {
            let store = defaults()
            store.set(legacy, forKey: ChantLibraryView.legacySectionKey)
            ChantLibraryView.forgetLegacySection(in: store)
            #expect(store.object(forKey: ChantLibraryView.legacySectionKey) == nil)
        }
    }

    @Test func letGoOfNothingIsHarmless() {
        let store = defaults()
        ChantLibraryView.forgetLegacySection(in: store)
        #expect(store.object(forKey: ChantLibraryView.legacySectionKey) == nil)
    }
}

// MARK: - Today's chant

@MainActor
struct ChantOfTheDayTests {

    private let calendar = Calendar.current

    private func day(_ year: Int, _ month: Int, _ day: Int, hour: Int = 12) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: day, hour: hour))!
    }

    @Test func aFeastSingsItsOwnChant() {
        let joseph = ChantOfTheDay.on(day(2027, 3, 19))
        #expect(joseph?.chant.id == "te_joseph")
        #expect(joseph?.line == "St Joseph")
        let christmas = ChantOfTheDay.on(day(2026, 12, 25))
        #expect(christmas?.chant.id == "adeste_fideles")
        #expect(christmas?.line == "Christmas Day")
        // Pentecost 2027 is May 16: a feast counted from Easter
        #expect(ChantOfTheDay.on(day(2027, 5, 16))?.chant.id == "veni_sancte_spiritus")
    }

    @Test func theODaysSayTheChantsOwnLine() {
        let oriens = ChantOfTheDay.on(day(2026, 12, 21))
        #expect(oriens?.chant.id == "o_oriens_magnificat")
        #expect(oriens?.line == oriens?.chant.detail)
        if case .feast(let feast)? = oriens?.reason {
            #expect(oriens?.line != feast.name)
        } else {
            Issue.record("21 December should be the O Oriens feast")
        }
    }

    @Test func holyWeekOutranksAFixedFeast() {
        // Holy Thursday 2027 falls on 25 March, the Annunciation
        if case .feast(let feast)? = ChantOfTheDay.on(day(2027, 3, 25))?.reason {
            #expect(feast.id == "holy_thursday")
        } else {
            Issue.record("25 March 2027 should be a feast")
        }
        if case .feast(let feast)? = ChantOfTheDay.on(day(2026, 3, 25))?.reason {
            #expect(feast.id == "annunciation")
        } else {
            Issue.record("25 March 2026 should be a feast")
        }
    }

    @Test func anOrdinaryDaySingsItsWeekdaysDevotion() {
        // Wednesday 13 January 2027 has no feast the library sings for
        let wednesday = ChantOfTheDay.on(day(2027, 1, 13))
        #expect(wednesday?.chant.id == "te_joseph")
        #expect(wednesday?.line == "Wednesdays honor St Joseph")
        let friday = ChantOfTheDay.on(day(2027, 1, 15))
        #expect(friday?.chant.id == "vexilla_regis")
    }

    @Test func theWeekdayTurnsAtFourButAFeastAtMidnight() {
        // 2 AM on Thursday 14 January 2027 is still Wednesday's prayer day
        #expect(ChantOfTheDay.on(day(2027, 1, 14, hour: 2))?.chant.id == "te_joseph")
        #expect(ChantOfTheDay.on(day(2027, 1, 14, hour: 5))?.chant.id == "adoro_te")
        // 1 AM on 19 March is already St Joseph's feast
        if case .feast(let feast)? = ChantOfTheDay.on(day(2027, 3, 19, hour: 1))?.reason {
            #expect(feast.id == "st_joseph")
        } else {
            Issue.record("19 March at 1 AM should be the feast")
        }
    }

    @Test func everyDayOfTheYearHasAChant() {
        var date = day(2027, 1, 1)
        for _ in 0..<365 {
            #expect(ChantOfTheDay.on(date) != nil, "\(date) has no chant")
            date = calendar.date(byAdding: .day, value: 1, to: date)!
        }
    }
}
