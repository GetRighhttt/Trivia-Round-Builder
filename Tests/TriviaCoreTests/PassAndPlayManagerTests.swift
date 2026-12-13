//
//  PassAndPlayManagerTests.swift
//  Trivia
//
//  Created by Stefan Bayne on 12/13/26.
//

import XCTest
@testable import TriviaCore

/// Verifies fair turns, answer locking, results, and replay behavior.
final class PassAndPlayManagerTests: XCTestCase {
    @MainActor
    func testAlternatingTurnsAndTie() async throws {
        let service = PassAndPlayService(results: [.success(deck())])
        let game = PassAndPlayManager(names: ["Ada", "Ben"], service: service)
        await game.load()
        XCTAssertEqual(service.requestCount, 1)

        for turn in 0..<10 {
            XCTAssertEqual(game.phase, .handoff)
            XCTAssertEqual(game.currentPlayer.name, turn.isMultiple(of: 2) ? "Ada" : "Ben")
            game.revealQuestion()
            let correct = try XCTUnwrap(game.answers.first(where: \.isCorrect))
            game.chooseAnswer(id: correct.id)
            game.chooseAnswer(id: correct.id)
            XCTAssertEqual(game.phase, .feedback)
            game.advance()
        }

        XCTAssertEqual(game.phase, .results)
        XCTAssertEqual(game.players.map(\.score), [5, 5])
        XCTAssertEqual(game.winnerNames, "It's a tie")
    }

    @MainActor
    func testFailedReplayKeepsScoresAndCanReturnToResults() async throws {
        let service = PassAndPlayService(results: [.success(deck()), .failure(URLError(.notConnectedToInternet))])
        let game = PassAndPlayManager(names: ["Ada", "Ben"], service: service)
        await game.load()
        for turn in 0..<10 {
            game.revealQuestion()
            let answer = try XCTUnwrap(game.answers.first(where: { $0.isCorrect == turn.isMultiple(of: 2) }))
            game.chooseAnswer(id: answer.id)
            game.advance()
        }
        XCTAssertEqual(game.players.map(\.score), [5, 0])
        XCTAssertEqual(game.winnerNames, "Ada wins")

        await game.load()
        XCTAssertEqual(game.phase, .failure)
        XCTAssertEqual(game.players.map(\.score), [5, 0])
        game.returnToResults()
        XCTAssertEqual(game.phase, .results)
    }

    @MainActor
    func testRateLimitExposesRetryDeadlineAndBlocksEarlyRetry() async {
        let deadline = Date().addingTimeInterval(5)
        let service = PassAndPlayService(results: [
            .failure(TriviaError.rateLimited(retryAt: deadline)),
            .success(deck())
        ])
        let game = PassAndPlayManager(names: ["Ada", "Ben"], service: service)

        await game.load()
        XCTAssertEqual(game.phase, .failure)
        XCTAssertEqual(game.retryAt, deadline)

        await game.load()
        XCTAssertEqual(game.phase, .failure)
        XCTAssertEqual(service.requestCount, 1)
    }

    private func deck() -> [TriviaData.Question] {
        (0..<10).map {
            TriviaData.Question(question: "Question \($0)", correctAnswer: "Right", incorrectAnswers: ["Wrong"])
        }
    }
}

private final class PassAndPlayService: TriviaLoading {
    private var results: [Result<[TriviaData.Question], Error>]
    private(set) var requestCount = 0

    init(results: [Result<[TriviaData.Question], Error>]) { self.results = results }

    func fetchQuestions(settings: TriviaSettings) async throws -> [TriviaData.Question] {
        requestCount += 1
        return try results.removeFirst().get()
    }
}
