//
//  QuestionView.swift
//  Trivia
//
//  Created by Stefan Bayne on 11/14/22.
//

import SwiftUI

struct QuestionView: View {
    @EnvironmentObject private var triviaManager: TriviaManager
    @AccessibilityFocusState private var questionFocused: Bool

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Question \(triviaManager.index + 1) of \(triviaManager.length)")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(TriviaPalette.mutedInk)

                        ProgressBar(progress: triviaManager.progress)
                    }

                    Text(triviaManager.question)
                        .font(.system(.title, design: .rounded).weight(.bold))
                        .foregroundStyle(TriviaPalette.ink)
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityAddTraits(.isHeader)
                        .accessibilityFocused($questionFocused)

                    VStack(spacing: 10) {
                        ForEach(triviaManager.answerChoices) { answer in
                            AnswerView(answer: answer)
                        }
                    }
                }
                .id("question")
                .padding(.horizontal, 24)
                .padding(.vertical, 16)
                .frame(maxWidth: 520)
                .frame(maxWidth: .infinity, alignment: .center)
            }
            .onChange(of: triviaManager.index) { _ in
                proxy.scrollTo("question", anchor: .top)
                questionFocused = true
            }
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            Button(action: triviaManager.navigateToNextQuestion) {
                UniversalButton(
                    text: triviaManager.index + 1 == triviaManager.length ? "See score" : "Continue"
                )
            }
            .buttonStyle(.plain)
            .disabled(!triviaManager.answerSelected)
            .frame(maxWidth: 472)
            .padding(.horizontal, 24)
            .padding(.vertical, 12)
            .frame(maxWidth: .infinity)
            .background(TriviaPalette.canvas)
        }
    }
}
