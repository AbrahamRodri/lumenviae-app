//
//  AirPlayButton.swift
//  Lumen Viae
//
//  The system's AirPlay button, in the quiet cream of the player's other
//  small glyphs, gold while the Rosary is heard elsewhere. It is the
//  system's own view: only that one may open the list of speakers.
//

import AVKit
import SwiftUI

struct AirPlayButton: UIViewRepresentable {

    func makeUIView(context: Context) -> AVRoutePickerView {
        let picker = AVRoutePickerView()
        picker.backgroundColor = .clear
        picker.tintColor = UIColor(AppColors.cream.opacity(0.8))
        picker.activeTintColor = UIColor(AppColors.goldLight)
        picker.prioritizesVideoDevices = false
        return picker
    }

    func updateUIView(_ picker: AVRoutePickerView, context: Context) {}

    func sizeThatFits(_ proposal: ProposedViewSize, uiView: AVRoutePickerView, context: Context) -> CGSize? {
        CGSize(width: 44, height: 44)
    }
}
