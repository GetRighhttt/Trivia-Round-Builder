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

    private let service: (any TriviaLoading)?
    private let roundHistory: (any RoundRecording)?
    let settings: TriviaSettings
    private var questions: [TriviaQuestion] = []

    var answerSelected: Bool { selectedAnswerID != nil }
    private let answerMapper = AnswerPresentationMapper()

    var answerRows: [AnswerRow] {
        answerMapper.rows(from: answerChoices, selectedID: selectedAnswerID)
    }

    var answerFeedback: AnswerFeedback? {
        answerMapper.feedback(from: answerChoices, selectedID: selectedAnswerID)
    }

    /// The milestone reached by the current answer, visible only during feedback.
    var streakMilestone: Int? {
        guard answerSelected, !reachedEnd, !isLoading else { return nil }
        let streak = roundAnswers.reversed().prefix(while: \.isCorrect).count
        return streak == 3 || streak == 5 ? streak : nil
    }

    var hasQuestions: Bool { !questions.isEmpty }
    var missedAnswers: [RoundAnswer] { roundAnswers.filter { !$0.isCorrect } }

    /// The complete playable questions missed in the finished round, in round order.
    var missedQuestions: [TriviaQuestion] {
        guard reachedEnd else { return [] }
        return zip(questions, roundAnswers).compactMap { question, answer in
            answer.isCorrect ? nil : question
        }
    }

    var progress: Double { length == 0 ? 0 : Double(index + 1) / Double(length) }

    init(
        settings: TriviaSettings = TriviaSettings(),
        service: any TriviaLoading = TriviaService(),
        roundHistory: (any RoundRecording)? = nil
    ) {
        self.settings = settings
        self.service = service
        self.roundHistory = roundHistory
    }

    /// Opens a local practice round from prior questions without fetching or recording a score.
    init(practiceQuestions: [TriviaQuestion]) {
        settings = TriviaSettings(questionCount: practiceQuestions.count)
        service = nil
        roundHistory = nil
        resetRound(with: practiceQuestions)
    }

    func fetchTrivia() async {
        guard let service, !isLoading else { return }
        isLoading = true
        loadFailure = nil
        defer { isLoading = false }

        do {
            let loadedQuestions = try await service.fetchQuestions(settings: settings)
            try Task.checkCancellation()
            guard !loadedQuestions.isEmpty else { throw TriviaError.noQuestions }
            resetRound(with: loadedQuestions)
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
            roundHistory?.record(settings: settings, score: score, questionCount: length)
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

    private func resetRound(with questions: [TriviaQuestion]) {
        self.questions = questions
        length = questions.count
        index = 0
        score = 0
        roundAnswers = []
        reachedEnd = false
        if !questions.isEmpty { setQuestion() }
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
        case .api(1), .api(2), .noQuestions, .invalidQuestionCount, .exhaustedSession:
            recovery = .changeSettings
        default:
            recovery = .retry
        }
    }
}
