//
//  RoundHistoryStoreTests.swift
//  Trivia
//
//  Created by Stefan Bayne on 12/13/26.
//

import XCTest
@testable import TriviaCore

/// Checks durable scores and matching-settings comparisons.
final class RoundHistoryStoreTests: XCTestCase {
    @MainActor
    func testCompletedRoundsPersistAndBestUsesMatchingSettings() throws {
        let suite = "TriviaRoundHistoryTests.\(UUID())"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let settings = TriviaSettings(questionCount: 10)
        let other = TriviaSettings(questionCount: 5)
        let repository = CoreDataRoundHistoryRepository(inMemory: true, legacyDefaults: defaults)
        let store = RoundHistoryStore(repository: repository)

        store.record(settings: settings, score: 7, questionCount: 10)
        store.record(settings: other, score: 5, questionCount: 5)
        store.record(settings: settings, score: 4, questionCount: 10)

        let reloaded = RoundHistoryStore(repository: repository)
        XCTAssertEqual(reloaded.recentRounds.map(\.score), [4, 5, 7])
        XCTAssertEqual(reloaded.bestScore(for: settings), 7)
        XCTAssertEqual(reloaded.bestScore(for: other), 5)

        let named = TriviaSettings(questionCount: 10, category: TriviaCategory(id: 9, name: "General Knowledge"))
        store.record(settings: named, score: 8, questionCount: 10)
        let renamed = TriviaSettings(questionCount: 10, category: TriviaCategory(id: 9, name: "General Trivia"))
        XCTAssertEqual(store.bestScore(for: renamed), 8)
    }

    @MainActor
    func testRecentLimitPreservesBestAfterRepositoryReload() throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: directory) }
        let url = directory.appendingPathComponent("rounds.sqlite")
        let suite = "TriviaRoundHistoryTests.\(UUID())"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let settings = TriviaSettings(questionCount: 10)
        do {
            let repository = CoreDataRoundHistoryRepository(storeURL: url, legacyDefaults: defaults)
            for index in 0..<25 {
                try repository.save(RoundSummary(id: UUID(), completedAt: Date(timeIntervalSince1970: Double(index)),
                                                 settings: settings, score: index == 0 ? 10 : 1, questionCount: 10))
            }
        }
        let reloaded = CoreDataRoundHistoryRepository(storeURL: url, legacyDefaults: defaults)
        XCTAssertEqual(try reloaded.recentRounds(limit: 20).count, 20)
        XCTAssertEqual(try reloaded.bestScore(for: settings), 10)
    }

    @MainActor
    func testCorruptHistoryStartsEmpty() throws {
        let suite = "TriviaRoundHistoryTests.\(UUID())"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        defaults.set(Data("invalid".utf8), forKey: "soloRoundHistory.v1")
        XCTAssertTrue(RoundHistoryStore(repository: CoreDataRoundHistoryRepository(inMemory: true, legacyDefaults: defaults)).recentRounds.isEmpty)
    }
}
