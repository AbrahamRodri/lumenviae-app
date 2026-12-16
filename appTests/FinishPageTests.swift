//
//  FinishPageTests.swift
//  appTests
//
//  The finish page's mark and words.
//

import SwiftUI
import Testing
import UIKit

@testable import app

@MainActor
struct FinishPageTests {

    /// The mark drawn from paths, so it can draw itself, is the logo: it
    /// differs from the launch screen's art at the same size by an edge's
    /// antialiasing, far less than the same mark set one point aside
    @Test func theMarkIsTheLogosOwnArt() throws {
        let art = try #require(UIImage(named: "LaunchMark"))
        let original = try pixels(
            Image(uiImage: art).resizable().frame(width: LogoMark.size.width, height: LogoMark.size.height))
        let mark = try difference(original, pixels(LogoMark()))
        let aside = try difference(original, pixels(LogoMark().offset(x: 1)))
        #expect(mark < 2)
        #expect(aside > mark * 3)
    }

    /// The mean difference of two pictures, a byte at a time
    private func difference(_ one: [UInt8], _ other: [UInt8]) throws -> Double {
        try #require(one.count == other.count)
        return Double(zip(one, other).reduce(0) { $0 + abs(Int($1.0) - Int($1.1)) }) / Double(one.count)
    }

    @Test func everySetIsNamedWithItsArticle() {
        #expect(MysteryCategory.joyful.devotionTitleWithArticle == "The Joyful Mysteries")
        #expect(MysteryCategory.sevenSorrows.devotionTitleWithArticle == "The Seven Sorrows of Mary")
    }

    /// Every set has a first painting to stand behind the page
    @Test(arguments: MysteryCategory.allCases)
    func everySetHasAFirstPainting(_ category: MysteryCategory) throws {
        let name = try #require(Constants.mysteryImageURL(category: category.rawValue, index: 0))
        #expect(PaintingSource.exists(name))
    }

    /// The view over black, as 8-bit RGBA
    private func pixels(_ view: some View) throws -> [UInt8] {
        let renderer = ImageRenderer(content: view.background(Color.black))
        renderer.scale = 2
        let image = try #require(renderer.cgImage)
        var bytes = [UInt8](repeating: 0, count: image.width * image.height * 4)
        let context = try #require(
            CGContext(
                data: &bytes, width: image.width, height: image.height, bitsPerComponent: 8,
                bytesPerRow: image.width * 4, space: CGColorSpace(name: CGColorSpace.sRGB)!,
                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue))
        context.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
        return bytes
    }
}
