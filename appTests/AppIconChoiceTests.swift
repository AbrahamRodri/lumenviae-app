//
//  AppIconChoiceTests.swift
//  Lumen Viae Tests
//
//  Which alternate app icon a launch leaves alone: the one the picker
//  offers and the App Store's test icon stay; an alternate from before
//  the picker's two icons goes back to the primary.
//

import Testing
@testable import app

@MainActor
struct AppIconChoiceTests {

    @Test func theIconThePickerOffersIsKept() {
        #expect(AppIconPickerRows.offeredAlternates == ["AppIconNativity"])
        #expect(appApp.keepsAlternateIcon("AppIconNativity"))
    }

    @Test func theStoreTestIconIsKept() {
        #expect(appApp.keepsAlternateIcon("AppIconGilded"))
    }

    @Test func anIconNoLongerOfferedIsPutBack() {
        for name in ["AppIconMarianBlue", "AppIconMidnight", "AppIconSorrowful", "AppIconVellum"] {
            #expect(!appApp.keepsAlternateIcon(name))
        }
    }
}
