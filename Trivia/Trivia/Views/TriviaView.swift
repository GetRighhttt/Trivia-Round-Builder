//
//  TriviaView.swift
//  Trivia
//
//  Created by Stefan Bayne on 11/14/22.
//

import SwiftUI

struct TriviaView: View {
    @StateObject private var triviaManager = TriviaManager()
    @ScaledMetric(relativeTo: .largeTitle) private var scoreSize: CGFloat = 68

    var body: some View {
        ZStack {
            TriviaPalette.canvas.ignoresSafeArea()

            switch triviaManager.roundState {
            case .idle, .loading:
                ProgressView {
                    Text("Loading questions…")
                        .foregroundStyle(TriviaPalette.ink)
                }
                .tint(TriviaPalette.green)
                .padding(24)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            case .empty:
                unavailableRound(
                    title: "No questions available",
                    message: "Try again in a moment."
                )
            case .failed:
                unavailableRound(
                    title: "Couldn’t load questions",
                    message: "Try again in a moment."
                )
            case .playing:
                QuestionView()
                    .environmentObject(triviaManager)
            case .finished:
                results
            }
        }
        .navigationTitle("Round")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(TriviaPalette.canvas, for: .navigationBar)
        .toolbarBackground(.visible, for: .navigationBar)
        .toolbarColorScheme(.light, for: .navigationBar)
        .onAppear(perform: triviaManager.startRound)
        .onDisappear(perform: triviaManager.cancelRound)
    }

    private var results: some View {
        ScrollView {
            VStack(spacing: 16) {
                VStack(spacing: 2) {
                    Text("\(triviaManager.score)")
                        .font(.system(size: scoreSize, weight: .black, design: .rounded))
                        .foregroundStyle(TriviaPalette.green)

                    Text("out of \(triviaManager.length) correct")
                        .font(.title3.weight(.semibold))
                        .foregroundStyle(TriviaPalette.ink)
                }
                .accessibilityElement(children: .combine)
                .accessibilityAddTraits(.isHeader)
                .frame(maxWidth: .infinity)
                .padding(24)
                .background(TriviaPalette.card, in: RoundedRectangle(cornerRadius: 24))

                Text("Round complete")
                    .font(.headline)
                    .foregroundStyle(TriviaPalette.mutedInk)
            }
            .multilineTextAlignment(.center)
            .padding(24)
            .frame(maxWidth: 520)
            .frame(maxWidth: .infinity)
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            Button(action: triviaManager.startRound) {
                UniversalButton(text: "Play again")
            }
            .buttonStyle(.plain)
            .frame(maxWidth: 472)
            .padding(.horizontal, 24)
            .padding(.vertical, 12)
            .frame(maxWidth: .infinity)
            .background(TriviaPalette.canvas)
        }
    }

    private func unavailableRound(title: LocalizedStringKey, message: LocalizedStringKey) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                Text(title)
                    .font(.system(.title2, design: .rounded).weight(.bold))
                    .foregroundStyle(TriviaPalette.ink)
                    .accessibilityAddTraits(.isHeader)
                Text(message)
                    .foregroundStyle(TriviaPalette.mutedInk)

                Button(action: triviaManager.startRound) {
                    UniversalButton(text: "Try again")
                }
                .buttonStyle(.plain)
                .padding(.top, 8)
            }
            .padding(24)
            .frame(maxWidth: 520)
            .frame(maxWidth: .infinity)
        }
    }
}

struct TriviaView_Previews: PreviewProvider {
    static var previews: some View {
        TriviaView()
    }
}
