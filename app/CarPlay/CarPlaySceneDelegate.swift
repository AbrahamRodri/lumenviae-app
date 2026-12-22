//
//  CarPlaySceneDelegate.swift
//  Lumen Viae
//
//  The app on the car's screen (`docs/ai/carplay.md`): two tabs, the Rosary
//  and Chant, and the system's Now Playing page. Everything here is heard,
//  never read. The app may be running for the car alone, with the phone
//  locked and none of its pages ever drawn.
//
//  iOS shows this only once Apple has granted the app CarPlay and the
//  entitlement is in it; until then nothing here runs.
//

import CarPlay
import SwiftUI
import UIKit

final class CarPlaySceneDelegate: UIResponder, CPTemplateApplicationSceneDelegate {

    private var interface: CPInterfaceController?
    private var rosaryTab: CPListTemplate?
    private var chantTab: CPListTemplate?

    /// The last row tapped, so a slower one before it never plays over it
    private var tapped = 0

    // MARK: - Connecting

    func templateApplicationScene(
        _ scene: CPTemplateApplicationScene, didConnect interfaceController: CPInterfaceController
    ) {
        interface = interfaceController
        interfaceController.delegate = self

        // iOS may show Now Playing by itself, so it is made ready first
        let nowPlaying = CPNowPlayingTemplate.shared
        nowPlaying.isUpNextButtonEnabled = false
        nowPlaying.isAlbumArtistButtonEnabled = false
        nowPlaying.updateNowPlayingButtons([])

        let rosary = CPListTemplate(title: String(localized: "Rosary"), sections: rosarySections())
        rosary.tabTitle = String(localized: "Rosary")
        rosary.tabImage = AppIcon.uiImage("lv-rosary")
        let chant = CPListTemplate(title: String(localized: "Chant"), sections: chantSections())
        chant.tabTitle = String(localized: "Chant")
        chant.tabImage = AppIcon.uiImage("ph-music-note")
        rosaryTab = rosary
        chantTab = chant

        CarRosary.shared.onFinished = { [weak self] in self?.rosaryFinished() }
        interfaceController.setRootTemplate(
            CPTabBarTemplate(templates: [rosary, chant]), animated: false, completion: Self.ignored)
    }

    func templateApplicationScene(
        _ scene: CPTemplateApplicationScene, didDisconnectInterfaceController interfaceController: CPInterfaceController
    ) {
        // The phone has no page for it: its place is kept, and Home offers it
        CarRosary.shared.onFinished = nil
        CarRosary.shared.putDown()
        tapped += 1
        interface = nil
        rosaryTab = nil
        chantTab = nil
    }

    // MARK: - The Rosary

    private func rosarySections() -> [CPListSection] {
        let today = ScheduleService.categoryForToday()
        var sections: [CPListSection] = []

        if CarMenu.canContinue {
            sections.append(CPListSection(items: [
                row(String(localized: "Continue the Rosary"), CarMenu.continueDetail) { [weak self] in
                    await self?.continueRosary()
                }
            ]))
        }
        sections.append(CPListSection(
            items: formRows(for: today), header: today.devotionTitleWithArticle, sectionIndexTitle: nil))
        sections.append(CPListSection(
            items: CarMenu.otherMysteries(today: today).map { category in
                let item = row(category.devotionTitleWithArticle, nil, image: painting(of: category)) { [weak self] in
                    guard let self else { return }
                    self.push(CPListTemplate(
                        title: category.devotionTitleWithArticle,
                        sections: [CPListSection(items: self.formRows(for: category))]))
                }
                item.accessoryType = .disclosureIndicator
                return item
            },
            header: String(localized: "The Mysteries"), sectionIndexTitle: nil))
        return sections
    }

    private func formRows(for category: MysteryCategory) -> [CPListItem] {
        CarRosaryForm.allCases.map { form in
            row(form.title, form.detail) { [weak self] in
                guard let self else { return }
                let tap = self.tapped
                let prayer = await form.prayer(for: category)
                guard tap == self.tapped else { return }
                await self.pray(prayer)
            }
        }
    }

    /// The Rosary under way, on the phone or here, goes on; else the one
    /// left off today is taken up
    private func continueRosary() async {
        if let voice = SpokenRosaryPlayer.underWay, CarMenu.isUnderWay {
            if !voice.isPlayingOrAboutTo { voice.resume() }
            showNowPlaying()
            return
        }
        guard CarMenu.canContinue, let session = QuickActions.leftOff else {
            refresh()
            return
        }
        let tap = tapped
        let prayer = await CarMenu.prayer(continuing: session)
        guard tap == tapped else { return }
        guard let prayer else {
            say(String(localized: "Couldn't load the meditations. Check your connection and try again."))
            return
        }
        await pray(prayer, startedAt: session.startedAt, intention: session.intention)
    }

