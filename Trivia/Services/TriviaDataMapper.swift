//
//  TriviaDataMapper.swift
//  Trivia
//
//  Created by Stefan Bayne on 12/14/26.
//

import Foundation

/// Converts remote response records into domain values and preserves API failure distinctions.
struct TriviaDataMapper {
    func questions(from response: TriviaQuestionResponse) throws -> [TriviaQuestion] {
        switch response.responseCode {
        case 0: break
        case 3: throw TriviaError.expiredSession
        case 4: throw TriviaError.exhaustedSession
        default: throw TriviaError.api(response.responseCode)
        }
        guard !response.results.isEmpty else { throw TriviaError.noQuestions }
        return try response.results.map(question(from:))
    }

    func categories(from response: TriviaCategoryResponse) throws -> [TriviaCategory] {
        guard !response.triviaCategories.isEmpty else { throw TriviaError.noCategories }
        return response.triviaCategories.map { TriviaCategory(id: $0.id, name: $0.name) }
            .sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
    }

    func token(from response: TriviaTokenResponse) throws -> String {
        guard response.responseCode == 0, !response.token.isEmpty else { throw TriviaError.invalidResponse }
        return response.token
    }

    private func question(from record: TriviaQuestionRecord) throws -> TriviaQuestion {
        TriviaQuestion(
            question: try decodeText(record.question),
            correctAnswer: try decodeText(record.correctAnswer),
            incorrectAnswers: try record.incorrectAnswers.map(decodeText),
            category: try record.category.map(decodeText)
        )
    }

    private func decodeText(_ encoded: String) throws -> String {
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
