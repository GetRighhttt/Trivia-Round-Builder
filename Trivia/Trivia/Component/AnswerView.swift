//
//  AnswerView.swift
//  Trivia
//
//  Created by Stefan Bayne on 11/14/22.
//

import SwiftUI
import UIKit

struct AnswerView: View {
    @EnvironmentObject private var triviaManager: TriviaManager

    let answer: Answer

    private var isSelected: Bool {
        triviaManager.selectedAnswerID == answer.id
    }

    private var feedback: Feedback {
        guard triviaManager.answerSelected else { return .none }
        if isSelected {
            return answer.isCorrect ? .correct : .incorrect
        }
        return answer.isCorrect ? .revealed : .none
    }

    var body: some View {
        Button(action: selectAnswer) {
            HStack(alignment: .firstTextBaseline, spacing: 12) {
                Image(systemName: feedback.symbol)
                    .foregroundStyle(feedback.tint)
                    .accessibilityHidden(true)

                VStack(alignment: .leading, spacing: 4) {
                    Text(answer.text)
                        .font(.body.weight(.semibold))
                        .foregroundStyle(TriviaPalette.ink)

                    if let title = feedback.title {
                        Text(title)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(feedback.tint)
                    }
                }
                .fixedSize(horizontal: false, vertical: true)
            }
            .padding(14)
            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
            .background(TriviaPalette.card, in: RoundedRectangle(cornerRadius: 15))
            .overlay {
                RoundedRectangle(cornerRadius: 15)
                    .strokeBorder(feedback.tint, lineWidth: feedback == .none ? 1 : 2)
                    .allowsHitTesting(false)
            }
            .contentShape(RoundedRectangle(cornerRadius: 15))
        }
        .buttonStyle(.plain)
        .disabled(triviaManager.answerSelected)
        .accessibilityLabel(Text(answer.text))
        .accessibilityValue(feedback.title.map { Text($0) } ?? Text(""))
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private func selectAnswer() {
        triviaManager.chooseAnswer(answer: answer)
        guard isSelected, UIAccessibility.isVoiceOverRunning else { return }

        let announcement: String
        if answer.isCorrect {
            announcement = String(localized: "Correct.")
        } else if let correctAnswer = triviaManager.answerChoices.first(where: \.isCorrect) {
            announcement = String(localized: "Incorrect. The correct answer is \(String(correctAnswer.text.characters)).")
        } else {
            announcement = String(localized: "Incorrect.")
        }
        UIAccessibility.post(notification: .announcement, argument: announcement)
    }

    private enum Feedback {
        case none, correct, incorrect, revealed

        var title: LocalizedStringKey? {
            switch self {
            case .none: nil
            case .correct: "Correct"
            case .incorrect: "Incorrect"
            case .revealed: "Correct answer"
            }
        }

        var symbol: String {
            switch self {
            case .none: "circle"
            case .correct, .revealed: "checkmark.circle.fill"
            case .incorrect: "xmark.circle.fill"
            }
        }

        var tint: Color {
            switch self {
            case .none: TriviaPalette.mutedInk
            case .correct, .revealed: TriviaPalette.green
            case .incorrect: Color(red: 0.59, green: 0.17, blue: 0.14)
            }
        }
    }
}

struct AnswerView_Previews: PreviewProvider {
    static var previews: some View {
        AnswerView(answer: Answer(text: "Yup.",
                                  isCorrect: false))
        .environmentObject(TriviaManager())
    }
}
