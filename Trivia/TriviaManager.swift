//
//  TriviaManager.swift
//  Trivia
//
//  Created by Stefan Bayne on 10/29/26.
//

import Combine
import Foundation

/// Owns a round from loading through scoring and accepts only one answer per question.
///
/// - Author: Stefan Bayne
/// - Since: 2026-10-29
@MainActor
final class TriviaManager: ObservableObject {
    struct AnswerRow: Identifiable {
        enum State {
            case available
            case locked
            case correct
            case incorrect
        }

        let id: UUID
        let text: String
        let marker: String
        let state: State
    }

    struct AnswerFeedback: Equatable {
        let message: String
        let isCorrect: Bool
    }

    /// Captures the question and chosen answer before the next question replaces them.
    struct RoundAnswer: Equatable, Identifiable {
        let questionNumber: Int
        let question: String
        let topic: String?
        let selectedAnswer: String
        let correctAnswer: String
        let isCorrect: Bool

        var id: Int { questionNumber }
    }

    @Published private(set) var isLoading = false
    @Published private(set) var loadFailure: TriviaLoadFailure?
    @Published private(set) var index = 0
    @Published private(set) var reachedEnd = false
    @Published private(set) var selectedAnswerID: UUID?
    @Published private(set) var question = ""
    @Published private(set) var questionTopic: String?
    @Published private(set) var answerChoices: [Answer] = []
    @Published private(set) var score = 0
    @Published private(set) var length = 0
    @Published private(set) var roundAnswers: [RoundAnswer] = []

    private let service: any TriviaLoading
    let settings: TriviaSettings
    private var questions: [TriviaData.Question] = []

    var answerSelected: Bool { selectedAnswerID != nil }
    var answerRows: [AnswerRow] {
        answerChoices.enumerated().map { index, answer in
            let state: AnswerRow.State
            if !answerSelected {
                state = .available
            } else if answer.isCorrect {
                state = .correct
            } else if answer.id == selectedAnswerID {
                state = .incorrect
            } else {
                state = .locked
            }
            return AnswerRow(
                id: answer.id,
                text: answer.text,
                marker: String(UnicodeScalar(65 + index) ?? "•"),
                state: state
            )
        }
    }

    var answerFeedback: AnswerFeedback? {
        guard
            let selectedAnswerID,
            let correctAnswer = answerChoices.first(where: \.isCorrect)
        else {
            return nil
        }
        if selectedAnswerID == correctAnswer.id {
            return AnswerFeedback(message: String(localized: "Correct."), isCorrect: true)
        }
        return AnswerFeedback(
            message: String(localized: "Incorrect. The correct answer is \(correctAnswer.text)."),
            isCorrect: false
        )
    }

    var hasQuestions: Bool { !questions.isEmpty }
    var missedAnswers: [RoundAnswer] { roundAnswers.filter { !$0.isCorrect } }
    var progress: Double { length == 0 ? 0 : Double(index + 1) / Double(length) }

    init(settings: TriviaSettings = TriviaSettings(), service: any TriviaLoading = TriviaService()) {
        self.settings = settings
        self.service = service
    }

    func fetchTrivia() async {
        guard !isLoading else { return }
        isLoading = true
        loadFailure = nil
        defer { isLoading = false }

        do {
            let loadedQuestions = try await service.fetchQuestions(settings: settings)
            try Task.checkCancellation()
            guard !loadedQuestions.isEmpty else { throw TriviaError.noQuestions }
            questions = loadedQuestions
            length = questions.count
            index = 0
            score = 0
            roundAnswers = []
            reachedEnd = false
            setQuestion()
        } catch {
            // Leaving the game cancels its view task; returning can load again.
            guard
                !Task.isCancelled,
                !(error is CancellationError),
                (error as? URLError)?.code != .cancelled
            else {
                return
            }
            loadFailure = TriviaLoadFailure(error: error)
        }
    }

    func navigateToNextQuestion() {
        guard
            answerSelected,
            !reachedEnd,
            !isLoading
        else {
            return
        }
        if index + 1 < length {
            index += 1
            setQuestion()
        } else {
            reachedEnd = true
        }
    }

    func dismissReplayFailure() {
        guard reachedEnd, !isLoading else { return }
        loadFailure = nil
    }

    func chooseAnswer(id: UUID) {
        guard
            !answerSelected,
            !reachedEnd,
            !isLoading,
            let choice = answerChoices.first(where: { $0.id == id }),
            let correctAnswer = answerChoices.first(where: \.isCorrect)
        else {
            return
        }
        selectedAnswerID = choice.id
        roundAnswers.append(RoundAnswer(
            questionNumber: index + 1,
            question: question,
            topic: questionTopic,
            selectedAnswer: choice.text,
            correctAnswer: correctAnswer.text,
            isCorrect: choice.isCorrect
        ))
        if choice.isCorrect {
            score += 1
        }
    }

    private func setQuestion() {
        selectedAnswerID = nil
        let currentQuestion = questions[index]
        question = currentQuestion.question
        questionTopic = currentQuestion.category
        answerChoices = currentQuestion.answers
    }
}

/// Pairs a round failure with the next action and any server retry deadline.
struct TriviaLoadFailure {
    enum Recovery {
        case changeSettings
        case retry
    }

    let message: String
    let recovery: Recovery
    let retryAt: Date?

    init(error: Error) {
        message = error.localizedDescription
        let triviaError = error as? TriviaError
        if case .rateLimited(let date) = triviaError {
            retryAt = date
        } else {
            retryAt = nil
        }
        switch triviaError {
        case .api(1), .api(2), .noQuestions, .invalidQuestionCount:
            recovery = .changeSettings
        default:
            recovery = .retry
        }
    }
}
