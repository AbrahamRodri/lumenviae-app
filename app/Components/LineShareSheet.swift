//
//  LineShareSheet.swift
//  Lumen Viae
//
//  One line of a meditation or a prayer, on its painting, shared as a
//  picture. The reader turns through the lines and shares the one they
//  want; what leaves the app is exactly the card they saw. The books'
//  passages have their own card (`PassageShareSheet`), since a passage is
//  chosen on the page.
//

import SwiftUI

/// What can be shared as a picture from the page on screen
struct LineShare: Identifiable {
    let lines: [String]
    /// The mystery's or the prayer's name, under the line
    let name: String
    /// Who wrote it, where the app names them
    let byline: String?
    let painting: UIImage?
    var focal: UnitPoint = .center

    var id: String { name }

    /// Nil where there is no line short enough to stand on a picture
    init?(text: String, name: String, byline: String? = nil, painting: UIImage?, focal: UnitPoint = .center) {
        let lines = ShareLines.lines(of: text)
        guard !lines.isEmpty else { return nil }
        self.lines = lines
        self.name = name
        self.byline = byline
        self.painting = painting
        self.focal = focal
    }
}

struct LineShareSheet: View {

    let share: LineShare

    @State private var index = 0
    @State private var rendered: UIImage?

    private var line: String { share.lines[min(index, share.lines.count - 1)] }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 0) {
                SheetHeader(
                    title: String(
                        localized: "Share a Line", comment: "Sheet that shares one line of a meditation or prayer as a picture: title"))

                VStack(spacing: 18) {
                    card
                        .contentShape(Rectangle())
                        .gesture(turn)
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel(Text(verbatim: "\(line) \(share.name)"))
                        .accessibilityAdjustableAction { direction in
                            move(direction == .increment ? 1 : -1)
                        }

                    if share.lines.count > 1 { chooser }

                    if let rendered {
                        ShareLink(
                            item: Image(uiImage: rendered),
                            preview: SharePreview(share.name, image: Image(uiImage: rendered))
                        ) {
                            Text("SHARE")
                                .font(AppFonts.labelFont(11))
                                .tracking(1.8)
                                .foregroundColor(AppColors.background)
                                .frame(maxWidth: .infinity)
                                .frame(minHeight: 48)
                                .background(Capsule().fill(AppColors.goldCTAGradient))
                                .contentShape(Capsule())
                        }
                        .buttonStyle(GoldCTAButtonStyle())
                    }

                    Spacer(minLength: 24)
                }
                .padding(.horizontal, SheetMetrics.gutter)
            }
        }
        .sheetGround()
        .task(id: index) { render() }
    }

    private var card: some View {
        LineShareCard(share: share, line: line)
            .frame(width: LineShareCard.width)
            .frame(maxWidth: .infinity)
            .id(index)
            .transition(.opacity)
    }

    private var chooser: some View {
        HStack {
            turnButton(
                "ph-caret-left", step: -1,
                label: String(localized: "The line before", comment: "Share a Line sheet, VoiceOver: button to the previous line"))
            Spacer()
            Text("\(index + 1) of \(share.lines.count)", comment: "Share a Line sheet: which line of how many")
                .font(AppFonts.italicFont(14))
                .foregroundColor(AppColors.textSecondary)
                .accessibilityHidden(true)
            Spacer()
            turnButton(
                "ph-caret-right", step: 1,
                label: String(localized: "The next line", comment: "Share a Line sheet, VoiceOver: button to the next line"))
        }
        .frame(width: LineShareCard.width)
    }

    private func turnButton(_ icon: String, step: Int, label: String) -> some View {
        let open = share.lines.indices.contains(index + step)
        return Button { move(step) } label: {
            AppIcon(icon, size: 16)
                .foregroundColor(AppColors.gold)
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(!open)
        .opacity(open ? 1 : 0.3)
        .accessibilityLabel(label)
    }

    private var turn: some Gesture {
        DragGesture(minimumDistance: 24)
            .onEnded { drag in
                guard abs(drag.translation.width) > abs(drag.translation.height) else { return }
                move(drag.translation.width < 0 ? 1 : -1)
            }
    }

    private func move(_ step: Int) {
        guard share.lines.indices.contains(index + step) else { return }
        withAnimation(Motion.crossfade) { index += step }
    }

    private func render() {
        let renderer = ImageRenderer(
            content: LineShareCard(share: share, line: line).frame(width: LineShareCard.width))
        renderer.scale = 3
        rendered = renderer.uiImage
    }
}

/// The picture: the painting dissolving into the app's ground, the line,
/// and whose it is. Drawn at one size whatever the phone's text size, as
/// it is a picture and not a page.
struct LineShareCard: View {

    let share: LineShare
    let line: String

    static let width: CGFloat = 320
    private static let height: CGFloat = 400

    var body: some View {
        ZStack(alignment: .bottom) {
            AppColors.backgroundDeep

            if let painting = share.painting {
                FocalFill(uiImage: painting, focal: share.focal)
                    .frame(width: Self.width, height: Self.height * 0.68)
                    .clipped()
                    .mask(
                        LinearGradient(
                            stops: [
                                .init(color: .black, location: 0),
                                .init(color: .black, location: 0.45),
                                .init(color: .clear, location: 1),
                            ],
                            startPoint: .top, endPoint: .bottom)
                    )
                    .frame(maxHeight: .infinity, alignment: .top)
            }

            VStack(spacing: 12) {
                Text(line)
                    .font(AppFonts.readingItalicFont(line.count > 120 ? 16 : 19))
                    .foregroundColor(AppColors.cream)
                    .lineSpacing(4)
                    .multilineTextAlignment(.center)
                    .shadow(color: .black.opacity(0.6), radius: 5, y: 1)
                    .fixedSize(horizontal: false, vertical: true)

                VStack(spacing: 4) {
                    Text(share.name.uppercased())
                        .font(AppFonts.labelFont(9))
                        .tracking(2)
                        .foregroundColor(AppColors.gold)
                        .multilineTextAlignment(.center)
                    if let byline = share.byline, !byline.isEmpty {
                        Text(byline)
                            .font(AppFonts.italicFont(12))
                            .foregroundColor(AppColors.cream.opacity(0.75))
                            .multilineTextAlignment(.center)
                    }
                }

                Text(verbatim: "LUMEN VIAE")
                    .font(AppFonts.labelFont(8))
                    .tracking(3)
                    .foregroundColor(AppColors.cream.opacity(0.5))
                    .padding(.top, 4)
            }
            .padding(.horizontal, 26)
            .padding(.bottom, 22)
        }
        .frame(width: Self.width, height: Self.height)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .strokeBorder(AppColors.gold.opacity(0.3), lineWidth: AppLine.hairline)
        )
        .dynamicTypeSize(.large)
    }
}