    private func pray(_ prayer: any CarPrayer, startedAt: Date = Date(), intention: String? = nil) async {
        let failure = await CarRosary.shared.begin(prayer, startedAt: startedAt, intention: intention)
        if let failure {
            say(failure.message)
        } else if CarRosary.shared.prayer === prayer {
            showNowPlaying()
        }
    }

    private func rosaryFinished() {
        refresh()
        interface?.popToRootTemplate(animated: true, completion: Self.ignored)
    }

    // MARK: - Chant

    private func chantSections() -> [CPListSection] {
        [CPListSection(items: chantRows(CarMenu.chants()))]
    }

    private func chantRows(_ rows: [CarMenu.ChantRow]) -> [CPListItem] {
        rows.map { entry in
            switch entry.opens {
            case .sings(let queue):
                return row(entry.title, entry.detail) { [weak self] in await self?.sing(queue) }
            case .list(let inner):
                let item = row(entry.title, entry.detail) { [weak self] in
                    guard let self else { return }
                    self.push(CPListTemplate(
                        title: entry.title, sections: [CPListSection(items: self.chantRows(inner))]))
                }
                item.accessoryType = .disclosureIndicator
                return item
            }
        }
    }

    private func sing(_ queue: ChantQueue) async {
        let tap = tapped
        // A Rosary here is put down with its place kept; one open on the
        // phone waits on its page
        CarRosary.shared.putDown()
        SpokenRosaryPlayer.underWay?.pause()
        // Muted there, it stays so when taken up again; the chant is heard
        AudioService.shared.isMuted = false
        let player = ChantPlayer.shared
        player.play(queue, from: queue.index)
        while player.isLoading, tap == tapped {
            try? await Task.sleep(for: .milliseconds(200))
        }
        guard tap == tapped else { return }
        if let message = player.errorMessage {
            say(message)
        } else {
            showNowPlaying()
        }
    }

    // MARK: - Drawing

    /// A page the car refuses is not shown, and no more: with no completion
    /// given, the framework stops the app instead
    private static let ignored: (Bool, Error?) -> Void = { _, _ in }

    /// A row whose tap runs `act`; the car shows it is busy until that ends
    private func row(
        _ title: String, _ detail: String?, image: UIImage? = nil, act: @escaping () async -> Void
    ) -> CPListItem {
        let item = CPListItem(text: title, detailText: detail, image: image)
        item.handler = { [weak self] _, done in
            Task { @MainActor in
                self?.tapped += 1
                await act()
                done()
            }
        }
        return item
    }

    /// A set's painting, cut square about its subject at the size the car
    /// draws
    private func painting(of category: MysteryCategory) -> UIImage? {
        guard let image = PaintingSource.image(named: category.cardImageName) else { return nil }
        let side = CPListItem.maximumImageSize.width
        let format = UIGraphicsImageRendererFormat()
        format.scale = max(interface?.carTraitCollection.displayScale ?? 2, 1)
        format.opaque = true
        let scale = side / min(image.size.width, image.size.height)
        let drawn = CGSize(width: image.size.width * scale, height: image.size.height * scale)
        let focal = category.cardFocalPoint
        let origin = CGPoint(
            x: -min(max(drawn.width * focal.x - side / 2, 0), drawn.width - side),
            y: -min(max(drawn.height * focal.y - side / 2, 0), drawn.height - side))
        return UIGraphicsImageRenderer(size: CGSize(width: side, height: side), format: format).image { _ in
            image.draw(in: CGRect(origin: origin, size: drawn))
        }
    }

    private func push(_ template: CPTemplate) {
        interface?.pushTemplate(template, animated: true, completion: Self.ignored)
    }

    private func showNowPlaying() {
        let nowPlaying = CPNowPlayingTemplate.shared
        // The one page is shared: pushed twice, the framework stops the app
        guard let interface, !interface.templates.contains(nowPlaying) else { return }
        push(nowPlaying)
    }

    /// Says why nothing was heard
    private func say(_ message: String) {
        guard let interface else { return }
        let done = CPAlertAction(title: String(localized: "OK"), style: .cancel) { [weak interface] _ in
            interface?.dismissTemplate(animated: true, completion: Self.ignored)
        }
        interface.presentTemplate(
            CPAlertTemplate(titleVariants: [message], actions: [done]), animated: true, completion: Self.ignored)
    }

    private func refresh() {
        rosaryTab?.updateSections(rosarySections())
        chantTab?.updateSections(chantSections())
    }
}

extension CarPlaySceneDelegate: CPInterfaceControllerDelegate {
    /// Coming back to a tab: the Rosary left off, the day and what was sung
    /// lately may have changed
    func templateWillAppear(_ aTemplate: CPTemplate, animated: Bool) {
        if aTemplate === rosaryTab {
            rosaryTab?.updateSections(rosarySections())
        } else if aTemplate === chantTab {
            chantTab?.updateSections(chantSections())
        }
    }
}
