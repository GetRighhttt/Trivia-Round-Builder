//
//  Trivia.swift
//  Trivia
//
//  Created by Stefan Bayne on 11/14/22.
//

import Foundation

struct TriviaData: Decodable {
    let responseCode: Int
    let results: [Result]

    struct Result: Decodable {
        let question: String
        let correctAnswer: String
        let incorrectAnswers: [String]
    }
}

struct TriviaQuestion {
    let text: String
    let answers: [Option]

    struct Option {
        let text: String
        let isCorrect: Bool
    }
}
