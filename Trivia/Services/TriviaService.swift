//
//  TriviaService.swift
//  Trivia
//
//  Created by Stefan Bayne on 10/29/26.
//

import Foundation

/// Supplies domain questions independently of the network implementation.
protocol TriviaLoading {
    func fetchQuestions(settings: TriviaSettings) async throws -> [TriviaQuestion]
}

/// Supplies domain categories independently of loading a round.
protocol TriviaCategoryLoading {
    func fetchCategories() async throws -> [TriviaCategory]
}

/// Coordinates question loading; HTTP execution, URL construction and mapping have separate owners.
struct TriviaService: TriviaLoading, TriviaCategoryLoading {
    private static let liveRateLimit = TriviaQuestionRateLimit()
    private static let liveTokens = TriviaSessionToken()

    private let client: TriviaHTTPClient
    private let questionRateLimit: TriviaQuestionRateLimit?
    private let tokens: TriviaSessionToken?
    private let mapper = TriviaDataMapper()

    init(
        session: URLSession = TriviaHTTPClient.liveSession,
        questionRateLimit: TriviaQuestionRateLimit? = nil,
        tokens: TriviaSessionToken? = nil
    ) {
        client = TriviaHTTPClient(session: session)
        let isLive = session === TriviaHTTPClient.liveSession
        self.questionRateLimit = questionRateLimit ?? (isLive ? Self.liveRateLimit : nil)
        self.tokens = tokens ?? (isLive ? Self.liveTokens : nil)
    }

    func fetchQuestions(settings: TriviaSettings = TriviaSettings()) async throws -> [TriviaQuestion] {
        guard settings.isValid else { throw TriviaError.invalidQuestionCount }
        let token = try await tokens?.value(client: client)
        try Task.checkCancellation()
        let url = try TriviaEndpoint.questions(settings: settings, token: token)
        let response = try await loadQuestionResponse(from: url)
        return try await mapQuestions(response, token: token)
    }

    func fetchCategories() async throws -> [TriviaCategory] {
        let response = try await client.load(TriviaEndpoint.categories())
        return try mapper.categories(from: response.decode())
    }

    /// Reserves the shared question slot before sending and handles both server rate-limit formats.
    private func loadQuestionResponse(from url: URL) async throws -> TriviaQuestionResponse {
        try await questionRateLimit?.reserveRequest()
        let response = try await client.load(url)
        if response.response.statusCode == 429 { throw await rateLimitError(response: response.response) }
        let record: TriviaQuestionResponse = try response.decode()
        if record.responseCode == 5 { throw await rateLimitError(response: response.response) }
        return record
    }

    private func mapQuestions(_ response: TriviaQuestionResponse, token: String?) async throws -> [TriviaQuestion] {
        do {
            return try mapper.questions(from: response)
        } catch TriviaError.expiredSession {
            if let token { await tokens?.invalidate(token) }
            throw TriviaError.expiredSession
        }
    }

    private func rateLimitError(response: HTTPURLResponse) async -> TriviaError {
        let retryAt = TriviaQuestionRateLimit.retryDate(from: response.value(forHTTPHeaderField: "Retry-After"))
        let deadline = await questionRateLimit?.extend(until: retryAt) ?? retryAt
        return .rateLimited(retryAt: deadline)
    }
}
