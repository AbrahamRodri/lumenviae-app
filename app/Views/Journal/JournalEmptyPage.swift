//
//  JournalEmptyPage.swift
//  Lumen Viae
//
//  The Journal before anything is written: three questions on today's
//  mysteries (`JournalPrompts`), and a way to write without one. Nothing
//  else is said: the button already says that this would be the first.
//

import SwiftUI

struct JournalEmptyPage: View {

    var questions: [String] = JournalPrompts.today
    /// Opens the editor, with the question chosen as the reflection's
    /// title, or with none
    let onWrite: (String?) -> Void

    /// Room for the tab bar, which stands over this page
    private static let tabBarRoom: CGFloat = 84

    var body: some View {
        GeometryReader { geo in
            ScrollView(showsIndicators: false) {
                VStack(spacing: 30) {
                    AppIcon("ph-book-open", size: 44)
                        .foregroundColor(AppColors.gold.opacity(0.4))
                        .accessibilityHidden(true)
                        .devotionalEntrance(drift: 10)

                    VStack(spacing: 0) {
                        ForEach(Array(questions.enumerated()), id: \.element) { index, question in
                            if index > 0 {
                                Rectangle()
                                    .fill(AppColors.gold.opacity(0.18))
                                    .frame(height: AppLine.hairline)
                            }
                            row(question)
                                .devotionalEntrance(delay: 0.12 + Double(index) * 0.09, drift: 10)
                        }
                    }

                    // There from the first frame: it never waits for the rest
                    writeButton
                }
                .padding(.horizontal, 24)
                .padding(.top, 24)
                .padding(.bottom, Self.tabBarRoom)
                .frame(maxWidth: .infinity, minHeight: geo.size.height)
            }
            // Still unless large text or a small phone needs the room
            .scrollBounceBehavior(.basedOnSize)
        }
    }

    private func row(_ question: String) -> some View {
        Button { onWrite(question) } label: {
            HStack(spacing: 10) {
                Text(question)
                    .font(AppFonts.italicFont(17))
                    .foregroundColor(AppColors.cream.opacity(0.9))
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
                AppIcon("ph-caret-right", size: 12)
                    .foregroundColor(AppColors.gold.opacity(0.7))
            }
            .padding(.vertical, 19)
            .contentShape(Rectangle())
        }
        .buttonStyle(SacredCardButtonStyle())
        .accessibilityHint("Begins a reflection with this question as its title")
    }

    private var writeButton: some View {
        Button { onWrite(nil) } label: {
            Text("Write Your First Reflection")
                .tracking(1)
                .font(AppFonts.bodyFont(15))
                .foregroundColor(AppColors.background)
                .padding(.horizontal, 28)
                .padding(.vertical, 14)
                .background(Capsule().fill(AppColors.goldLight))
        }
        .buttonStyle(GoldCTAButtonStyle())
    }
}

// MARK: - Preview

#Preview {
    ZStack {
        AppColors.appGradient.ignoresSafeArea()
        JournalEmptyPage { _ in }
    }
}
