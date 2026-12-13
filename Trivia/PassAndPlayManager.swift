//
//  PassAndPlayManager.swift
//  Trivia
//
//  Created by Stefan Bayne on 12/13/26.
//

import Combine
import Foundation

/// Owns a two-player round and keeps each turn behind an explicit handoff.
@MainActor
final class PassAndPlayManager: ObservableObject {
    enum Phase { case loading, handoff, question, feedback, results, failure }

    struct Player: Identifiable {
        let id: Int
        let name: String
        var score = 0
    }

    @Published private(set) var phase: Phase = .loading
    @Published private(set) var players: [Player]
    @Published private(set) var index = 0
    @Published private(set) var answers: [Answer] = []
    @Published private(set) var selectedAnswerID: UUID?
    @Published private(set) var errorMessage: String?
    @Published private(set) var retryAt: Date?

    private let service: any TriviaLoading
    private var questions: [TriviaData.Question] = []
    private let questionCount = 10
    private var isFetching = false

    var currentPlayer: Player { players[index % players.count] }
    var currentQuestion: TriviaData.Question? { questions.indices.contains(index) ? questions[index] : nil }
    var questionText: String { currentQuestion?.question ?? "" }
    var questionTopic: String? { currentQuestion?.category }
    var selectedAnswer: Answer? { answers.first { $0.id == selectedAnswerID } }
    var correctAnswer: Answer? { answers.first(where: \.isCorrect) }
    var answerRows: [TriviaManager.AnswerRow] {
        answers.enumerated().map { index, answer in
            let state: TriviaManager.AnswerRow.State
            if phase == .question {
                state = .available
            } else if answer.isCorrect {
                state = .correct
            } else if answer.id == selectedAnswerID {
                state = .incorrect
            } else {
                state = .locked
            }
            return .init(
                id: answer.id,
                text: answer.text,
                marker: String(UnicodeScalar(65 + index) ?? "•"),
                state: state
            )
        }
    }
    var answerFeedback: String? {
        guard phase == .feedback, let selectedAnswer, let correctAnswer else { return nil }
        return selectedAnswer.isCorrect
            ? String(localized: "Correct.")
            : String(localized: "Incorrect. The correct answer is \(correctAnswer.text).")
    }
    var canReturnToResults: Bool { !questions.isEmpty && index == questions.count }
    var progress: Double { Double(index + 1) / Double(questionCount) }
    var winnerNames: String {
        let best = players.map(\.score).max() ?? 0
        let winners = players.filter { $0.score == best }.map(\.name)
        return winners.count == 1 ? "\(winners[0]) wins" : "It's a tie"
    }

    init(names: [String], service: any TriviaLoading = TriviaService()) {
        let defaults = ["Player 1", "Player 2"]
        players = defaults.indices.map { index in
            let name = names.indices.contains(index) ? names[index].trimmingCharacters(in: .whitespacesAndNewlines) : ""
            return Player(id: index, name: name.isEmpty ? defaults[index] : name)
        }
        self.service = service
    }

    /// Loads one deck for all turns. A failed replay leaves the previous results available.
    func load() async {
        guard !isFetching, retryAt.map({ Date() >= $0 }) ?? true else { return }
        let previousPhase = phase
        isFetching = true
        phase = .loading
        errorMessage = nil
        retryAt = nil
        defer { isFetching = false }
        do {
            let deck = try await service.fetchQuestions(settings: TriviaSettings(questionCount: questionCount))
            try Task.checkCancellation()
            guard deck.count == questionCount else { throw TriviaError.noQuestions }
            questions = deck
            players.indices.forEach { players[$0].score = 0 }
            index = 0
            answers = []
            selectedAnswerID = nil
            phase = .handoff
        } catch {
            guard !Task.isCancelled, !(error is CancellationError) else {
                phase = previousPhase
                return
            }
            errorMessage = error.localizedDescription
            if case .rateLimited(let deadline) = error as? TriviaError {
                retryAt = deadline
            }
            phase = .failure
        }
    }

    func revealQuestion() {
        guard phase == .handoff, let question = currentQuestion else { return }
        answers = question.answers
        selectedAnswerID = nil
        phase = .question
    }

    func chooseAnswer(id: UUID) {
        guard phase == .question, let answer = answers.first(where: { $0.id == id }) else { return }
        selectedAnswerID = id
        if answer.isCorrect { players[index % players.count].score += 1 }
        phase = .feedback
    }

    func advance() {
        guard phase == .feedback else { return }
        index += 1
        answers = []
        selectedAnswerID = nil
        phase = index == questions.count ? .results : .handoff
    }

    func returnToResults() {
        guard phase == .failure, canReturnToResults else { return }
        errorMessage = nil
        retryAt = nil
        phase = .results
    }
}
