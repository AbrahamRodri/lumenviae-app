//
//  AppRouter+Invitation.swift
//  Lumen Viae
//
//  Opening the Rosary a friend's link asks for. Whatever the link got
//  wrong is left out (`RosaryInvitation`), so it always opens something
//  to pray: the Rosary's own page, else the page of its mysteries, else
//  of today's.
//

import Foundation

extension AppRouter {

    func openInvitation(_ invitation: RosaryInvitation) {
        guard let category = invitation.category, invitation.form != nil else {
            navigateToMeditationSelection(category: invitation.category ?? ScheduleService.categoryForToday())
            return
        }
        selectedCategory = category
        push(invitation.live == nil ? .rosaryInvitation(invitation) : .rosaryTogether(invitation))
    }

    /// Opens a Rosary for others to join, and waits for them on its page.
    /// The intention goes with this phone's Rosary, never with the link.
    func leadTogether(category: MysteryCategory, form: RosaryInvitation.Form, intention: String?) {
        // A second tap lands before the page has covered the glyph
        if case .rosaryTogether = topRoute { return }
        var invitation = TogetherSession.lead(category: category, form: form).invitation
        invitation.intention = intention
        push(.rosaryTogether(invitation))
    }
}
