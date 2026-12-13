//
//  Trivia.swift
//  Trivia
//
//  Created by Stefan Bayne on 10/29/26.
//

import Foundation

/// Decodes the response wrapper and question data from Open Trivia DB.
///
/// - Author: Stefan Bayne
/// - Since: 2026-10-29
struct TriviaData: Decodable {
    let responseCode: Int
    let results: [Question]

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        responseCode = try container.decode(Int.self, forKey: .responseCode)
        results = responseCode == 0 ? try container.decode([Question].self, forKey: .results) : []
    }

    private enum CodingKeys: String, CodingKey {
        case responseCode, results
    }

    struct Question: Decodable {
        let question: String
        let correctAnswer: String
        let incorrectAnswers: [String]
        let category: String?

        /// Creates a shuffled set of choices with fresh identities for each presentation.
        var answers: [Answer] {
            let correct = Answer(text: correctAnswer, isCorrect: true)
            let incorrect = incorrectAnswers.map { Answer(text: $0, isCorrect: false) }
            return ([correct] + incorrect).shuffled()
        }

        init(question: String, correctAnswer: String, incorrectAnswers: [String], category: String? = nil) {
            self.question = question
            self.correctAnswer = correctAnswer
            self.incorrectAnswers = incorrectAnswers
            self.category = category
        }

        init(from decoder: Decoder) throws {
            let container = try decoder.container(keyedBy: CodingKeys.self)
            question = try Self.decodeText(container.decode(String.self, forKey: .question))
            correctAnswer = try Self.decodeText(container.decode(String.self, forKey: .correctAnswer))
            incorrectAnswers = try container.decode([String].self, forKey: .incorrectAnswers)
                .map(Self.decodeText)
            category = try container.decodeIfPresent(String.self, forKey: .category).map(Self.decodeText)
        }

        private enum CodingKeys: String, CodingKey {
            case question, correctAnswer, incorrectAnswers, category
        }

        private static func decodeText(_ encoded: String) throws -> String {
            guard
                let data = Data(base64Encoded: encoded),
                let text = String(data: data, encoding: .utf8)
            else {
                throw DecodingError.dataCorrupted(.init(
                    codingPath: [],
                    debugDescription: "Expected Base64-encoded UTF-8 text."
                ))
            }
            return text
        }
    }
}
