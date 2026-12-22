//
//  ExaminationStepView.swift
//  Lumen Viae
//
//  A step of the examination of conscience on the pray-along page: a
//  Commandment, its words and its questions, each touched if it applies;
//  and the last page, To Confess, where the touched ones are gathered.
//

import SwiftUI

struct ExaminationStepView: View {
    let steps: ExaminationSteps
    let page: Int
    /// The questions touched. The pray-along page holds them in memory
    /// alone: never saved, never synced, never sent
    @Binding var marks: Set<ExaminationSteps.Question>
    let size: CGFloat
    /// Where the words come from, at the foot of the last part
    let source: String?

    private var part: ExaminationSteps.Part? {
        steps.parts.indices.contains(page) ? steps.parts[page] : nil
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(steps.name(ofPage: page))
                .font(AppFonts.titleFont(25))
                .foregroundColor(AppColors.cream)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)

            if let part {
                questions(of: part)
            } else {
                toConfess
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 24)
        .padding(.top, 22)
        .sensoryFeedback(.selection, trigger: marks)
    }

    // MARK: - A part

    @ViewBuilder
    private func questions(of part: ExaminationSteps.Part) -> some View {
        if let commandment = part.commandment {
            Text(commandment)
                .font(AppFonts.readingItalicFont(size))
                .foregroundColor(AppColors.goldLight)
                .lineSpacing(ReadingTypography.quoteLineSpacing(for: size))
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, 8)
        }

        if page == 0, let opening = steps.opening {
            Text(opening)
                .font(AppFonts.readingFont(size))
                .foregroundColor(AppColors.cream.opacity(0.92))
                .lineSpacing(ReadingTypography.quoteLineSpacing(for: size))
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, 12)
        }
        if page == 0 {
            Text(
                String(
                    localized: "Touch a question to keep it for confession.",
                    comment: "Examination of conscience, first page, under the title: how to mark a question that applies")
            )
            .font(AppFonts.readingItalicFont(size - 2))
            .foregroundColor(Rubric.text)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.top, 12)
        }

        VStack(alignment: .leading, spacing: 0) {
            ForEach(Array(part.questions.enumerated()), id: \.offset) { i, words in
                let question = ExaminationSteps.Question(part: page, index: i)
                ExaminationQuestionRow(words: words, marked: marks.contains(question), size: size) {
                    if marks.remove(question) == nil { marks.insert(question) }
                }
            }
        }
        .padding(.top, 12)

        if page == 0 {
            AITranslationNote(prayerID: ExaminationSteps.prayerID)
                .padding(.top, 12)
        }
        if page == steps.parts.count - 1, let source, !source.isEmpty {
            PrayerSourceFoot(source: source, url: nil, size: max(14, size - 3))
                .padding(.top, 12)
        }
    }

    // MARK: - To Confess

    private var toConfess: some View {
        VStack(alignment: .leading, spacing: 24) {
            ForEach(Array(steps.marked(marks).enumerated()), id: \.offset) { _, part in
                VStack(alignment: .leading, spacing: 8) {
                    Text(part.name.uppercased())
                        .font(AppFonts.labelFont(10))
                        .tracking(2)
                        .foregroundColor(AppColors.gold)
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityAddTraits(.isHeader)
                    ForEach(Array(part.questions.enumerated()), id: \.offset) { _, words in
                        Text(words)
                            .font(AppFonts.readingFont(size))
                            .foregroundColor(AppColors.cream.opacity(0.92))
                            .lineSpacing(ReadingTypography.quoteLineSpacing(for: size))
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }

            Text(
                String(
                    localized: "Kept only until you close this page.",
                    comment: "Examination of conscience, under the questions gathered to confess: they are never saved")
            )
            .font(AppFonts.readingItalicFont(size - 2))
            .foregroundColor(AppColors.textSecondary)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.top, 6)
        }
        .padding(.top, 24)
    }
}

/// A question and its small ring, which fills and glows when touched
private struct ExaminationQuestionRow: View {
    let words: String
    let marked: Bool
    let size: CGFloat
    let toggle: () -> Void

    var body: some View {
        Button(action: toggle) {
            HStack(alignment: .firstTextBaseline, spacing: 14) {
                Circle()
                    .fill(AppColors.gold.opacity(marked ? 1 : 0))
                    .overlay(
                        Circle().strokeBorder(AppColors.gold.opacity(marked ? 1 : 0.6), lineWidth: AppLine.hairline * 1.5)
                    )
                    .frame(width: 10, height: 10)
                    .shadow(color: AppColors.gold.opacity(marked ? 0.7 : 0), radius: 5)
                    // Centred on the first line's small letters
                    .alignmentGuide(.firstTextBaseline) { $0[VerticalAlignment.center] + size * 0.24 }

                Text(words)
                    .font(AppFonts.readingFont(size))
                    .foregroundColor(marked ? AppColors.goldLight : AppColors.cream.opacity(0.92))
                    .lineSpacing(ReadingTypography.quoteLineSpacing(for: size))
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.vertical, 7)
            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(QuietGlyphButtonStyle())
        .animation(Motion.choice, value: marked)
        .accessibilityAddTraits(.isToggle)
        .accessibilityValue(marked ? Text("On") : Text("Off"))
    }
}
