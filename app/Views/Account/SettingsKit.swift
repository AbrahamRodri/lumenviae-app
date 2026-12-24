//
//  SettingsKit.swift
//  Lumen Viae
//
//  How Settings and the pages behind it are set, once: the page with its
//  title and Back, a filled group of rows, and the five kinds of row (a
//  door, a switch, a choice, an act, a question that unfolds). One line to a row and a
//  standard glyph or none, so a page reads as its choices and nothing
//  else (Abraham, 24 Dec 2026: "remove clutter", "keep standards where
//  possible").
//

import SwiftUI

// MARK: - The page

/// A page of Settings: Back in the bar, the title over the first group,
/// and the groups down the page.
struct SettingsPage<Content: View>: View {
    var title: String?
    @ViewBuilder let content: Content

    @Environment(AppRouter.self) private var router

    var body: some View {
        ZStack {
            AppColors.appGradient
                .ignoresSafeArea()

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 0) {
                    if let title {
                        Text(title)
                            .font(AppFonts.titleFont(28))
                            .foregroundColor(AppColors.cream)
                            .fixedSize(horizontal: false, vertical: true)
                            .accessibilityAddTraits(.isHeader)
                            .padding(.top, 4)
                            .padding(.bottom, 18)
                    }

                    content
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 20)
                .padding(.bottom, 60)
            }
            .topChromeFade()
        }
        // A pushed page: its Back lives in the bar, where it stays put
        // however far down the page the reader is
        .navigationBarBackButtonHidden(true)
        .toolbar {
            ToolbarItem(placement: .navigationBarLeading) {
                Button(action: { router.pop() }) {
                    HStack(spacing: 6) {
                        AppIcon("ph-caret-left", size: 14)
                        Text("Back")
                            .font(AppFonts.bodyFont(16))
                    }
                    .foregroundColor(AppColors.gold)
                }
            }
        }
    }
}

// MARK: - Furniture

/// Rows standing together on one filled card. Put a `SettingsRule`
/// between two of them.
struct SettingsGroup<Content: View>: View {
    @ViewBuilder let content: Content

    var body: some View {
        VStack(spacing: 0) { content }
            .frame(maxWidth: .infinity)
            .background(AppColors.cardBackground)
            // Clipped, since the reminder's rows slide in and out
            .clipShape(RoundedRectangle(cornerRadius: 16))
            .padding(.bottom, 16)
    }
}

struct SettingsRule: View {
    var body: some View {
        Rectangle()
            .fill(AppColors.cream.opacity(0.1))
            .frame(height: AppLine.hairline)
            .padding(.leading, 16)
            .accessibilityHidden(true)
    }
}

/// A group's name, over it, only where the rows do not say it themselves
struct SettingsLabel: View {
    let text: String

    init(_ text: String) { self.text = text }

    var body: some View {
        Text(text)
            .font(AppFonts.bodyFont(15))
            .foregroundColor(AppColors.textSecondary)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.horizontal, 16)
            .padding(.top, 6)
            .padding(.bottom, 8)
            .accessibilityAddTraits(.isHeader)
    }
}

/// The one line under a group, for what its rows cannot say
struct SettingsNote: View {
    let text: String

    init(_ text: String) { self.text = text }

    var body: some View {
        Text(text)
            .font(AppFonts.bodyFont(14))
            .foregroundColor(AppColors.textSecondary)
            .lineSpacing(2)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 16)
            // Close under its own group
            .padding(.top, -6)
            .padding(.bottom, 18)
    }
}

// MARK: - Rows

/// The row the others are made of: a glyph if it has one, its name, and
/// what stands at the trailing edge
struct SettingsRow<Trailing: View>: View {
    var icon: String?
    let title: String
    var value: String?
    var isLit = false
    @ViewBuilder let trailing: Trailing

