//
//  AnswerView.swift
//  Trivia
//
//  Created by Stefan Bayne on 10/29/26.
//

import SwiftUI
import UIKit

/// Stores the local preference shared by Settings and the answer buttons.
enum TriviaPreferences {
    static let answerHapticsKey = "answerHapticsEnabled"
}

/// Celebrates the current player's streak when it reaches a milestone.
struct TriviaStreakBadge: View {
    let count: Int

    var body: some View {
        Label("\(count) correct in a row!", systemImage: "bolt.fill")
            .font(.triviaDisplay(21))
            .foregroundStyle(TriviaTheme.ink)
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .triviaPanel(TriviaTheme.gold, stroke: TriviaTheme.outline)
            .triviaRoundEntrance(.answerStamp)
    }
}

/// Shows an answer's selection and correctness after the player responds.
///
/// - Author: Stefan Bayne
/// - Since: 2026-10-29
struct AnswerView: View {
    @AppStorage(TriviaPreferences.answerHapticsKey) private var answerHaptics = false
    @ScaledMetric(relativeTo: .headline) private var markerSize: CGFloat = 36
    let answer: AnswerRow
    let select: () -> Void

    private var resultColor: Color? {
        switch answer.state {
        case .available, .locked:
            nil
        case .correct:
            TriviaTheme.correct
        case .incorrect:
            TriviaTheme.incorrect
        }
    }

    private var rowFill: Color {
        switch answer.state {
        case .available, .locked: TriviaTheme.surface
        case .correct: TriviaTheme.correctPaper
        case .incorrect: TriviaTheme.incorrectPaper
        }
    }

    private var accessibilityResult: Text {
        switch answer.state {
        case .available, .locked: Text("")
        case .correct: Text("Correct answer")
        case .incorrect: Text("Your answer, incorrect")
        }
    }

    var body: some View {
        if answer.state == .available {
            Button {
                select()
                if answerHaptics {
                    UISelectionFeedbackGenerator().selectionChanged()
                }
            } label: {
                row
            }
            .buttonStyle(TriviaAnswerPressStyle())
        } else {
            row
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(answer.text)
                .accessibilityValue(accessibilityResult)
        }
    }

    private var row: some View {
        let markerFill = resultColor ?? TriviaTheme.gold
        return HStack(spacing: 12) {
            Text(answer.marker)
                .font(.triviaDisplay(24))
                .fixedSize()
                .frame(width: markerSize, height: markerSize)
                .foregroundStyle(resultColor == nil ? TriviaTheme.ink : TriviaTheme.surface)
                .background(markerFill, in: Circle())
                .overlay { Circle().strokeBorder(TriviaTheme.outline, lineWidth: 2) }
                .accessibilityHidden(true)
            Text(answer.text)
                .font(.system(.body, design: .rounded, weight: .semibold))
                .foregroundStyle(.primary)
                .multilineTextAlignment(.leading)
            Spacer(minLength: 0)
            if let resultColor {
                resultStamp(color: resultColor)
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .frame(maxWidth: .infinity, minHeight: 58, alignment: .leading)
        .triviaPanel(
            rowFill,
            stroke: resultColor ?? TriviaTheme.rule,
            depth: answer.state == .locked ? 0 : 3
        )
    }

    @ViewBuilder
    private func resultStamp(color: Color) -> some View {
        if answer.state == .correct {
            Image(systemName: "checkmark.circle.fill")
                .foregroundStyle(color)
                .triviaRoundEntrance(.answerStamp)
                .triviaCorrectSparks()
                .accessibilityHidden(true)
        } else {
            Image(systemName: "xmark.circle.fill")
                .foregroundStyle(color)
                .triviaRoundEntrance(.answerStamp)
                .accessibilityHidden(true)
        }
    }
}
