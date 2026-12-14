//
//  AppBuild.swift
//  Lumen Viae
//
//  Which build this is: one somebody prays with, or one being tested.
//

import Foundation
import StoreKit

nonisolated enum AppBuild {

    /// Whether what this build reports should be left out of the server's
    /// counts: a debug build, a simulator's, or one from TestFlight or App
    /// Review. Never the App Store's, whose reports would then be lost
    /// with nothing to say so: with no answer from the App Store about
    /// where the app came from, it counts as a real one.
    static func isTest() async -> Bool {
        #if DEBUG || targetEnvironment(simulator)
            return true
        #else
            guard let environment = await storeEnvironment() else { return false }
            return environment == .sandbox || environment == .xcode
        #endif
    }

    /// Where the App Store says this copy came from: the sandbox on
    /// TestFlight. Nil with no answer.
    static func storeEnvironment() async -> AppStore.Environment? {
        guard let result = try? await AppTransaction.shared else { return nil }
        switch result {
        case .verified(let transaction), .unverified(let transaction, _):
            return transaction.environment
        }
    }
}
