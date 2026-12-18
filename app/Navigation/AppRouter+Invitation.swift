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
        push(.rosaryInvitation(invitation))
    }
}
