//
//  TogetherSession.swift
//  Lumen Viae
//
//  A Rosary prayed together, as this phone has it: leading it, or
//  following whoever leads. The player (`SpokenRosaryPlayer`) tells it
//  where the host stands or asks it where to go; the waiting page and the
//  prayer screens read how it stands. There are no names and no account:
//  the host sees how many are praying, and the link is the way in.
//
//  Losing the connection never stops a Rosary. A guest prays on by the
//  same recordings and is put right when the host is heard again.
//

import Foundation

@Observable
final class TogetherSession {

    /// The one this phone is in
    private(set) static var current: TogetherSession?

    enum Role { case host, guest }

    enum Closed: Equatable {
        /// The host ended it, or it is over
        case ended
        /// Twenty are praying already
        case full
    }

    // MARK: - State

    let role: Role
    let category: MysteryCategory
    let form: RosaryInvitation.Form
    let code: String

    private(set) var rosary: TogetherRosary?
    /// Where the host is; nil until the Rosary begins
    private(set) var place: TogetherPlace?
    /// How many follow, as the host is told
    private(set) var people = 0
    private(set) var hostIsHere = true
    private(set) var isConnected = false
    private(set) var closed: Closed?

    /// The Rosary is over for this phone, prayed to its end
    private(set) var isPrayed = false

    var hasBegun: Bool { place != nil }

    /// The host moves this phone's Rosary
    var isFollowing: Bool { role == .guest && closed == nil && Self.current === self }
    var isLeading: Bool { role == .host && closed == nil && Self.current === self }

    /// The host left before the last Amen, and the guest is still praying
    var hostHasLeft: Bool { role == .guest && closed == .ended && place?.finished != true && !isPrayed }

    // MARK: - What the player listens for

    @ObservationIgnored var onPlace: (() -> Void)?
    @ObservationIgnored var onSpeed: (() -> Void)?
    /// Another voice, or other prayers after the Rosary
    @ObservationIgnored var onNewScript: (() -> Void)?

    // MARK: - Beginning

    @ObservationIgnored private let key: String?
    @ObservationIgnored private var connection: TogetherConnection?
    /// When a guest that was in was first told there is no such Rosary: a
    /// deploy forgets every one until its host's phone opens it again
    @ObservationIgnored private var missingSince: Date?
    private static let patience: TimeInterval = 180

    private init(role: Role, category: MysteryCategory, form: RosaryInvitation.Form, code: String, key: String?) {
        self.role = role
        self.category = category
        self.form = form
        self.code = code
        self.key = key
    }

    /// Opens a Rosary for others to join
    static func lead(category: MysteryCategory, form: RosaryInvitation.Form) -> TogetherSession {
        let key = TogetherCode.newKey()
        let session = TogetherSession(
            role: .host, category: category, form: form, code: TogetherCode.code(for: key), key: key)
        session.rosary = session.choicesNow(extras: UserSettings.shared.closingExtras)
        return session.begun()
    }

    /// Joins the Rosary a link names
    static func follow(category: MysteryCategory, form: RosaryInvitation.Form, code: String) -> TogetherSession {
        TogetherSession(role: .guest, category: category, form: form, code: code, key: nil).begun()
    }

    private func begun() -> TogetherSession {
        Self.current?.leave()
        Self.current = self
        connect()
        return self
    }

    private func connect() {
        let connection = TogetherConnection(
            code: code,
            joining: { [weak self] in self?.joining ?? [:] },
            happened: { [weak self] in self?.took($0) })
        self.connection = connection
        connection.open()
    }

    /// The link to send
    var invitation: RosaryInvitation {
        RosaryInvitation(category: category, form: form, live: code)
    }

    private var joining: [String: Any] {
        guard role == .host, let key else { return [:] }
        var payload: [String: Any] = ["key": key]
        payload["rosary"] = rosary.flatMap { TogetherMessage.encode($0) }
        payload["place"] = placeNow.flatMap { TogetherMessage.encode($0) }
        return payload
    }

    var serverNow: Int { connection?.clock.now ?? TogetherClock.phone }

    // MARK: - Leading

    /// The host's own choices, as they stand; `voice` when the Rosary is
    /// said in another than the one chosen (a guest who now leads)
    private func choicesNow(extras: [RosaryClosingExtra], voice: String? = nil) -> TogetherRosary {
        TogetherRosary(
            category: category.rawValue, form: form.word,
            voice: voice ?? NarrationVoiceCatalog.shared.chosenSlug,
            rate: AudioService.shared.appRate,
            // The chaplet has none
            extras: category == .sevenSorrows ? [] : extras.map(\.rawValue))
    }

    /// BEGIN: the guests' phones open the Rosary and fetch its recordings
    /// while the host's does
    func begin() {
        guard isLeading, place == nil else { return }
        tell(TogetherPlace(
            step: 0, mystery: 0, bead: 0, kind: SpokenSegment.Kind.prayer("sign_of_cross").key,
            at: 0, playing: false, finished: false, asOf: serverNow))
    }

