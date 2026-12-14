//
//  Trivia.swift
//  Trivia
//
//  Created by Stefan Bayne on 10/29/26.
//

import Foundation

/// A decoded trivia question independent of its remote representation.
struct TriviaQuestion {
    let question: String
    let correctAnswer: String
    let incorrectAnswers: [String]
    let category: String?

    init(question: String, correctAnswer: String, incorrectAnswers: [String], category: String? = nil) {
        self.question = question
        self.correctAnswer = correctAnswer
        self.incorrectAnswers = incorrectAnswers
        self.category = category
    }

    /// Creates choices once when a question enters play, keeping identities stable for that turn.
    var answers: [Answer] {
        let correct = Answer(text: correctAnswer, isCorrect: true)
        let incorrect = incorrectAnswers.map { Answer(text: $0, isCorrect: false) }
        return ([correct] + incorrect).shuffled()
    }
}
