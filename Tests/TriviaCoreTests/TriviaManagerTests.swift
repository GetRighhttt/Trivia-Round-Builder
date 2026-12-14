//
//  TriviaManagerTests.swift
//  Trivia
//
//  Created by Stefan Bayne on 10/29/26.
//

import XCTest
@testable import TriviaCore

/// Covers scoring, advancing through a round, and replaying with the same settings.
///
/// - Author: Stefan Bayne
/// - Since: 2026-10-29
final class TriviaManagerTests: XCTestCase {
    @MainActor
    func testCompletedRoundRecordsOnceAndAbandonedRoundDoesNot() async throws {
        let history = StubRoundHistory()
        let manager = TriviaManager(
            service: StubTriviaService([.success([question()])]),
            roundHistory: history
        )
        await manager.fetchTrivia()
        XCTAssertTrue(history.scores.isEmpty)
        let answer = try XCTUnwrap(manager.answerChoices.first(where: \.isCorrect))
        manager.chooseAnswer(id: answer.id)
        manager.navigateToNextQuestion()
        manager.navigateToNextQuestion()
        XCTAssertEqual(history.scores, [1])
    }

    @MainActor
    func testOnlyCurrentAnswerCanScoreOnce() async throws {
        let manager = TriviaManager(service: StubTriviaService([.success([question(), question()])]))
        XCTAssertEqual(manager.progress, 0)
        manager.navigateToNextQuestion()
        XCTAssertEqual(manager.index, 0)

        await manager.fetchTrivia()
        XCTAssertNil(manager.loadFailure)
        XCTAssertEqual(manager.progress, 0.5)
        manager.navigateToNextQuestion()
        XCTAssertEqual(manager.index, 0)

        manager.chooseAnswer(id: UUID())
        XCTAssertFalse(manager.answerSelected)
        let correct = try XCTUnwrap(manager.answerChoices.first(where: \.isCorrect))
        manager.chooseAnswer(id: correct.id)
        manager.chooseAnswer(id: correct.id)
        XCTAssertEqual(manager.score, 1)
        XCTAssertEqual(manager.roundAnswers.count, 1)
        XCTAssertEqual(manager.roundAnswers.first?.selectedAnswer, "Tom")

        manager.navigateToNextQuestion()
        XCTAssertEqual(manager.index, 1)
        XCTAssertEqual(manager.progress, 1)
        XCTAssertFalse(manager.answerSelected)
        manager.chooseAnswer(id: correct.id)
        XCTAssertFalse(manager.answerSelected)

        let incorrect = try XCTUnwrap(manager.answerChoices.first(where: { !$0.isCorrect }))
        manager.chooseAnswer(id: incorrect.id)
        manager.navigateToNextQuestion()
        XCTAssertTrue(manager.reachedEnd)
        XCTAssertEqual(manager.roundAnswers.map(\.questionNumber), [1, 2])
        XCTAssertEqual(manager.missedAnswers.count, 1)
        XCTAssertEqual(manager.missedAnswers.first?.question, "Who is the cat?")
        XCTAssertEqual(manager.missedAnswers.first?.selectedAnswer, "Jerry")
        XCTAssertEqual(manager.missedAnswers.first?.correctAnswer, "Tom")
        manager.chooseAnswer(id: try XCTUnwrap(manager.answerChoices.first(where: \.isCorrect)).id)
        XCTAssertEqual(manager.score, 1)
        XCTAssertEqual(manager.roundAnswers.count, 2)
    }

    @MainActor
    func testStreakMilestonesAppearOnlyOnTheWinningAnswerAndResetOnMiss() async throws {
        let deck = (0..<9).map { _ in question() }
        let manager = TriviaManager(service: StubTriviaService([.success(deck), .success(deck)]))
        await manager.fetchTrivia()

        let expectedMilestones: [Int?] = [nil, nil, 3, nil, nil, nil, 3, nil, 5]
        for (index, milestone) in expectedMilestones.enumerated() {
            XCTAssertNil(manager.streakMilestone)
            let answer = try XCTUnwrap(manager.answerChoices.first { $0.isCorrect == (index != 3) })
            manager.chooseAnswer(id: answer.id)
            XCTAssertEqual(manager.streakMilestone, milestone)
            manager.navigateToNextQuestion()
        }
        XCTAssertTrue(manager.reachedEnd)
        XCTAssertNil(manager.streakMilestone)
        XCTAssertEqual(manager.score, 8)

        await manager.fetchTrivia()
        manager.chooseAnswer(id: try XCTUnwrap(manager.answerChoices.first(where: \.isCorrect)).id)
        XCTAssertNil(manager.streakMilestone)
        XCTAssertEqual(manager.score, 1)
    }

