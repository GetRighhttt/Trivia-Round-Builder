//
//  AnswerPresentationMapper.swift
//  Trivia
//
//  Created by Stefan Bayne on 12/14/26.
//

import Foundation

/// Display-ready answer shared by solo, Pass & Play, and practice.
struct AnswerRow: Identifiable {
    enum State { case available, locked, correct, incorrect }
    let id: UUID
    let text: String
    let marker: String
    let state: State
}

struct AnswerFeedback: Equatable {
    let message: String
    let isCorrect: Bool
}

/// Maps domain choices and selection into renderer-independent presentation values.
struct AnswerPresentationMapper {
    func rows(from answers: [Answer], selectedID: UUID?) -> [AnswerRow] {
        answers.enumerated().map { index, answer in
            AnswerRow(
                id: answer.id,
                text: answer.text,
                marker: String(UnicodeScalar(65 + index) ?? "•"),
                state: state(for: answer, selectedID: selectedID)
            )
        }
    }

    func feedback(from answers: [Answer], selectedID: UUID?) -> AnswerFeedback? {
        guard
            let selectedID,
            let correct = answers.first(where: \.isCorrect)
        else {
            return nil
        }
        let isCorrect = selectedID == correct.id
        return AnswerFeedback(
            message: isCorrect
                ? String(localized: "Correct.")
                : String(localized: "Incorrect. The correct answer is \(correct.text)."),
            isCorrect: isCorrect
        )
    }

    private func state(for answer: Answer, selectedID: UUID?) -> AnswerRow.State {
        guard let selectedID else { return .available }
        if answer.isCorrect { return .correct }
        return answer.id == selectedID ? .incorrect : .locked
    }
}
