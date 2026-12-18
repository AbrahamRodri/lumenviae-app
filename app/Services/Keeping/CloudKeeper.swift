//
//  CloudKeeper.swift
//  Lumen Viae
//
//  Keeps the reader's prayer the same on their iPhones, through their own
//  iCloud Drive (`docs/ai/icloud.md`). Off until they turn it on in
//  Settings. The app's server has no part in it.
//
//  On coming to the front, on leaving, and when a file arrives, it looks at
//  the phone (`KeptStore`, `KeptPreferences`, `KeptMyPrayers`), puts the
//  other phones' files together with it (`KeptLedger`), and writes this
//  phone's file. What comes from another phone is only taken up while a
//  tab's own page stands with nothing over it, never under a prayer, a
//  reader or an editor, which hold the things it would change.
//

import Foundation
import Observation
import SwiftData
import UIKit

extension Notification.Name {
    /// Another iPhone's changes have just been made to this one
    static let keptChangesArrived = Notification.Name("LumenViae.keptChangesArrived")
}

@Observable
final class CloudKeeper {

    static let shared = CloudKeeper(
        folder: ICloudKeptFolder(), phone: .app(), defaults: .standard,
        ledgerURL: URL.applicationSupportDirectory.appendingPathComponent("Keeping/ledger.json"),
        phoneID: { UIDevice.current.identifierForVendor?.uuidString })

    enum Standing: Equatable {
        /// Off, or not yet asked this launch
        case resting
        /// iCloud is signed out, or turned off for the app
        case noICloud
        /// The phone's iCloud account is not the one it was kept with:
        /// keeping has turned itself off, for this reader to decide
        case otherAccount
        case kept(Date)
    }

    private(set) var isOn: Bool
    private(set) var standing: Standing = .resting

    /// Whether a tab's own page stands with nothing open over it;
    /// ContentView says. True before it is drawn: the splash holds nothing.
    @ObservationIgnored var isAtRest = true {
        didSet { if isAtRest, !oldValue, isWaitingForRest { keepSoon() } }
    }

    @ObservationIgnored private let folder: any KeptFolder
    @ObservationIgnored private let phone: KeptPhone
    @ObservationIgnored private let defaults: UserDefaults
    @ObservationIgnored private let ledgerURL: URL
    @ObservationIgnored private let phoneID: () -> String?
    @ObservationIgnored private let now: () -> Date

    @ObservationIgnored private var running: Task<Void, Never>?
    @ObservationIgnored private var isWaitingForRest = false
    @ObservationIgnored private var watch: KeptWatch?

    static let switchKey = "cloudKeeping.isOn"

    init(
        folder: any KeptFolder, phone: KeptPhone, defaults: UserDefaults, ledgerURL: URL,
        phoneID: @escaping () -> String?, now: @escaping () -> Date = Date.init
    ) {
        self.folder = folder
        self.phone = phone
        self.defaults = defaults
        self.ledgerURL = ledgerURL
        self.phoneID = phoneID
        self.now = now
        isOn = defaults.bool(forKey: Self.switchKey)
    }

    // MARK: - The switch

    /// Turned off, this phone's file is taken out of iCloud and everything
    /// on the phone stays as it is.
    func setOn(_ on: Bool) async {
        guard on != isOn else { return }
        isOn = on
        defaults.set(on, forKey: Self.switchKey)
        standing = .resting
        if on {
            // Turned on by hand: whichever account is signed in now is meant
            await after { await self.forgetAccount() }
            await keep()
        } else {
            stopWatching()
            await after { await self.putAway() }
        }
    }

    private func stopWatching() {
        watch?.stop()
        watch = nil
    }

    private func forgetAccount() async {
        guard var ledger = KeptFiles.readLedger(at: ledgerURL) else { return }
        ledger.account = nil
        KeptFiles.saveLedger(ledger, at: ledgerURL)
    }

    private func putAway() async {
        guard !isOn, let ledger = KeptFiles.readLedger(at: ledgerURL) else { return }
        KeptFiles.saveLedger(ledger.emptied(), at: ledgerURL)
        await KeptFiles.remove(ledger.device, from: folder)
    }

