//
//  TriviaEndpoint.swift
//  Trivia
//
//  Created by Stefan Bayne on 12/14/26.
//

import Foundation

/// Builds Open Trivia DB URLs independently of transport and response mapping.
enum TriviaEndpoint {
    static func categories() throws -> URL { try url(path: "/api_category.php") }
    static func token() throws -> URL {
        try url(path: "/api_token.php", query: [URLQueryItem(name: "command", value: "request")])
    }

    /// Encodes the selected filters before reserving a rate-limited request slot.
    static func questions(settings: TriviaSettings, token: String?) throws -> URL {
        var query = [
            URLQueryItem(name: "amount", value: String(settings.questionCount)),
            // Base64 gives us plain text without HTML entities or Markdown parsing.
            URLQueryItem(name: "encode", value: "base64")
        ]
        if let category = settings.category {
            query.append(URLQueryItem(name: "category", value: String(category.id)))
        }
        if settings.questionType != .any {
            query.append(URLQueryItem(name: "type", value: settings.questionType.rawValue))
        }
        if settings.difficulty != .any {
            query.append(URLQueryItem(name: "difficulty", value: settings.difficulty.rawValue))
        }
        if let token {
            query.append(URLQueryItem(name: "token", value: token))
        }
        return try url(path: "/api.php", query: query)
    }

    private static func url(path: String, query: [URLQueryItem] = []) throws -> URL {
        var components = URLComponents()
        components.scheme = "https"
        components.host = "opentdb.com"
        components.path = path
        components.queryItems = query.isEmpty ? nil : query
        guard let url = components.url else { throw TriviaError.invalidURL }
        return url
    }
}
