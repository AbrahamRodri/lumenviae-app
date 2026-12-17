//
//  PaintingThumbnail.swift
//  Lumen Viae
//
//  A painting made small, as a JPEG, for the places outside the app that
//  cannot read the app's paintings themselves: the Lock Screen's Rosary
//  and the daily reminder.
//

import UIKit

nonisolated enum PaintingThumbnail {

    /// The painting `name` with its longest side `pixels` long (never made
    /// larger), as a JPEG; nil when the painting cannot be found
    static func jpeg(named name: String, longestSide pixels: CGFloat, quality: CGFloat = 0.8) -> Data? {
        guard let image = PaintingSource.image(named: name) else { return nil }
        let longest = max(image.size.width * image.scale, image.size.height * image.scale)
        guard longest > 0 else { return nil }
        let scale = min(1, pixels / longest)
        let size = CGSize(
            width: (image.size.width * image.scale * scale).rounded(),
            height: (image.size.height * image.scale * scale).rounded())
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = true
        let small = UIGraphicsImageRenderer(size: size, format: format).image { _ in
            image.draw(in: CGRect(origin: .zero, size: size))
        }
        return small.jpegData(compressionQuality: quality)
    }
}