    // MARK: - When

    /// The app has come to the front
    func cameForward() {
        guard isOn else { return }
        if watch == nil { watch = KeptWatch { [weak self] in self?.keepSoon() } }
        keepSoon()
    }

    /// The app is leaving: what was prayed goes to iCloud now, with the few
    /// seconds iOS gives
    func wentBack() {
        guard isOn else { return }
        let application = UIApplication.shared
        var leave = UIBackgroundTaskIdentifier.invalid
        func end() {
            guard leave != .invalid else { return }
            application.endBackgroundTask(leave)
            leave = .invalid
        }
        leave = application.beginBackgroundTask(withName: "Keeping in iCloud") { end() }
        Task {
            await keep()
            end()
        }
    }

    private func keepSoon() { Task { await keep() } }

    /// One exchange with iCloud. Asked again while one is running, another
    /// follows it.
    func keep() async {
        await after { await self.exchange() }
    }

    /// Runs the work once everything asked before it is done, so no two
    /// ever hold the ledger at once
    private func after(_ work: @escaping () async -> Void) async {
        let before = running
        let task = Task {
            await before?.value
            await work()
        }
        running = task
        await task.value
    }

    // MARK: - The exchange

    private func exchange() async {
        // Before the phone's first unlock its stores read as empty
        guard isOn, phone.isReadable() else { return }
        let account = folder.account
        guard account != nil, let found = await KeptFiles.read(from: folder, ledger: ledgerURL), isOn else {
            if isOn { standing = .noICloud }
            return
        }

        var ledger = found.ledger ?? KeptLedger()
        let phoneName = phoneID()
        if ledger.phone != nil, ledger.phone != phoneName {
            // Restored from another iPhone's backup: that one keeps its
            // file, and this one begins its own
            ledger.device = UUID()
            ledger.written = nil
        } else if let known = ledger.account, !folder.isSignedIn(as: known) {
            isOn = false
            defaults.set(false, forKey: Self.switchKey)
            standing = .otherAccount
            stopWatching()
            KeptFiles.saveLedger(ledger.emptied(), at: ledgerURL)
            return
        }
        ledger.phone = phoneName
        ledger.account = account

        // From here to the write, on the main actor and without a pause:
        // nothing on the phone can change between looking and writing
        guard let before = try? phone.snapshot(for: &ledger) else { return }
        ledger.capture(before, now: now())

        isWaitingForRest = !isAtRest || phone.isBusy()
        if !isWaitingForRest { takeUp(found.files, into: &ledger, over: before) }

        guard await KeptFiles.write(ledger, to: folder, ledger: ledgerURL) else { return }
        if !isWaitingForRest { phone.prayers.store.wasSetAside = false }
        // Turned off meanwhile: what was just written is taken away again
        // by the work waiting behind this
        guard isOn else { return }
        standing = .kept(now())
        await exchangePhotos(ledger, isWhole: found.waiting + found.broken + found.newer == 0 && !isWaitingForRest)
    }

    private func takeUp(_ files: [KeptFile], into ledger: inout KeptLedger, over before: LocalSnapshot) {
        var together = ledger
        for file in files { together.merge(file.records) }
        let changes = together.changes(against: before)
        guard !changes.isEmpty else {
            ledger = together
            return
        }
        do {
            try phone.make(changes, together)
            together.settle(try phone.snapshot(for: &together))
            // What joining twins changes is this phone's own doing, and
            // goes to the others as any change does
            if try phone.tidy() { together.capture(try phone.snapshot(for: &together), now: now()) }
            ledger = together
            NotificationCenter.default.post(name: .keptChangesArrived, object: nil)
        } catch {
            // Nothing was saved to the store: this phone's own changes go
            // out, and the others' are tried again next time
        }
    }

