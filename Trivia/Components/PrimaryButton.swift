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
            Spacer()
            Image(systemName: "arrow.right")
        }
        .font(.headline)
        .foregroundStyle(.white)
        .padding(20)
        .frame(maxWidth: .infinity, minHeight: 58)
        .background(isEnabled ? TriviaTheme.accent : TriviaTheme.ink.opacity(0.65), in: RoundedRectangle(cornerRadius: 12))
        .contentShape(RoundedRectangle(cornerRadius: 12))
    }
}
