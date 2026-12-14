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
    func testCustomRoundUsesFiltersAndEqualTurns() async throws {
        let settings = TriviaSettings(questionCount: 4, category: TriviaCategory(id: 21, name: "Sports"), questionType: .trueOrFalse, difficulty: .easy)
        let service = PassAndPlayService(results: [.success(Array(deck().prefix(4)))])
        let game = PassAndPlayManager(names: ["Ada", "Ben"], settings: settings, service: service)
        await game.load()
        XCTAssertEqual(service.requestedSettings, [settings])
        XCTAssertEqual(game.questionsPerPlayer, 2)
        for _ in 0..<4 {
            game.revealQuestion()
            game.chooseAnswer(id: try XCTUnwrap(game.answers.first(where: \.isCorrect)).id)
            game.advance()
        }
        XCTAssertEqual(game.phase, .results)
        XCTAssertEqual(game.players.map(\.score), [2, 2])
    }

    @MainActor
    func testOddRoundIsRejectedBeforeRequest() async {
        let service = PassAndPlayService(results: [])
        let game = PassAndPlayManager(names: [], settings: TriviaSettings(questionCount: 3), service: service)
        await game.load()
        XCTAssertEqual(game.phase, .failure)
        XCTAssertEqual(service.requestCount, 0)
    }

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
    func testStreakMilestonesBelongToEachPlayerAndResetOnReplay() async throws {
        let questions = deck() + deck().prefix(2)
        let settings = TriviaSettings(questionCount: questions.count)
        let service = PassAndPlayService(results: [.success(questions), .success(questions)])
        let game = PassAndPlayManager(names: ["Ada", "Ben"], settings: settings, service: service)
        await game.load()

        let milestones: [Int?] = [nil, nil, nil, nil, 3, 3, nil, nil, nil, 5, nil, nil]
        for (turn, milestone) in milestones.enumerated() {
            XCTAssertNil(game.streakMilestone)
            game.revealQuestion()
            XCTAssertNil(game.streakMilestone)
            let answer = try XCTUnwrap(game.answers.first { $0.isCorrect == (turn != 6) })
            game.chooseAnswer(id: answer.id)
            XCTAssertEqual(game.streakMilestone, milestone)
            game.advance()
        }
        XCTAssertEqual(game.players.map(\.score), [5, 6])
        XCTAssertNil(game.streakMilestone)

        await game.load()
        for milestone in milestones.prefix(6) {
            game.revealQuestion()
            game.chooseAnswer(id: try XCTUnwrap(game.answers.first(where: \.isCorrect)).id)
            XCTAssertEqual(game.streakMilestone, milestone)
            game.advance()
        }
        XCTAssertEqual(game.players.map(\.score), [3, 3])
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

    private func deck() -> [TriviaQuestion] {
        (0..<10).map {
            TriviaQuestion(question: "Question \($0)", correctAnswer: "Right", incorrectAnswers: ["Wrong"])
        }
    }
}

private final class PassAndPlayService: TriviaLoading {
    private var results: [Result<[TriviaQuestion], Error>]
    private(set) var requestCount = 0
    private(set) var requestedSettings: [TriviaSettings] = []

    init(results: [Result<[TriviaQuestion], Error>]) { self.results = results }

    func fetchQuestions(settings: TriviaSettings) async throws -> [TriviaQuestion] {
        requestCount += 1
        requestedSettings.append(settings)
        return try results.removeFirst().get()
    }
}
