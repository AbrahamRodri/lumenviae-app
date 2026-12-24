//
//  TogetherConnection.swift
//  Lumen Viae
//
//  The live connection of a Rosary prayed together: a Phoenix channel over
//  a WebSocket, every message `[join_ref, ref, topic, event, payload]`
//  (the API's `docs/PRAY_TOGETHER.md`). It joins, keeps the connection
//  alive, finds the server's clock, and when the connection is lost opens
//  it again until it is closed. What the messages mean is
//  `TogetherSession`'s.
//

import Foundation

// MARK: - The messages

/// One message of the channel, and how it is written and read
struct TogetherMessage {
    var joinRef: String?
    var ref: String?
    var topic: String
    var event: String
    var payload: [String: Any]

    var text: String? {
        let parts: [Any] = [joinRef ?? NSNull(), ref ?? NSNull(), topic, event, payload]
        guard JSONSerialization.isValidJSONObject(parts),
            let data = try? JSONSerialization.data(withJSONObject: parts)
        else { return nil }
        return String(decoding: data, as: UTF8.self)
    }

    init(joinRef: String?, ref: String?, topic: String, event: String, payload: [String: Any] = [:]) {
        self.joinRef = joinRef
        self.ref = ref
        self.topic = topic
        self.event = event
        self.payload = payload
    }

    init?(text: String) {
        guard let parts = try? JSONSerialization.jsonObject(with: Data(text.utf8)) as? [Any], parts.count == 5,
            let topic = parts[2] as? String, let event = parts[3] as? String
        else { return nil }
        self.init(
            joinRef: parts[0] as? String, ref: parts[1] as? String, topic: topic, event: event,
            payload: parts[4] as? [String: Any] ?? [:])
    }

    /// A part of a payload as one of the app's own types
    static func decode<Value: Decodable>(_ type: Value.Type, from part: Any?) -> Value? {
        guard let part = part as? [String: Any], let data = try? JSONSerialization.data(withJSONObject: part)
        else { return nil }
        return try? JSONDecoder().decode(type, from: data)
    }

    static func encode<Value: Encodable>(_ value: Value) -> [String: Any]? {
        guard let data = try? JSONEncoder().encode(value) else { return nil }
        return try? JSONSerialization.jsonObject(with: data) as? [String: Any]
    }
}

// MARK: - The server's clock

/// How far the server's clock is from this phone's, taken from the
/// quickest answer, whose half is the best guess at the way there
nonisolated struct TogetherClock {
    private(set) var offset = 0
    private var quickest = Int.max

    mutating func heard(server: Int, asked: Int, answered: Int) {
        let trip = answered - asked
        guard trip >= 0, trip < quickest else { return }
        quickest = trip
        offset = server - (asked + trip / 2)
    }

    /// A new connection may be a new road
    mutating func beginAgain() { quickest = Int.max }

    static var phone: Int { Int(Date().timeIntervalSince1970 * 1000) }
    var now: Int { Self.phone + offset }
}

// MARK: - TogetherConnection

final class TogetherConnection {

    enum Happened {
        /// The answer to joining
        case joined([String: Any])
        /// The server would not let this phone in
        case refused(String)
        case message(String, [String: Any])
        /// Lost, and being opened again
        case dropped
    }

    private(set) var clock = TogetherClock()

    private let topic: String
    /// What to join with, asked each time: a host joining again says where
    /// it stands by then
    private let joining: () -> [String: Any]
    private let happened: (Happened) -> Void

    private var socket: URLSessionWebSocketTask?
    private var running: Task<Void, Never>?
    private var isClosed = false
    private var isJoined = false
    private var lastRef = 0
    private var joinRef: String?
    /// The clock questions asked and not yet answered, by ref
    private var asked: [String: Int] = [:]
    private var lastHeard = 0
    private var tries = 0

    private static let session: URLSession = {
        let config = URLSessionConfiguration.app
        // Longer than the quiet between two heartbeats; a join that hangs
        // is given up on by `keepAlive`
        config.timeoutIntervalForRequest = 60
        config.waitsForConnectivity = false
        return URLSession(configuration: config)
    }()

    /// The API's own server, which a debug build may have pointed elsewhere
    static var address: URL? {
        guard var parts = URLComponents(string: APIService.baseURL) else { return nil }
        parts.scheme = parts.scheme == "http" ? "ws" : "wss"
        parts.path = "/together/websocket"
        parts.queryItems = [URLQueryItem(name: "vsn", value: "2.0.0")]
        return parts.url
    }

    init(code: String, joining: @escaping () -> [String: Any], happened: @escaping (Happened) -> Void) {
        self.topic = "together:\(code)"
        self.joining = joining
        self.happened = happened
    }

    func open() {
        guard running == nil, !isClosed else { return }
        running = Task { [weak self] in
            while !Task.isCancelled {
                guard let self, !self.isClosed else { return }
                await self.connect()
                guard !self.isClosed, !Task.isCancelled else { return }
                self.happened(.dropped)
                let wait = Self.wait(afterTries: self.tries)
                self.tries += 1
                try? await Task.sleep(for: .seconds(wait))
            }
        }
    }

