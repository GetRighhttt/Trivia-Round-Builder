//
//  TriviaManager.swift
//  Trivia
//
//  Created by Stefan Bayne on 11/14/22.
//

import Combine
import Foundation

@MainActor
final class TriviaManager: ObservableObject {
    enum RoundState {
        case idle
        case loading
        case empty
        case failed
        case playing
        case finished
    }

    @Published private(set) var roundState = RoundState.idle
    @Published private(set) var length = 0
    @Published private(set) var index = 0
    @Published private(set) var selectedAnswerID: UUID?
    @Published private(set) var question: AttributedString = ""
    @Published private(set) var answerChoices: [Answer] = []
    @Published private(set) var progress: CGFloat = 0
    @Published private(set) var score = 0

    var answerSelected: Bool { selectedAnswerID != nil }

    private let session: URLSession
    private var questions: [TriviaQuestion] = []
    private let taskScope = ViewModelTaskScope()
    private var roundRequest: Task<Void, Never>?

    init(session: URLSession = .shared) {
        self.session = session
    }

    func startRound() {
        guard roundState != .loading, roundState != .playing else { return }

        resetQuestions()
        roundState = .loading
        let session = session
        roundRequest = Task.scoped(
            to: taskScope,
            operation: {
                try await Self.loadQuestions(using: session)
            },
            onSuccess: { [weak self] questions in
                self?.showRound(questions)
                self?.roundRequest = nil
            },
            onFailure: { [weak self] _ in
                self?.roundState = .failed
                self?.roundRequest = nil
            }
        )
    }

    func cancelRound() {
        taskScope.cancelAll()
        roundRequest = nil
        resetQuestions()
        roundState = .idle
    }

    func navigateToNextQuestion() {
        guard roundState == .playing, answerSelected else { return }

        if index + 1 < length {
            index += 1
            setQuestion()
        } else {
            roundState = .finished
        }
    }

    func chooseAnswer(answer: Answer) {
        guard roundState == .playing,
              !answerSelected,
              let selection = answerChoices.first(where: { $0.id == answer.id })
        else { return }

        selectedAnswerID = selection.id
        if selection.isCorrect {
            score += 1
        }
    }

    private func showRound(_ questions: [TriviaQuestion]) {
        guard !questions.isEmpty else {
            roundState = .empty
            return
        }

        self.questions = questions
        length = questions.count
        setQuestion()
        roundState = .playing
    }

    private func setQuestion() {
        let currentQuestion = questions[index]
        selectedAnswerID = nil
        question = formattedText(currentQuestion.text)
        answerChoices = currentQuestion.answers.shuffled().map { option in
            Answer(text: formattedText(option.text), isCorrect: option.isCorrect)
        }
        progress = CGFloat(index + 1) / CGFloat(length)
    }

    private func formattedText(_ text: String) -> AttributedString {
        (try? AttributedString(markdown: text)) ?? AttributedString(text)
    }

    private func resetQuestions() {
        questions = []
        length = 0
        index = 0
        selectedAnswerID = nil
        question = ""
        answerChoices = []
        progress = 0
        score = 0
    }

    private nonisolated static func loadQuestions(using session: URLSession) async throws -> [TriviaQuestion] {
        guard let url = URL(string: "https://opentdb.com/api.php?amount=30&category=32&difficulty=medium") else {
            throw URLError(.badURL)
        }
        let request = URLRequest(url: url, timeoutInterval: 15)
        let (data, response) = try await session.data(for: request)
        guard (response as? HTTPURLResponse)?.statusCode == 200 else {
            throw URLError(.badServerResponse)
        }

        return try questions(from: data)
    }

    /// Decodes the API status and maps successful records into playable questions.
    private nonisolated static func questions(from data: Data) throws -> [TriviaQuestion] {
        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        let payload = try decoder.decode(TriviaData.self, from: data)

        switch payload.responseCode {
        case 0:
            return payload.results.map { result in
                let correct = TriviaQuestion.Option(text: result.correctAnswer, isCorrect: true)
                let incorrect = result.incorrectAnswers.map {
                    TriviaQuestion.Option(text: $0, isCorrect: false)
                }
                return TriviaQuestion(text: result.question, answers: [correct] + incorrect)
            }
        case 1:
            return []
        default:
            throw URLError(.badServerResponse)
        }
    }
}
