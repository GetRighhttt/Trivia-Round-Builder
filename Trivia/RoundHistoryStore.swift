//
//  RoundHistoryStore.swift
//  Trivia
//
//  Created by Stefan Bayne on 12/13/26.
//

import Combine
import Foundation

/// A completed solo round. Scores are comparable only when all settings match.
struct RoundSummary: Codable, Identifiable {
    let id: UUID
    let completedAt: Date
    let settings: TriviaSettings
    let score: Int
    let questionCount: Int

    var topic: String { settings.category?.name ?? "Mixed topics" }
}

/// Saves a round at its single completion transition.
@MainActor
protocol RoundRecording {
    func record(settings: TriviaSettings, score: Int, questionCount: Int)
}

/// Keeps local solo rounds and exposes best scores for matching round settings.
@MainActor
final class RoundHistoryStore: ObservableObject, RoundRecording {
    @Published private(set) var recentRounds: [RoundSummary]

    private let repository: RoundHistoryRepository
    @Published private(set) var persistenceError: String?

    init(repository: RoundHistoryRepository? = nil) {
        self.repository = repository ?? CoreDataRoundHistoryRepository()
        recentRounds = []
        reload()
    }

    func record(settings: TriviaSettings, score: Int, questionCount: Int) {
        let summary = RoundSummary(id: UUID(), completedAt: Date(), settings: settings,
                                   score: score, questionCount: questionCount)
        do {
            try repository.save(summary)
            reload()
        } catch {
            persistenceError = "Your round could not be saved."
        }
    }

    func bestScore(for settings: TriviaSettings) -> Int? {
        try? repository.bestScore(for: settings)
    }

    private func reload() {
        do {
            recentRounds = try repository.recentRounds(limit: 20)
            persistenceError = nil
        } catch {
            persistenceError = "Your saved rounds could not be loaded."
        }
    }
}
