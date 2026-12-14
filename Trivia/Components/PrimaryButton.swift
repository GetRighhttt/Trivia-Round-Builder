//
//  PrimaryButton.swift
//  Trivia
//
//  Created by Stefan Bayne on 10/29/26.
//

import SwiftUI

/// Applies the shared style for primary quiz actions.
///
/// - Author: Stefan Bayne
/// - Since: 2026-10-29
struct PrimaryButton: View {
    @Environment(\.isEnabled) private var isEnabled
    let text: String

    var body: some View {
        HStack {
            Text(text)
                .font(.triviaDisplay(26))
                .tracking(0.8)
            Spacer()
            Image(systemName: "arrow.right")
        }
        .font(.headline)
        .foregroundStyle(.white)
        .padding(.horizontal, 20)
        .padding(.vertical, 14)
        .frame(maxWidth: .infinity, minHeight: 58)
        .triviaPanel(isEnabled ? TriviaTheme.accent : .gray, stroke: TriviaTheme.outline, depth: isEnabled ? 4 : 0)
        .contentShape(RoundedRectangle(cornerRadius: 16))
    }
}
