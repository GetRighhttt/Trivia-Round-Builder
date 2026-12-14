//
//  TriviaHTTPClient.swift
//  Trivia
//
//  Created by Stefan Bayne on 12/14/26.
//

import Foundation

/// Executes every trivia HTTP request using one timeout and the injected session.
struct TriviaHTTPClient {
    static let liveSession: URLSession = {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.urlCache = nil
        configuration.httpCookieStorage = nil
        configuration.httpShouldSetCookies = false
        return URLSession(configuration: configuration)
    }()

    let session: URLSession

    func load(_ url: URL) async throws -> TriviaHTTPResponse {
        var request = URLRequest(url: url)
        request.timeoutInterval = 30
        let (data, response) = try await session.data(for: request)
        guard let response = response as? HTTPURLResponse else { throw TriviaError.invalidResponse }
        return TriviaHTTPResponse(data: data, response: response)
    }
}

/// Keeps HTTP metadata available for rate-limit handling before decoding a successful body.
struct TriviaHTTPResponse {
    let data: Data
    let response: HTTPURLResponse

    func decode<Value: Decodable>() throws -> Value {
        guard (200..<300).contains(response.statusCode) else { throw TriviaError.invalidResponse }
        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        return try decoder.decode(Value.self, from: data)
    }
}
