//
//  TriviaQuestionRateLimit.swift
//  Trivia
//
//  Created by Stefan Bayne on 12/14/26.
//

import Foundation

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