    /// Where this phone's Rosary stands, from its player, with the prayers
    /// its script ends on. A voice or a speed changed since goes first.
    func tell(
        _ step: SpokenStep, at: Double, playing: Bool, finished: Bool, extras: [RosaryClosingExtra],
        voice: String? = nil
    ) {
        guard isLeading else { return }
        let choices = choicesNow(extras: extras, voice: voice)
        if choices != rosary {
            rosary = choices
            if let payload = TogetherMessage.encode(choices) { connection?.send("rosary", payload) }
        }
        tell(TogetherPlace(
            step: step.index, mystery: step.mystery, bead: step.bead, kind: step.kind ?? "",
            at: at.isFinite ? min(max(0, at), 7200) : 0, playing: playing, finished: finished, asOf: serverNow))
    }

    private func tell(_ place: TogetherPlace) {
        self.place = place
        if let payload = TogetherMessage.encode(place) { connection?.send("place", payload) }
    }

    /// The last place told, brought up to now, for a phone joining again
    private var placeNow: TogetherPlace? {
        guard var place else { return nil }
        let now = serverNow
        place.at = min(place.reached(at: now, rate: rosary?.rate ?? 1), 7200)
        place.asOf = now
        return place
    }

    /// How far off the last word to the guests is, the voice being at `at`
    func drift(at: Double) -> Double {
        guard let place else { return 0 }
        return abs(place.reached(at: serverNow, rate: rosary?.rate ?? 1) - at)
    }

    var sinceTold: TimeInterval {
        place.map { Double(serverNow - $0.asOf) / 1000 } ?? 0
    }

    // MARK: - Leaving

    /// Prayed to its end on this phone. A host says nothing in going: the
    /// guests' last prayer may still be sounding, and an end told then
    /// would hand them the controls a breath before their Amen.
    func prayed() {
        isPrayed = true
        close(telling: false)
    }

    /// Leaves it; the host's leaving ends it for everyone
    func leave() { close(telling: true) }

    private func close(telling: Bool) {
        connection?.close(saying: telling && role == .host && closed == nil ? "end" : nil)
        connection = nil
        isConnected = false
        onPlace = nil
        onSpeed = nil
        onNewScript = nil
        if Self.current === self { Self.current = nil }
    }

    // MARK: - What the server says

    private func took(_ happened: TogetherConnection.Happened) {
        guard Self.current === self, closed == nil else { return }
        switch happened {
        case .joined(let answer):
            isConnected = true
            missingSince = nil
            people = answer["people"] as? Int ?? people
            if role == .guest {
                hostIsHere = answer["host"] as? Bool ?? true
                heard(rosary: answer["rosary"])
                // The same place still: a guest who went on alone while out
                // of reach comes back to it
                if !heard(place: answer["place"]), hostIsHere { onPlace?() }
            } else {
                // Whatever was done while joining went unheard
                if let rosary, let payload = TogetherMessage.encode(rosary) { connection?.send("rosary", payload) }
                if let place = placeNow, let payload = TogetherMessage.encode(place) { connection?.send("place", payload) }
            }
        case .refused(let reason):
            isConnected = false
            refused(reason)
        case .dropped:
            isConnected = false
        case .message(let event, let payload):
            switch event {
            case "people": people = payload["count"] as? Int ?? people
            case "host" where role == .guest: hostIsHere = payload["here"] as? Bool ?? true
            case "rosary" where role == .guest: heard(rosary: payload)
            case "place" where role == .guest: heard(place: payload)
            case "ended": close(.ended)
            default: break
            }
        }
    }

    /// The connection tries again by itself unless it is closed here
    private func refused(_ reason: String) {
        guard role == .guest else { return }
        switch reason {
        case "full", "ended":
            let over: Closed = reason == "full" ? .full : .ended
            // One this phone was never in is over. One it was in may only
            // be waiting for its host's phone after a deploy, or still be
            // counting this phone's own lost connection
            guard rosary != nil else { return close(over) }
            let since = missingSince ?? Date()
            missingSince = since
            if Date().timeIntervalSince(since) > Self.patience { close(over) }
        default:
            break
        }
    }

    private func close(_ reason: Closed) {
        closed = reason
        isConnected = false
        connection?.close()
        connection = nil
    }

    private func heard(rosary part: Any?) {
        guard let new = TogetherMessage.decode(TogetherRosary.self, from: part), new != rosary else { return }
        let old = rosary
        rosary = new
        guard let old else { return }
        if new.needsNewScript(after: old) { onNewScript?() } else { onSpeed?() }
    }

    /// - Returns: whether it was a place not heard before
    @discardableResult
    private func heard(place part: Any?) -> Bool {
        guard let new = TogetherMessage.decode(TogetherPlace.self, from: part), new != place else { return false }
        place = new
        onPlace?()
        return true
    }

    #if DEBUG
    /// For tests and pictures: a session that never opens a connection
    static func still(
        _ role: Role, category: MysteryCategory = .joyful, form: RosaryInvitation.Form = .aloud,
        rosary: TogetherRosary? = nil, people: Int = 0
    ) -> TogetherSession {
        let session = TogetherSession(
            role: role, category: category, form: form, code: String(repeating: "a", count: TogetherCode.length), key: nil)
        session.rosary = rosary ?? session.choicesNow(extras: [])
        session.people = people
        session.isConnected = true
        current = session
        return session
    }

    /// As if the server had said it
    func pretend(_ happened: TogetherConnection.Happened) { took(happened) }
    #endif
}