    /// Longer between each try, up to ten seconds, and never two phones at
    /// quite the same moment after a deploy
    nonisolated static func wait(afterTries tries: Int) -> Double {
        min(10, 0.5 * pow(2, Double(min(tries, 5)))) * Double.random(in: 0.8...1.2)
    }

    /// Told `last` first, when there is something to say in leaving
    func close(saying last: String? = nil) {
        guard !isClosed else { return }
        isClosed = true
        let socket = socket
        let running = running
        if let last, isJoined, let text = message(last).text {
            // The socket is kept until the words have gone
            socket?.send(.string(text)) { _ in
                socket?.cancel(with: .normalClosure, reason: nil)
                running?.cancel()
            }
        } else {
            socket?.cancel(with: .goingAway, reason: nil)
            running?.cancel()
        }
    }

    /// Dropped when there is no connection: a place not sent is out of
    /// date by the time there is one, and joining again says the newest
    func send(_ event: String, _ payload: [String: Any] = [:]) {
        guard isJoined, !isClosed else { return }
        push(message(event, payload))
    }

    // MARK: - One connection

    private func message(_ event: String, _ payload: [String: Any] = [:]) -> TogetherMessage {
        lastRef += 1
        return TogetherMessage(joinRef: joinRef, ref: String(lastRef), topic: topic, event: event, payload: payload)
    }

    private func push(_ message: TogetherMessage) {
        guard let text = message.text else { return }
        socket?.send(.string(text)) { _ in }
    }

    private func connect() async {
        guard let address = Self.address else { return }
        let socket = Self.session.webSocketTask(with: address)
        self.socket = socket
        isJoined = false
        asked = [:]
        clock.beginAgain()
        lastHeard = TogetherClock.phone
        socket.resume()

        lastRef += 1
        joinRef = String(lastRef)
        push(TogetherMessage(joinRef: joinRef, ref: joinRef, topic: topic, event: "phx_join", payload: joining()))

        let beating = Task { [weak self] in await self?.keepAlive(socket) }
        defer {
            beating.cancel()
            isJoined = false
            socket.cancel(with: .goingAway, reason: nil)
        }
        while !Task.isCancelled {
            guard let heard = try? await socket.receive() else { return }
            lastHeard = TogetherClock.phone
            guard case .string(let text) = heard, let message = TogetherMessage(text: text) else { continue }
            guard take(message) else { return }
        }
    }

    /// The clock asked for a few times at first, then each minute; a
    /// heartbeat between; and a connection gone quiet given up on, which a
    /// phone that changed networks may not otherwise be told of
    private func keepAlive(_ socket: URLSessionWebSocketTask) async {
        var beat = 0
        let opened = TogetherClock.phone
        while !Task.isCancelled {
            try? await Task.sleep(for: beat < 4 ? .milliseconds(400) : .seconds(15))
            guard !Task.isCancelled else { return }
            if TogetherClock.phone - lastHeard > 40_000 || (!isJoined && TogetherClock.phone - opened > 15_000) {
                socket.cancel(with: .goingAway, reason: nil)
                return
            }
            if isJoined, beat < 4 || beat.isMultiple(of: 4) {
                let question = message("clock")
                if let ref = question.ref { asked[ref] = TogetherClock.phone }
                push(question)
            } else if beat >= 4 {
                lastRef += 1
                push(TogetherMessage(joinRef: nil, ref: String(lastRef), topic: "phoenix", event: "heartbeat"))
            }
            // Not yet in: the first questions wait for it
            if isJoined || beat >= 4 { beat += 1 } else { beat = 0 }
        }
    }

    /// - Returns: whether this connection goes on
    private func take(_ message: TogetherMessage) -> Bool {
        guard message.topic == topic else { return true }
        // Left over from a join before this one
        if let theirs = message.joinRef, theirs != joinRef { return true }

        switch message.event {
        case "phx_reply":
            let isOK = message.payload["status"] as? String == "ok"
            let answer = message.payload["response"] as? [String: Any] ?? [:]
            if message.ref == joinRef {
                guard isOK else {
                    happened(.refused(answer["reason"] as? String ?? ""))
                    return false
                }
                isJoined = true
                tries = 0
                if let server = answer["now"] as? Int {
                    clock.heard(server: server, asked: lastHeard, answered: lastHeard)
                    // A guess, for any real question to better
                    clock.beginAgain()
                }
                happened(.joined(answer))
            } else if let ref = message.ref, let when = asked.removeValue(forKey: ref), let server = answer["now"] as? Int {
                clock.heard(server: server, asked: when, answered: lastHeard)
            }
            return true
        case "phx_error", "phx_close", "lost":
            return false
        default:
            happened(.message(message.event, message.payload))
            return !isClosed
        }
    }
}
