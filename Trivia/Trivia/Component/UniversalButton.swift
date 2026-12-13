//
//  UniversalButton.swift
//  Trivia
//
//  Created by Stefan Bayne on 11/14/22.
//

import SwiftUI

struct UniversalButton: View {
    @Environment(\.isEnabled) private var isEnabled

    var text: String
    var background: Color = TriviaPalette.coral

    var body: some View {
        Text(text)
            .font(.headline)
            .foregroundStyle(isEnabled ? TriviaPalette.ink : TriviaPalette.mutedInk)
            .multilineTextAlignment(.center)
            .padding(.horizontal, 20)
            .padding(.vertical, 14)
            .frame(maxWidth: .infinity, minHeight: 48)
            .background(isEnabled ? background : TriviaPalette.disabledFill, in: RoundedRectangle(cornerRadius: 16))
    }
}

struct UniversalButton_Previews: PreviewProvider {
    static var previews: some View {
        UniversalButton(text: "Next")
    }
}
