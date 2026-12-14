//
//  QuestionView.swift
//  Trivia
//
//  Created by Stefan Bayne on 10/29/26.
//

import SwiftUI

/// Shows the current question, its answers, and the controls for advancing after a response.
///
/// - Author: Stefan Bayne
/// - Since: 2026-10-29
struct QuestionView: View {
    @EnvironmentObject private var triviaManager: TriviaManager
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @AccessibilityFocusState(for: .voiceOver) private var promptIsFocused: Bool

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                questionStatus
                ProgressBar(progress: triviaManager.progress)
                questionCard
                VStack(spacing: 12) {
                    ForEach(triviaManager.answerRows) { answer in
                        AnswerView(answer: answer) { triviaManager.chooseAnswer(id: answer.id) }
                    }
                }
                if let feedback = triviaManager.answerFeedback {
                    Label(feedback.message, systemImage: feedback.isCorrect ? "checkmark.circle.fill" : "xmark.circle.fill")
                        .font(.subheadline.weight(.semibold))
                        .multilineTextAlignment(.leading)
                }
                if let milestone = triviaManager.streakMilestone {
                    TriviaStreakBadge(count: milestone)
                }
            }
            .frame(maxWidth: 520)
            .padding(24)
            .frame(maxWidth: .infinity)
        }
        .id(triviaManager.index)
        .task(id: triviaManager.index) {
            guard UIAccessibility.isVoiceOverRunning else { return }
            await Task.yield()
            guard !Task.isCancelled else { return }
            promptIsFocused = true
        }
        .onChange(of: triviaManager.answerFeedback) { _, feedback in
            if let feedback {
                let message = if let milestone = triviaManager.streakMilestone {
                    "\(feedback.message) \(milestone) correct in a row!"
                } else {
                    feedback.message
                }
                UIAccessibility.post(notification: .announcement, argument: message)
            }
        }
        .safeAreaInset(edge: .bottom) {
            if triviaManager.answerSelected {
                Button { triviaManager.navigateToNextQuestion() } label: {
                    PrimaryButton(text: triviaManager.index + 1 == triviaManager.length ? "See results" : "Next question")
                }
                .buttonStyle(.plain)
                .frame(maxWidth: 520)
                .padding(.horizontal, 24)
                .padding(.vertical, 12)
                .frame(maxWidth: .infinity)
                .background(TriviaTheme.background)
            }
        }
    }

    private var questionStatus: some View {
        let layout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4))
            : AnyLayout(HStackLayout(spacing: 12))

        return layout {
            Text("Question \(triviaManager.index + 1) of \(triviaManager.length)")
                .frame(maxWidth: .infinity, alignment: .leading)
            Text("\(triviaManager.score) correct")
        }
        .font(.triviaDisplay(21, relativeTo: .subheadline))
        .tracking(0.6)
        .foregroundStyle(TriviaTheme.titleInk)
    }

    private var questionCard: some View {
        TriviaQuestionCard(topic: triviaManager.questionTopic, isCorrect: triviaManager.answerFeedback?.isCorrect == true) {
            Text(triviaManager.question)
                .triviaQuestion()
                .accessibilityAddTraits(.isHeader)
                .accessibilityFocused($promptIsFocused)
        }
    }
}
