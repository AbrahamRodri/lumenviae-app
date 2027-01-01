//
//  TabHeadPainting.swift
//  Lumen Viae
//
//  The painting behind the head of a tab's page: Prayers (the hour's),
//  Chant (today's chant's) and the Consecration (the period's). One view,
//  so the three open, frame and scroll alike (Abraham, 1 Jan 2027:
//  "improve the consecrate header with how the image and top fade and
//  works to be like the prayers and chant page so its consistent").
//
//  It begins a little below the status bar, under the page's title, and
//  dissolves in from its top edge and out at its foot, so no edge of it
//  shows. Its subject (a face, most often) is landed a fixed depth into
//  it, under the title and over the words at its foot, rather than as far
//  down as it stands in the canvas: a head near the top of a painting had
//  landed behind the title and the dark veil over it, or above the glass
//  altogether (the Magdalen at night, the crucifix of the Vexilla Regis,
//  St Joseph's eyes; "make sure that the prayers background and the chant
//  backgrounds are also framed correctly", 1 Jan 2027).
//
//  It rises with the page, one for one, and never animates doing so: an
//  animated change of the scroll's reading (a tab's turn, a page pushed
//  over it) slid the painting up under the words.
//

import SwiftUI

struct TabHeadPainting: View {
    let name: String
    /// Where its subject stands, for a painting the head has no face for
    /// (one the server hangs); see `subject(of:else:)`
    var focal: UnitPoint?
    let scroll: ChantSavedScroll
    /// How far below the status bar its foot reaches
    var height: CGFloat = Self.height
    /// How far into the painting its subject lands
    var subjectDepth: CGFloat = Self.subjectDepth

    /// The painting's foot below the status bar, on Prayers and Chant:
    /// their heroes stand over it
    static let height: CGFloat = 360

    /// How far below the status bar the painting begins: under the title's
    /// top, so the title stands on the page's own ground
    static let inset: CGFloat = 36

    /// How far into the painting its subject lands on Prayers and Chant:
    /// below the title, above the words over the painting's foot
    static let subjectDepth: CGFloat = 92

    /// Where the subject lands down the painting's frame
    private var landing: CGFloat {
        subjectDepth / max(1, height - Self.inset)
    }

    var body: some View {
        Color.clear
            .frame(maxWidth: .infinity)
            .frame(height: height)
            .background(alignment: .bottom) {
                painting
            }
            .offset(y: -scroll.rise)
            // Followed, never eased: see the file's note
            .animation(nil, value: scroll.rise)
            // Risen under the status bar it dissolves, as the page's words
            // do there (`topChromeFade`)
            .mask(
                VStack(spacing: 0) {
                    LinearGradient(colors: [.clear, .black], startPoint: .top, endPoint: .bottom)
                        .frame(height: 32)
                    Rectangle().fill(.black)
                }
            )
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }

    private var painting: some View {
        CachedAssetImage(name, focal: Self.subject(of: name, else: focal), landing: landing)
            .frame(maxWidth: .infinity)
            .frame(height: height - Self.inset)
            .clipped()
            .opacity(0.62)
            .mask(
                LinearGradient(
                    stops: [
                        .init(color: .clear, location: 0),
                        .init(color: .black, location: 0.32),
                        .init(color: .black.opacity(0.7), location: 0.68),
                        .init(color: .clear, location: 1)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
            )
            .id(name)
            .transition(.opacity)
    }

    // MARK: - Where the subject stands

    /// The subject's place in a painting, for a page's head: the server's
    /// framing for a painting it changed, else the face the head is framed
    /// on, else the framing given, else a third of the way down
    static func subject(of name: String, else given: UnitPoint? = nil) -> UnitPoint {
        if let changed = PaintingLibrary.current.focal(ofChanged: name) { return changed }
        return faces[name] ?? given ?? UnitPoint(x: 0.5, y: 0.3)
    }

    /// The face (or the figure) each head painting is framed on, 0…1 across
    /// and down the canvas: the hours' paintings on Prayers, the feasts' and
    /// the weekdays' on Chant, the periods' on the Consecration. A
    /// thumbnail's focal point frames a square and can sit elsewhere.
    static let faces: [String: UnitPoint] = [
        // Prayers: the hours
        "hour_morning": UnitPoint(x: 0.5, y: 0.19),
        "joyful_presentation": UnitPoint(x: 0.5, y: 0.35),
        "joyful_annunciation": UnitPoint(x: 0.5, y: 0.33),
        "hour_night": UnitPoint(x: 0.5, y: 0.12),
        "easter_appears_to_mary": UnitPoint(x: 0.5, y: 0.3),
        // Chant: the feasts and the weekdays
        "advent_isaiah": UnitPoint(x: 0.35, y: 0.35),
        "christmas_shepherds": UnitPoint(x: 0.55, y: 0.45),
        "devotion_guardian_angels": UnitPoint(x: 0.5, y: 0.2),
        "devotion_holy_souls": UnitPoint(x: 0.4, y: 0.35),
        "devotion_holy_trinity": UnitPoint(x: 0.5, y: 0.25),
        "devotion_st_joseph": UnitPoint(x: 0.5, y: 0.2),
        "easter_noli_me_tangere": UnitPoint(x: 0.6, y: 0.35),
        "feast_all_saints": UnitPoint(x: 0.5, y: 0.15),
        "feast_annunciation": UnitPoint(x: 0.65, y: 0.45),
        "feast_christ_the_king": UnitPoint(x: 0.5, y: 0.3),
        "feast_our_lady_of_the_rosary": UnitPoint(x: 0.35, y: 0.25),
        "glorious_ascension": UnitPoint(x: 0.5, y: 0.2),
        "glorious_assumption": UnitPoint(x: 0.5, y: 0.2),
        "glorious_pentecost": UnitPoint(x: 0.5, y: 0.3),
        "jesus_holy_name": UnitPoint(x: 0.5, y: 0.12),
        "jesus_precious_blood": UnitPoint(x: 0.5, y: 0.15),
        "luminous_eucharist": UnitPoint(x: 0.5, y: 0.3),
        "mary_immaculate_conception": UnitPoint(x: 0.5, y: 0.2),
        "mary_mater_dolorosa": UnitPoint(x: 0.45, y: 0.25),
        "mary_mount_carmel": UnitPoint(x: 0.5, y: 0.3),
        "mary_sistine_madonna": UnitPoint(x: 0.5, y: 0.25),
        "saint_john_baptist_birth": UnitPoint(x: 0.65, y: 0.55),
        "saint_michael": UnitPoint(x: 0.5, y: 0.25),
        "sorrowful_crucifixion": UnitPoint(x: 0.5, y: 0.17),
        "topic_blessed_sacrament": UnitPoint(x: 0.5, y: 0.35),
        "topic_our_lord": UnitPoint(x: 0.5, y: 0.3),
        // The Consecration: its periods (`ConsecrationPhase.heroImageName`)
        "luminous_baptism": UnitPoint(x: 0.5, y: 0.27),
        "sorrowful_agony": UnitPoint(x: 0.45, y: 0.37),
        "glorious_coronation": UnitPoint(x: 0.5, y: 0.28)
    ]
}
