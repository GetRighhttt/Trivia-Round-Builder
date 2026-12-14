//
//  TriviaAPIResponse.swift
//  Trivia
//
//  Created by Stefan Bayne on 12/14/26.
//

import Foundation

/// Mirrors the question endpoint; error envelopes do not require a results array.
struct TriviaQuestionResponse: Decodable {
    let responseCode: Int
    let results: [TriviaQuestionRecord]

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        responseCode = try container.decode(Int.self, forKey: .responseCode)
        results = responseCode == 0 ? try container.decode([TriviaQuestionRecord].self, forKey: .results) : []
    }

    private enum CodingKeys: String, CodingKey { case responseCode, results }
}

/// Holds Base64 API fields until the data mapper produces a domain question.
struct TriviaQuestionRecord: Decodable {
    let question: String
    let correctAnswer: String
    let incorrectAnswers: [String]
    let category: String?
}

struct TriviaCategoryResponse: Decodable {
    let triviaCategories: [TriviaCategoryRecord]
}

struct TriviaCategoryRecord: Decodable {
    let id: Int
    let name: String
}

struct TriviaTokenResponse: Decodable {
    let responseCode: Int
    let token: String
}
