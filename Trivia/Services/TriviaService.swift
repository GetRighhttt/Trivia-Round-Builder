//
//  TriviaService.swift
//  Trivia
//
//  Created by Stefan Bayne on 10/29/26.
//

import Foundation

/// Defines the question source so the round can be tested without a network call.
///
/// - Author: Stefan Bayne
/// - Since: 2026-10-29
protocol TriviaLoading {
    func fetchQuestions(settings: TriviaSettings) async throws -> [TriviaData.Question]
}

/// Supplies categories independently of loading a quiz round.
protocol TriviaCategoryLoading {
    func fetchCategories() async throws -> [TriviaCategory]
}

/// Requests questions and categories from Open Trivia DB and decodes their response data.
struct TriviaService: TriviaLoading, TriviaCategoryLoading {
    private static let liveRateLimit = TriviaQuestionRateLimit()
    private static let liveSession: URLSession = {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.urlCache = nil
        configuration.httpCookieStorage = nil
        configuration.httpShouldSetCookies = false
        return URLSession(configuration: configuration)
    }()

    private let session: URLSession
    private let questionRateLimit: TriviaQuestionRateLimit?

    init(session: URLSession = TriviaService.liveSession, questionRateLimit: TriviaQuestionRateLimit? = nil) {
        self.session = session
        self.questionRateLimit = questionRateLimit ?? (session === Self.liveSession ? Self.liveRateLimit : nil)
    }

    func fetchQuestions(settings: TriviaSettings = TriviaSettings()) async throws -> [TriviaData.Question] {
        guard settings.isValid else { throw TriviaError.invalidQuestionCount }
        let url = try questionURL(for: settings)

        try await questionRateLimit?.reserveRequest()
        let (data, response) = try await load(from: url)
        if response.statusCode == 429 { throw await rateLimitError(response: response) }
        let trivia: TriviaData = try decode(data, response: response)
        if trivia.responseCode == 5 { throw await rateLimitError(response: response) }
        guard trivia.responseCode == 0 else { throw TriviaError.api(trivia.responseCode) }
        guard !trivia.results.isEmpty else { throw TriviaError.noQuestions }
        return trivia.results
    }

    func fetchCategories() async throws -> [TriviaCategory] {
        guard let url = URL(string: "https://opentdb.com/api_category.php") else {
            throw TriviaError.invalidURL
        }
        let (data, response) = try await load(from: url)
        let catalog: CategoryResponse = try decode(data, response: response)
        guard !catalog.triviaCategories.isEmpty else { throw TriviaError.noCategories }
        return catalog.triviaCategories.sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
    }

    /// Encodes the selected filters before reserving a rate-limited request slot.
    private func questionURL(for settings: TriviaSettings) throws -> URL {
        var components = URLComponents()
        components.scheme = "https"
        components.host = "opentdb.com"
        components.path = "/api.php"
        components.queryItems = [
            URLQueryItem(name: "amount", value: String(settings.questionCount)),
            // Base64 gives us plain text without HTML entities or Markdown parsing.
            URLQueryItem(name: "encode", value: "base64")
        ]
        if let category = settings.category {
            components.queryItems?.append(URLQueryItem(name: "category", value: String(category.id)))
        }
        if settings.questionType != .any {
            components.queryItems?.append(URLQueryItem(name: "type", value: settings.questionType.rawValue))
        }
        if settings.difficulty != .any {
            components.queryItems?.append(URLQueryItem(name: "difficulty", value: settings.difficulty.rawValue))
        }
        guard let url = components.url else { throw TriviaError.invalidURL }

        return url
    }

    private func load(from url: URL) async throws -> (Data, HTTPURLResponse) {
        var request = URLRequest(url: url)
        request.timeoutInterval = 30
        let (data, response) = try await session.data(for: request)
        guard let response = response as? HTTPURLResponse else { throw TriviaError.invalidResponse }
        return (data, response)
    }

    private func decode<Response: Decodable>(_ data: Data, response: HTTPURLResponse) throws -> Response {
        guard (200..<300).contains(response.statusCode) else { throw TriviaError.invalidResponse }
        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        return try decoder.decode(Response.self, from: data)
    }

    private func rateLimitError(response: HTTPURLResponse) async -> TriviaError {
        let retryAt = TriviaQuestionRateLimit.retryDate(from: response.value(forHTTPHeaderField: "Retry-After"))
        let deadline = await questionRateLimit?.extend(until: retryAt) ?? retryAt
        return .rateLimited(retryAt: deadline)
    }

    private struct CategoryResponse: Decodable {
        let triviaCategories: [TriviaCategory]
    }
}

/// Shares the request interval across rounds and keeps retries from extending a local wait.
actor TriviaQuestionRateLimit {
    private static let interval: TimeInterval = 5
    private var nextRequest = Date.distantPast

    /// Reserves the next request slot or reports its deadline without waiting.
    func reserveRequest() throws {
        try Task.checkCancellation()
        let now = Date()
        guard now >= nextRequest else { throw TriviaError.rateLimited(retryAt: nextRequest) }
        nextRequest = now.addingTimeInterval(Self.interval)
    }

    func extend(until date: Date) -> Date {
        nextRequest = max(nextRequest, date)
        return nextRequest
    }

    static func retryDate(from header: String?, now: Date = Date()) -> Date {
        let minimum = now.addingTimeInterval(interval)
        guard let header else { return minimum }
        if let seconds = Int(header.trimmingCharacters(in: .whitespaces)) {
            return max(minimum, now.addingTimeInterval(TimeInterval(seconds)))
        }

        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone(secondsFromGMT: 0)
        formatter.dateFormat = "EEE, dd MMM yyyy HH:mm:ss zzz"
        return max(minimum, formatter.date(from: header) ?? minimum)
    }
}

enum TriviaError: LocalizedError {
    case invalidURL
    case invalidResponse
    case api(Int)
    case rateLimited(retryAt: Date)
    case noQuestions
    case noCategories
    case invalidQuestionCount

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
        case .api(1), .noQuestions:
            return "There aren't enough questions for these settings. Try fewer questions, another category, or a different type or difficulty."
        case .api(2):
            return "These game settings aren't available. Please change your selections."
        case .api:
            return "The trivia service could not return questions. Please try again."
        }
    }
}
