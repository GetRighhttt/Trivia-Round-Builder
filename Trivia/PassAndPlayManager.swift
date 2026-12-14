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
        fileprivate var streak = 0
    }

    @Published private(set) var phase: Phase = .loading
    @Published private(set) var players: [Player]
    @Published private(set) var index = 0
    @Published private(set) var answers: [Answer] = []
    @Published private(set) var selectedAnswerID: UUID?
    @Published private(set) var errorMessage: String?
    @Published private(set) var retryAt: Date?

    private let service: any TriviaLoading
    private var questions: [TriviaQuestion] = []
    let settings: TriviaSettings
    var questionCount: Int { settings.questionCount }
    var questionsPerPlayer: Int { questionCount / players.count }
    var questionProgress: String { "Question \(min(index + 1, questionCount)) of \(questionCount)" }
    var nextActionTitle: String { index + 1 == questionCount ? "See results" : "Pass the phone" }
    private var isFetching = false

    var currentPlayer: Player { players[index % players.count] }
    var currentQuestion: TriviaQuestion? { questions.indices.contains(index) ? questions[index] : nil }
    var questionText: String { currentQuestion?.question ?? "" }
    var questionTopic: String? { currentQuestion?.category }
    var selectedAnswer: Answer? { answers.first { $0.id == selectedAnswerID } }
    var correctAnswer: Answer? { answers.first(where: \.isCorrect) }
    private let answerMapper = AnswerPresentationMapper()

    var answerRows: [AnswerRow] {
        answerMapper.rows(from: answers, selectedID: selectedAnswerID)
    }

    var answerFeedback: String? {
        guard phase == .feedback else { return nil }
        return answerMapper.feedback(from: answers, selectedID: selectedAnswerID)?.message
    }

    /// The active player's milestone, shown only on the turn that earned it.
    var streakMilestone: Int? {
        guard phase == .feedback else { return nil }
        let streak = currentPlayer.streak
        return streak == 3 || streak == 5 ? streak : nil
    }

    var canReturnToResults: Bool { !questions.isEmpty && index == questions.count }
    var progress: Double { Double(index + 1) / Double(questionCount) }
    var winnerNames: String {
        let best = players.map(\.score).max() ?? 0
        let winners = players.filter { $0.score == best }.map(\.name)
        return winners.count == 1 ? "\(winners[0]) wins" : "It's a tie"
    }

    /// Creates a two-player session using an even total question count from 2 through 50.
    /// Invalid counts fail before a request; replay keeps the same filters and turn count.
    init(names: [String], settings: TriviaSettings = TriviaSettings(questionCount: 10), service: any TriviaLoading = TriviaService()) {
        self.settings = settings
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
            guard settings.isValid, questionCount.isMultiple(of: players.count) else {
                throw TriviaError.invalidQuestionCount
            }
            let deck = try await service.fetchQuestions(settings: settings)
            try Task.checkCancellation()
            guard deck.count == questionCount else { throw TriviaError.noQuestions }
            questions = deck
            players = players.map { Player(id: $0.id, name: $0.name) }
            index = 0
            answers = []
            selectedAnswerID = nil
            phase = .handoff
        } catch {
            guard
                !Task.isCancelled,
                !(error is CancellationError),
                (error as? URLError)?.code != .cancelled
            else {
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
        let playerIndex = index % players.count
        if answer.isCorrect {
            players[playerIndex].score += 1
            players[playerIndex].streak += 1
        } else {
            players[playerIndex].streak = 0
        }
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
