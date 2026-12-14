//
//  TriviaSessionToken.swift
//  Trivia
//
//  Created by Stefan Bayne on 12/14/26.
//

import Foundation

/// Owns a shared token request independently of any screen's cancellation.
/// A canceled waiter leaves the request available to other rounds; callers check cancellation afterward.
actor TriviaSessionToken {
    private var token: String?
    private var pending: Task<String, Error>?

    func value(client: TriviaHTTPClient) async throws -> String {
        if let token { return token }
        if let pending { return try await pending.value }

        let request = Task { try await Self.requestToken(client: client) }
        pending = request
        defer { pending = nil }
        let loaded = try await request.value
        token = loaded
        return loaded
    }

    func invalidate(_ expired: String) {
        if token == expired { token = nil }
    }

    private static func requestToken(client: TriviaHTTPClient) async throws -> String {
        let response = try await client.load(TriviaEndpoint.token())
        let record: TriviaTokenResponse = try response.decode()
        return try TriviaDataMapper().token(from: record)
    }
}
