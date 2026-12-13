//
//  ProgressBar.swift
//  Trivia
//
//  Created by Stefan Bayne on 11/14/22.
//

import SwiftUI

struct ProgressBar: View {
    let progress: CGFloat

    var body: some View {
        GeometryReader { geometry in
            ZStack(alignment: .leading) {
                Capsule()
                    .fill(TriviaPalette.card)

                Capsule()
                    .fill(TriviaPalette.green)
                    .frame(width: geometry.size.width * progress)
            }
        }
        .frame(height: 5)
        .accessibilityHidden(true)
    }
}