    private func exchangePhotos(_ ledger: KeptLedger, isWhole: Bool) async {
        let names = (ledger.standing(.myPrayer) + ledger.standing(.myPlaylist))
            .compactMap { $0.fields?["art"]?.text }.filter(UserPhotoStore.isPhoto)
        let came = await KeptFiles.exchangePhotos(
            named: Set(names), in: phone.photos, with: folder, removingOthers: isWhole)
        if !came.isEmpty { NotificationCenter.default.post(name: .keptChangesArrived, object: nil) }
    }
}

// MARK: - KeptPhone

/// This phone's side of it: its stores looked at together, and changed.
/// A test hands stores of its own.
struct KeptPhone {
    let store: KeptStore
    let storeID: () -> String?
    let preferences: KeptPreferences
    let prayers: KeptMyPrayers
    /// How long the app has been on the phone
    let since: () -> Date
    let isReadable: () -> Bool
    /// Whether something stands over the app that only UIKit knows of
    let isBusy: () -> Bool

    var photos: URL { prayers.store.photosDirectory }

    static func app() -> KeptPhone {
        let container = appApp.modelContainer
        return KeptPhone(
            store: KeptStore(context: container.mainContext),
            storeID: { KeptStore.storeID(of: container) },
            preferences: .app(),
            prayers: KeptMyPrayers(store: .shared),
            since: {
                // The app's folder is as old as the app is on this phone
                (try? URL.documentsDirectory.resourceValues(forKeys: [.creationDateKey]))?.creationDate ?? Date()
            },
            isReadable: { UIApplication.shared.isProtectedDataAvailable },
            isBusy: { ContentView.isPresentingSheet })
    }

    /// The phone as it stands, with what could not be read set apart, and
    /// the ledger told which stores it now describes
    func snapshot(for ledger: inout KeptLedger) throws -> LocalSnapshot {
        var local = LocalSnapshot()
        local.since = since()

        if let id = storeID() {
            if let known = ledger.storeID, known != id { local.madeAnew.formUnion(KeptStore.kinds) }
            ledger.storeID = id
            local.records += try store.records()
        } else {
            local.unread.formUnion(KeptStore.kinds)
        }

        if let known = ledger.preferencesID, preferences.marker() != known {
            local.madeAnew.formUnion(KeptPreferences.kinds)
        }
        ledger.preferencesID = preferences.mark()
        local.records += preferences.records()

        if prayers.store.canWrite {
            if prayers.store.wasSetAside { local.madeAnew.formUnion(KeptMyPrayers.kinds) }
            local.records += prayers.records()
        } else {
            local.unread.formUnion(KeptMyPrayers.kinds)
        }
        return local
    }

    /// The store first: it alone can refuse, and then nothing is changed
    func make(_ changes: [KeptChange], _ ledger: KeptLedger) throws {
        try store.make(changes)
        preferences.make(changes, ledger: ledger)
        prayers.make(changes)
    }

    func tidy() throws -> Bool { try store.joinTwinConsecrations() }
}

// MARK: - KeptWatch

/// Hears a file arrive in the app's iCloud folder while the app is open.
/// Our own writes are heard too; they change nothing, so it ends there.
private final class KeptWatch {
    private let query = NSMetadataQuery()
    private var observers: [NSObjectProtocol] = []
    private var pending: Task<Void, Never>?

    init(onArrival: @escaping () -> Void) {
        query.searchScopes = [NSMetadataQueryUbiquitousDataScope]
        query.predicate = NSPredicate(format: "%K LIKE '*.json'", NSMetadataItemFSNameKey)
        for name in [Notification.Name.NSMetadataQueryDidFinishGathering, .NSMetadataQueryDidUpdate] {
            observers.append(
                NotificationCenter.default.addObserver(forName: name, object: query, queue: .main) { [weak self] _ in
                    MainActor.assumeIsolated {
                        // An upload reports itself many times over
                        self?.pending?.cancel()
                        self?.pending = Task {
                            try? await Task.sleep(for: .seconds(2))
                            if !Task.isCancelled { onArrival() }
                        }
                    }
                })
        }
        query.start()
    }

    func stop() {
        pending?.cancel()
        query.stop()
        observers.forEach(NotificationCenter.default.removeObserver)
    }
}
