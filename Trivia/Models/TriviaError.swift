//
//  TriviaError.swift
//  Trivia
//
//  Created by Stefan Bayne on 12/14/26.
//

import Foundation

/// Failures a round can recover from by retrying or changing settings.
enum TriviaError: LocalizedError {
    case invalidURL
    case invalidResponse
    case api(Int)
    case rateLimited(retryAt: Date)
    case noQuestions
    case noCategories
    case invalidQuestionCount
    case expiredSession
    case exhaustedSession

    var errorDescription: String? {
        switch self {
        case .invalidQuestionCount:
            return "Choose a whole number from 1 to 50."
        case .noCategories:
            return "No categories are available right now. Try again or play with all categories."
        case .invalidURL:
            return "The trivia request could not be created."
        case .invalidResponse:
            return "The trivia service could not load questions. Please try again."
        case .rateLimited:
            return "Trivia rounds can be requested once every five seconds."
        case .expiredSession:
            return "Your question session expired. Try again for a new set of questions."
        case .exhaustedSession:
            return "You've seen all available questions for these settings. Change your topic, difficulty, or format."
        case .api(1), .noQuestions:
            return "There aren't enough questions for these settings. Try fewer questions, another category, or a different type or difficulty."
        case .api(2):
            return "These game settings aren't available. Please change your selections."
        case .api:
            return "The trivia service could not return questions. Please try again."
        }
    }
}
