//
//  SplashScreen.swift
//  Trivia
//
//  Created by Stefan Bayne on 10/29/26.
//

import SwiftUI

/// Displays the launch artwork before opening Trivia.
///
/// - Author: Stefan Bayne
/// - Since: 2026-10-29
struct SplashScreen<Destination: View>: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isActive = false
    @ViewBuilder let destination: () -> Destination

    var body: some View {
        if isActive {
            destination()
        } else {
            ZStack {
                TriviaTheme.background.ignoresSafeArea()
                VStack(spacing: 20) {
                    Image(systemName: "sparkle")
                        .font(.system(size: 48, weight: .medium))
                        .foregroundStyle(TriviaTheme.scorePaper)
                        .frame(width: 112, height: 112)
                        .background(TriviaTheme.ink, in: RoundedRectangle(cornerRadius: 32))
                    Text("Trivia").triviaTitle()
                }
            }
            .task {
                do { try await Task.sleep(nanoseconds: 500_000_000) } catch { return }
                withAnimation(reduceMotion ? nil : .triviaSplashExit) { isActive = true }
            }
        }
    }
}
