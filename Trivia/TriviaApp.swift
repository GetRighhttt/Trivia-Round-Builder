//
//  TriviaApp.swift
//  Trivia
//
//  Created by Stefan Bayne on 11/14/22.
//

import SwiftUI

/// Opens the welcome screen once, then opens the game directly on future launches.
/// - Author: Stefan Bayne
/// - Since: 2022-11-14
@main
struct TriviaApp: App {
    @AppStorage("hasCompletedTriviaWelcome") private var hasCompletedWelcome = false

    var body: some Scene {
        WindowGroup {
            if hasCompletedWelcome {
                ContentView()
            } else {
                TriviaWelcomeView { hasCompletedWelcome = true }
            }
        }
    }
}

/// Introduces the game modes and offers the existing offline practice question.
private struct TriviaWelcomeView: View {
    @State private var showsPractice = false
    let onContinue: () -> Void

    var body: some View {
        GeometryReader { geometry in
            ScrollView {
                VStack(spacing: 20) {
                    header
                    Spacer(minLength: 0)
                    artwork
                    VStack(spacing: 12) {
                        Text("Pick your round")
                            .font(.triviaDisplay(41, relativeTo: .largeTitle))
                            .accessibilityAddTraits(.isHeader)

                        Text("Play a quick quiz, build your own round, or pass the phone and take turns.")
                            .font(.system(.body, design: .rounded, weight: .medium))
                            .foregroundStyle(TriviaTheme.ink.opacity(0.85))
                            .frame(maxWidth: 315)
                    }
                    .multilineTextAlignment(.center)
                    Spacer(minLength: 0)
                }
                .padding(.horizontal, 24)
                .padding(.top, 12)
                .padding(.bottom, 24)
                .frame(maxWidth: 500, minHeight: geometry.size.height)
                .frame(maxWidth: .infinity)
            }
        }
        .foregroundStyle(TriviaTheme.ink)
        .background(Color("WelcomePaper").ignoresSafeArea())
        .safeAreaInset(edge: .bottom, spacing: 0) {
            actions
        }
        .tint(TriviaTheme.accent)
        .sheet(isPresented: $showsPractice) {
            WalkthroughView { showsPractice = false }
        }
    }

    private var header: some View {
        HStack(alignment: .firstTextBaseline, spacing: 16) {
            Text("Trivia Round Builder")
                .font(.subheadline.weight(.semibold))
            Spacer(minLength: 0)
            Button("Skip", action: onContinue)
                .font(.subheadline.weight(.semibold))
                .frame(minWidth: 44, minHeight: 44)
        }
    }

    private var artwork: some View {
        Image("TriviaLogo")
            .resizable()
            .scaledToFit()
            .padding(.vertical, 24)
            .accessibilityHidden(true)
    }

    private var actions: some View {
        VStack(spacing: 4) {
            Button(action: onContinue) {
                PrimaryButton(text: "Start playing")
            }
            .buttonStyle(.plain)

            Button("Try a practice question") { showsPractice = true }
                .font(.subheadline.weight(.semibold))
                .frame(minHeight: 44)
        }
        .padding(.horizontal, 24)
        .padding(.top, 12)
        .padding(.bottom, 4)
        .frame(maxWidth: 500)
        .frame(maxWidth: .infinity)
        .background(Color("WelcomePaper"))
    }
}
