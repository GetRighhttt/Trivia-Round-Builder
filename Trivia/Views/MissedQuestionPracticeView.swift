//
//  MissedQuestionPracticeView.swift
//  Trivia
//
//  Created by Stefan Bayne on 12/14/26.
//

import SwiftUI

/// Gives a completed solo round a separate practice run while keeping its original scorecard available.
struct MissedQuestionPracticeView: View {
    @Environment(\.dismiss) private var dismiss
    @StateObject private var practice: TriviaManager

    init(questions: [TriviaQuestion]) {
        _practice = StateObject(wrappedValue: TriviaManager(practiceQuestions: questions))
    }

    var body: some View {
        NavigationStack {
            Group {
                if practice.reachedEnd {
                    results
                } else {
                    QuestionView()
                        .environmentObject(practice)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background { TriviaPaper() }
            .navigationTitle("Missed question practice")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Done") { dismiss() }
                        .accessibilityLabel("Back to scorecard")
                }
            }
        }
        .tint(TriviaTheme.highlight)
    }

    private var results: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                VStack(alignment: .leading, spacing: 8) {
                    TriviaHost(pose: .cheering, width: 96)
                    Text("Practice complete")
                        .triviaTitle()
                        .accessibilityAddTraits(.isHeader)
                    Text("\(practice.score) of \(practice.length) correct")
                        .font(.headline.monospacedDigit())
                    Text("Your original round score stays the same.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                .triviaCard()
                .triviaRoundEntrance(.score)
            }
            .frame(maxWidth: 520)
            .padding(24)
            .frame(maxWidth: .infinity)
        }
    }
}