    @MainActor
    func testMissedQuestionsOpenAnOfflinePracticeRoundInOriginalOrder() async throws {
        let deck = ["First miss", "Correct", "Second miss"].map {
            TriviaQuestion(question: $0, correctAnswer: "Right", incorrectAnswers: ["Wrong"])
        }
        let history = StubRoundHistory()
        let service = StubTriviaService([.success(deck)])
        let manager = TriviaManager(service: service, roundHistory: history)
        await manager.fetchTrivia()
        for index in deck.indices {
            let answer = try XCTUnwrap(manager.answerChoices.first { $0.isCorrect == (index == 1) })
            manager.chooseAnswer(id: answer.id)
            XCTAssertTrue(manager.missedQuestions.isEmpty)
            manager.navigateToNextQuestion()
        }

        XCTAssertEqual(manager.missedQuestions.map(\.question), ["First miss", "Second miss"])
        let practice = TriviaManager(practiceQuestions: manager.missedQuestions)
        await practice.fetchTrivia()
        for prompt in ["First miss", "Second miss"] {
            XCTAssertEqual(practice.question, prompt)
            practice.chooseAnswer(id: try XCTUnwrap(practice.answerChoices.first(where: \.isCorrect)).id)
            practice.navigateToNextQuestion()
        }

        XCTAssertTrue(practice.reachedEnd)
        XCTAssertEqual(practice.score, 2)
        XCTAssertTrue(practice.missedQuestions.isEmpty)
        XCTAssertEqual(history.scores, [1])
        XCTAssertEqual(service.requestedSettings.count, 1)
    }

    @MainActor
    func testReplayResetsGameAndFailedReplayCanRetry() async throws {
        let service = StubTriviaService([
            .success([question()]),
            .failure(URLError(.notConnectedToInternet)),
            .success([question(), question()])
        ])
        let manager = TriviaManager(service: service)
        await manager.fetchTrivia()
        manager.chooseAnswer(id: try XCTUnwrap(manager.answerChoices.first(where: \.isCorrect)).id)
        manager.navigateToNextQuestion()
        XCTAssertTrue(manager.reachedEnd)

        await manager.fetchTrivia()
        XCTAssertEqual(manager.loadFailure?.recovery, .retry)
        XCTAssertFalse(manager.isLoading)
        XCTAssertEqual(manager.score, 1)
        XCTAssertEqual(manager.roundAnswers.count, 1)

        manager.dismissReplayFailure()
        XCTAssertNil(manager.loadFailure)
        XCTAssertTrue(manager.reachedEnd)
        XCTAssertEqual(manager.score, 1)

        await manager.fetchTrivia()
        XCTAssertNil(manager.loadFailure)
        XCTAssertFalse(manager.reachedEnd)
        XCTAssertFalse(manager.answerSelected)
        XCTAssertEqual(manager.score, 0)
        XCTAssertTrue(manager.roundAnswers.isEmpty)
        XCTAssertEqual(manager.index, 0)
        XCTAssertEqual(manager.length, 2)
    }

    @MainActor
    func testEmptyResponseShowsErrorWithoutInvalidProgress() async {
        let manager = TriviaManager(service: StubTriviaService([.success([])]))
        await manager.fetchTrivia()
        XCTAssertEqual(manager.loadFailure?.recovery, .changeSettings)
        XCTAssertFalse(manager.isLoading)
        XCTAssertFalse(manager.hasQuestions)
        XCTAssertEqual(manager.progress, 0)
    }

    @MainActor
    func testInsufficientQuestionsPromptsForDifferentSettings() async {
        let error = TriviaError.api(1)
        let manager = TriviaManager(service: StubTriviaService([.failure(error)]))
        await manager.fetchTrivia()
        XCTAssertEqual(manager.loadFailure?.recovery, .changeSettings)
        XCTAssertEqual(manager.loadFailure?.message, error.localizedDescription)
    }

    @MainActor
    func testCancelledLoadCanBeRetried() async {
        let manager = TriviaManager(service: StubTriviaService([
            .failure(CancellationError()), .success([question()])
        ]))
        await manager.fetchTrivia()
        XCTAssertNil(manager.loadFailure)
        XCTAssertFalse(manager.isLoading)
        await manager.fetchTrivia()
        XCTAssertTrue(manager.hasQuestions)
    }

    @MainActor
    func testReplayUsesSameSettings() async {
        let settings = TriviaSettings(
            questionCount: 7,
            category: TriviaCategory(id: 21, name: "Sports"),
            questionType: .trueOrFalse,
            difficulty: .easy
        )
        let service = StubTriviaService([.success([question()]), .success([question()])])
        let manager = TriviaManager(settings: settings, service: service)
        await manager.fetchTrivia()
        await manager.fetchTrivia()
        XCTAssertEqual(service.requestedSettings, [settings, settings])
        XCTAssertEqual(manager.settings, settings)
    }

    private func question() -> TriviaQuestion {
        TriviaQuestion(question: "Who is the cat?", correctAnswer: "Tom", incorrectAnswers: ["Jerry"])
    }
}

@MainActor
private final class StubRoundHistory: RoundRecording {
    private(set) var scores: [Int] = []

    func record(settings: TriviaSettings, score: Int, questionCount: Int) {
        scores.append(score)
    }
}

private final class StubTriviaService: TriviaLoading {
    private var responses: [Result<[TriviaQuestion], Error>]
    private(set) var requestedSettings: [TriviaSettings] = []

    init(_ responses: [Result<[TriviaQuestion], Error>]) {
        self.responses = responses
    }

    func fetchQuestions(settings: TriviaSettings) async throws -> [TriviaQuestion] {
        requestedSettings.append(settings)
        return try responses.removeFirst().get()
    }
}
