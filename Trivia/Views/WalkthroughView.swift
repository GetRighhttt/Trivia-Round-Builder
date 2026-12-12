//
//  WalkthroughView.swift
//  Trivia
//
//  Created by Stefan Bayne on 12/9/26.
//

import SwiftUI

struct WalkthroughView: View {
    private enum ScrollTarget {
        case feedback
    }

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @AccessibilityFocusState(for: .voiceOver) private var questionFocused: Bool
    @StateObject private var viewModel = WalkthroughViewModel()
    @State private var hasEntered = false
    let onClose: () -> Void

    var body: some View {
        let state = viewModel.state
        return NavigationStack {
            ScrollViewReader { scroll in
                ScrollView {
                    VStack(alignment: .leading, spacing: 20) {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Practice question")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(TriviaTheme.highlight)
                            Text(state.question)
                                .font(.system(.title2, design: .rounded).weight(.bold))
                                .accessibilityAddTraits(.isHeader)
                                .accessibilityFocused($questionFocused)
                        }

                        VStack(spacing: 12) {
                            ForEach(state.answers) { answer in
                                AnswerView(answer: answer) {
                                    withAnimation(reduceMotion ? nil : .triviaAnswerFeedback) {
                                        viewModel.chooseAnswer(id: answer.id)
                                    }
                                }
                            }
                        }

                        if let feedback = state.feedback {
                            Label(
                                feedback.message,
                                systemImage: feedback.isCorrect ? "checkmark.circle.fill" : "xmark.circle.fill"
                            )
                            .font(.subheadline.weight(.semibold))
                            .id(ScrollTarget.feedback)
                            .transition(.opacity)
                        }
                    }
                    .frame(maxWidth: 600, alignment: .leading)
                    .padding(24)
                    .frame(maxWidth: .infinity)
                    .opacity(hasEntered || reduceMotion ? 1 : 0)
                    .offset(y: hasEntered || reduceMotion ? 0 : 8)
                }
                .onChange(of: state.feedback) { feedback in
                    guard let feedback else { return }
                    if dynamicTypeSize.isAccessibilitySize && !UIAccessibility.isVoiceOverRunning {
                        withAnimation(reduceMotion ? nil : .triviaFeedbackScroll) {
                            scroll.scrollTo(ScrollTarget.feedback, anchor: .bottom)
                        }
                    }
                    UIAccessibility.post(notification: .announcement, argument: feedback.message)
                }
            }
            .safeAreaInset(edge: .bottom) {
                Button(action: onClose) {
                    PrimaryButton(text: "Done")
                }
                .disabled(state.feedback == nil)
                .frame(maxWidth: 600)
                .padding(.horizontal, 24)
                .padding(.vertical, 12)
                .frame(maxWidth: .infinity)
                .background(TriviaTheme.background)
            }
            .background(TriviaTheme.background.ignoresSafeArea())
            .navigationTitle("How to play")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close", action: onClose)
                }
            }
        }
        .tint(TriviaTheme.highlight)
        .task {
            guard !hasEntered else { return }
            if UIAccessibility.isVoiceOverRunning {
                hasEntered = true
                questionFocused = true
            } else {
                withAnimation(reduceMotion ? nil : .triviaWalkthroughEntrance) {
                    hasEntered = true
                }
            }
        }
    }
}

@MainActor
private final class WalkthroughViewModel: ObservableObject {
    struct ScreenState {
        let question: String
        let answers: [TriviaManager.AnswerRow]
        let feedback: TriviaManager.AnswerFeedback?
    }

    private let answers = [
        Answer(text: "5", isCorrect: false),
        Answer(text: "6", isCorrect: true),
        Answer(text: "7", isCorrect: false),
        Answer(text: "8", isCorrect: false)
    ]
    @Published private var selectedAnswer: Answer?

    var state: ScreenState {
        ScreenState(
            question: String(localized: "How many sides does a hexagon have?"),
            answers: zip(["A", "B", "C", "D"], answers).map { marker, answer in
                TriviaManager.AnswerRow(id: answer.id, text: answer.text, marker: marker, state: state(for: answer))
            },
            feedback: selectedAnswer.map { answer in
                TriviaManager.AnswerFeedback(
                    message: answer.isCorrect
                        ? String(localized: "Correct. A hexagon has six sides.")
                        : String(localized: "Incorrect. A hexagon has six sides."),
                    isCorrect: answer.isCorrect
                )
            }
        )
    }

    func chooseAnswer(id: UUID) {
        guard selectedAnswer == nil else { return }
        selectedAnswer = answers.first { $0.id == id }
    }

    private func state(for answer: Answer) -> TriviaManager.AnswerRow.State {
        guard let selectedAnswer else { return .available }
        if answer.isCorrect { return .correct }
        return answer.id == selectedAnswer.id ? .incorrect : .locked
    }
}
