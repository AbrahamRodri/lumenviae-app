//
//  RosaryInvitation.swift
//  Lumen Viae
//
//  A Rosary shared so that others pray it too: these mysteries, this form
//  or meditation set, and, when the sender chooses, the intention and an
//  hour to pray it together. It is only a link:
//
//    https://www.lumenviae.org/pray-together/joyful/scriptural#for=...&at=...&live=...
//
//  The mysteries and the form are its path. The intention, the hour and
//  the code of a Rosary prayed together live (`TogetherSession`) are its fragment, which no browser sends to a server, so the website
//  never receives them; its page reads them in the reader's own browser.
//  There is no account, nothing is stored and nobody is counted.
//
//  With the app the link is a universal link and opens the Rosary's own
//  page (`RosaryInvitationView`); `lumenviae://pray-together/...` is the
//  same link for the app's own use. Anyone can write one, so every part
//  is checked as it is read, and a part that fails is left out: the link
//  then opens the plain page. The website reads it by the same rules
//  (the API's `docs/PUBLIC_SITE.md`, "The invitation"): change both
//  together.
//

import Foundation

nonisolated struct RosaryInvitation: Hashable {

    /// The form to pray, as the path names it
    enum Form: Hashable {
        case scriptural
        /// The Audio Rosary
        case aloud
        /// The set the app carries for these mysteries, which the server
        /// does not know
        case bundled
        /// One of the server's meditation sets
        case set(Int)

        /// A meditation set by its id: the app's own have none above zero
        init(setID: Int) { self = setID > 0 ? .set(setID) : .bundled }

        init?(_ word: String) {
            switch word {
            case "scriptural": self = .scriptural
            case "aloud": self = .aloud
            case "app": self = .bundled
            default:
                // Digits alone: Int reads "+7" too
                guard word.count <= 9, word.allSatisfy({ $0.isASCII && $0.isNumber }),
                    let id = Int(word), id > 0
                else { return nil }
                self = .set(id)
            }
        }

        var word: String {
            switch self {
            case .scriptural: "scriptural"
            case .aloud: "aloud"
            case .bundled: "app"
            case .set(let id): String(id)
            }
        }
    }

    /// Nil when a link named mysteries the app does not know
    var category: MysteryCategory?
    /// Nil when a link named no form the app knows
    var form: Form?
    var intention: String? = nil
    /// The hour to pray it together
    var time: Date? = nil
    /// The code of a Rosary led live from another phone (`TogetherCode`):
    /// the link joins it. An app older than this leaves the part out and
    /// opens the same Rosary to pray alone
    var live: String? = nil

    // MARK: - The link

    static let host = "www.lumenviae.org"
    static let path = "pray-together"

    /// The link to send. Nil only for an invitation read from a link that
    /// named nothing, which nobody sends on.
    var url: URL? { link(scheme: "https", host: Self.host) }

    /// The same for the app's own scheme, which a reminder keeps
    var appURL: URL? { link(scheme: "lumenviae", host: nil) }

    private func link(scheme: String, host: String?) -> URL? {
        guard let category, let form else { return nil }
        let start = host.map { "\(scheme)://\($0)/" } ?? "\(scheme)://"
        var parts: [String] = []
        if let words = RosaryIntention.forLink(intention)?.addingPercentEncoding(withAllowedCharacters: Self.plain) {
            parts.append("for=\(words)")
        }
        if let time { parts.append("at=\(Int(time.timeIntervalSince1970))") }
        if let live { parts.append("live=\(live)") }
        let fragment = parts.isEmpty ? "" : "#" + parts.joined(separator: "&")
        return URL(string: "\(start)\(Self.path)/\(category.rawValue)/\(form.word)\(fragment)")
    }

    /// What needs no encoding in the fragment: less than the standard
    /// allows, so a messenger that finds links in text never ends one early
    private static let plain = CharacterSet(
        charactersIn: "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_")

    // MARK: - Reading one

    /// How far ahead an hour may be, and how long after it the link still
    /// names it
    static let furthest: TimeInterval = 366 * 24 * 3600
    static let longestPast: TimeInterval = 24 * 3600

    /// Longer than any the app writes: 200 scalars at twelve characters
    private static let longestFragment = 2600

    /// Reads a link. Nil when it is not an invitation at all; an
    /// invitation with a part missing when that part could not be read.
    init?(url: URL, now: Date = Date()) {
        guard let parts = URLComponents(url: url, resolvingAgainstBaseURL: false) else { return nil }
        var words = parts.path.split(separator: "/").map(String.init)
        switch parts.scheme?.lowercased() {
        case "https":
            guard let host = parts.host?.lowercased(), host == Self.host || host == "lumenviae.org" else { return nil }
        case "lumenviae":
            if let host = parts.host, !host.isEmpty { words.insert(host, at: 0) }
        default:
            return nil
        }
        guard words.first?.lowercased() == Self.path else { return nil }

        category = words.count == 3 ? MysteryCategory(rawValue: words[1].lowercased()) : nil
        form = words.count == 3 ? Form(words[2].lowercased()) : nil

        guard let fragment = parts.percentEncodedFragment, fragment.utf8.count <= Self.longestFragment else { return }
        var values: [String: String] = [:]
        for pair in fragment.split(separator: "&") {
            let halves = pair.split(separator: "=", maxSplits: 1).map(String.init)
            guard halves.count == 2, values[halves[0]] == nil else { continue }
            values[halves[0]] = halves[1]
        }
        intention = RosaryIntention.received(values["for"]?.removingPercentEncoding)
        time = values["at"].flatMap { Self.hour($0, now: now) }
        // The app's own bundled meditations have no recording to keep in step
        live = form == .bundled ? nil : values["live"].flatMap { TogetherCode.isCode($0) ? $0 : nil }
    }

    init(category: MysteryCategory?, form: Form?, intention: String? = nil, time: Date? = nil, live: String? = nil) {
        self.category = category
        self.form = form
        self.intention = intention
        self.time = time
        self.live = live
    }

    private static func hour(_ text: String, now: Date) -> Date? {
        guard text.count == 10, text.allSatisfy({ $0.isASCII && $0.isNumber }), let seconds = TimeInterval(text)
        else { return nil }
        let date = Date(timeIntervalSince1970: seconds)
        return (-longestPast...furthest).contains(date.timeIntervalSince(now)) ? date : nil
    }
}

// MARK: - The words sent with it

extension RosaryInvitation {

    /// "Friday, December 18 at 7:00 PM"
    @MainActor
    static func words(for time: Date) -> String {
        time.formatted(.dateTime.weekday(.wide).month(.wide).day().hour().minute())
    }

    /// The message over the link. The hour names its time zone, since a
    /// friend may be in another; the page and the app give theirs.
    @MainActor
    var message: String? {
        guard let url, let category else { return nil }
        let line: String
        if let time {
            let hour = time.formatted(.dateTime.weekday(.wide).month(.wide).day().hour().minute().timeZone())
            line = String(
                localized: "Pray the \(category.devotionTitle) with me on \(hour).",
                comment: "Invitation to pray together, the message sent with its link: the name of the mysteries, then the day and the hour with its time zone")
        } else {
            line = String(
                localized: "Pray the \(category.devotionTitle) with me.",
                comment: "Invitation to pray together, the message sent with its link: the name of the mysteries")
        }
        return "\(line)\n\(url.absoluteString)"
    }
}