    var body: some View {
        HStack(spacing: 14) {
            if let icon {
                AppIcon(icon, size: 21)
                    .foregroundColor(AppColors.gold)
                    .frame(width: 24)
            }

            Text(title)
                .font(AppFonts.bodyFont(17))
                .foregroundColor(isLit ? AppColors.gold : AppColors.cream)
                .multilineTextAlignment(.leading)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)

            // Sized before the name, which takes what is left and wraps;
            // the other way round the name's full width left it none
            if let value {
                Text(value)
                    .font(AppFonts.bodyFont(16))
                    .foregroundColor(AppColors.textSecondary)
                    .multilineTextAlignment(.trailing)
                    .lineLimit(2)
                    .layoutPriority(1)
            }

            trailing
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .frame(minHeight: 52)
        .contentShape(Rectangle())
    }
}

/// A row that opens a page or a sheet, with what is chosen there
struct SettingsDoorRow: View {
    var icon: String?
    let title: String
    var value: String?
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            SettingsRow(icon: icon, title: title, value: value) {
                AppIcon("ph-caret-right", size: 13)
                    .foregroundColor(AppColors.textSecondary.opacity(0.7))
            }
        }
        .buttonStyle(SacredCardButtonStyle())
    }
}

/// A row that does something where it stands, its glyph at the trailing
/// edge
struct SettingsActRow: View {
    let title: String
    let glyph: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            SettingsRow(title: title) {
                AppIcon(glyph, size: 19)
                    .foregroundColor(AppColors.gold)
            }
        }
        .buttonStyle(SacredCardButtonStyle())
    }
}

/// A switch. The whole row is the control; the switch is drawn and takes
/// no touches of its own, or a tap on it would flip the setting twice.
struct SettingsToggleRow: View {
    let title: String
    @Binding var isOn: Bool

    var body: some View {
        Button {
            withAnimation(Motion.settle) { isOn.toggle() }
        } label: {
            SettingsRow(title: title) {
                Toggle(title, isOn: $isOn)
                    .labelsHidden()
                    .tint(AppColors.gold)
                    .allowsHitTesting(false)
            }
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(title)
        .accessibilityValue(isOn ? Text("On", comment: "VoiceOver: a switch is on") : Text("Off", comment: "VoiceOver: a switch is off"))
        .accessibilityAddTraits(.isToggle)
    }
}

/// One of several choices, the chosen one checked
struct SettingsChoiceRow: View {
    let title: String
    let isChosen: Bool
    let action: () -> Void

    var body: some View {
        Button {
            withAnimation(Motion.settle) { action() }
        } label: {
            SettingsRow(title: title) {
                AppIcon("ph-check", size: 17)
                    .foregroundColor(AppColors.gold)
                    .opacity(isChosen ? 1 : 0)
            }
        }
        .buttonStyle(SacredCardButtonStyle())
        .accessibilityAddTraits(isChosen ? .isSelected : [])
    }
}

/// A row that unfolds in place: a question over its answer, a credit over
/// where it comes from
struct SettingsFoldRow<Head: View, Detail: View>: View {
    let isOpen: Bool
    let toggle: () -> Void
    @ViewBuilder let head: Head
    @ViewBuilder let detail: Detail

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Button {
                withAnimation(Motion.settle) { toggle() }
            } label: {
                HStack(spacing: 14) {
                    head
                        .frame(maxWidth: .infinity, alignment: .leading)

                    AppIcon("ph-caret-down", size: 14)
                        .foregroundColor(isOpen ? AppColors.gold : AppColors.textSecondary.opacity(0.7))
                        .rotationEffect(.degrees(isOpen ? 180 : 0))
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
                .frame(minHeight: 52)
                .contentShape(Rectangle())
            }
            .buttonStyle(SacredCardButtonStyle())
            .accessibilityElement(children: .combine)
            .accessibilityValue(
                isOpen
                    ? Text("Unfolded", comment: "VoiceOver, Help and Sources & Credits: a row's answer is shown under it")
                    : Text("Closed", comment: "VoiceOver, Help and Sources & Credits: a row's answer is folded away"))

            if isOpen {
                detail
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 16)
                    .padding(.bottom, 16)
                    .transition(.opacity)
            }
        }
        .clipped()
    }
}
