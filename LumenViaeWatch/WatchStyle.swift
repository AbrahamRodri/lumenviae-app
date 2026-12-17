//
//  WatchStyle.swift
//  Lumen Viae on Apple Watch
//
//  The app's look on the wrist: gold and cream on black, Cinzel for names
//  and EB Garamond for words, as the widgets have it.
//

import CoreText
import SwiftUI

enum WatchColors {
    static let gold = Color(red: 0xE3 / 255, green: 0xBC / 255, blue: 0x5B / 255)
    static let cream = Color(red: 0xF2 / 255, green: 0xEF / 255, blue: 0xE6 / 255)
    static let muted = Color(red: 0xA3 / 255, green: 0xA3 / 255, blue: 0xBA / 255)
    static let ink = Color(red: 0x0B / 255, green: 0x0B / 255, blue: 0x14 / 255)
}

enum WatchFonts {
    private static let registered: Void = {
        for name in ["Cinzel-Regular", "Cinzel-SemiBold", "EBGaramond-Regular", "EBGaramond-Italic"] {
            if let url = Bundle.main.url(forResource: name, withExtension: "ttf") {
                CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
            }
        }
    }()

    static func name(_ size: CGFloat, _ style: Font.TextStyle = .headline) -> Font {
        _ = registered
        return .custom("Cinzel-Regular", size: size, relativeTo: style)
    }

    static func words(_ size: CGFloat, _ style: Font.TextStyle = .body) -> Font {
        _ = registered
        return .custom("EBGaramond-Regular", size: size, relativeTo: style)
    }

    static func italic(_ size: CGFloat, _ style: Font.TextStyle = .caption) -> Font {
        _ = registered
        return .custom("EBGaramond-Italic", size: size, relativeTo: style)
    }
}

/// The page's one act, in gold
struct GoldButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(WatchFonts.name(16))
            .foregroundStyle(WatchColors.ink)
            .frame(maxWidth: .infinity, minHeight: 44)
            .background(WatchColors.gold.opacity(configuration.isPressed ? 0.7 : 1), in: Capsule())
    }
}
