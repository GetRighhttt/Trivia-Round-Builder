//
//  RoundHistoryRepository.swift
//  Trivia
//
//  Created by Stefan Bayne on 12/13/26.
//

import CoreData
import Foundation

/// Persists completed rounds independently of the screen's observable state.
@MainActor
protocol RoundHistoryRepository {
    func save(_ round: RoundSummary) throws
    func recentRounds(limit: Int) throws -> [RoundSummary]
    func bestScore(for settings: TriviaSettings) throws -> Int?
}

/// Stores immutable round snapshots in Core Data; recent fetches are bounded while bests survive.
@MainActor
final class CoreDataRoundHistoryRepository: RoundHistoryRepository {
    private let context: NSManagedObjectContext
    private let startupError: Error?

    /// Imports legacy JSON only after a successful transactional save and retains the original for recovery.
    init(storeURL: URL? = nil, inMemory: Bool = false, legacyDefaults: UserDefaults = .standard) {
        let model = NSManagedObjectModel()
        let entity = NSEntityDescription()
        entity.name = "CompletedRound"
        entity.managedObjectClassName = "NSManagedObject"
        entity.properties = [
            Self.attribute("id", .UUIDAttributeType),
            Self.attribute("completedAt", .dateAttributeType),
            Self.attribute("settingsKey", .stringAttributeType),
            Self.attribute("score", .integer64AttributeType),
            Self.attribute("snapshot", .binaryDataAttributeType)
        ]
        entity.uniquenessConstraints = [["id"]]
        model.entities = [entity]
        let coordinator = NSPersistentStoreCoordinator(managedObjectModel: model)
        context = NSManagedObjectContext(concurrencyType: .mainQueueConcurrencyType)
        context.persistentStoreCoordinator = coordinator
        do {
            let url = inMemory ? URL(fileURLWithPath: "/dev/null")
                : storeURL ?? NSPersistentContainer.defaultDirectoryURL().appendingPathComponent("TriviaRounds.sqlite")
            if !inMemory {
                try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
            }
            try coordinator.addPersistentStore(ofType: inMemory ? NSInMemoryStoreType : NSSQLiteStoreType,
                                               configurationName: nil, at: inMemory ? nil : url)
            startupError = nil
        } catch {
            startupError = error
        }
        guard startupError == nil,
              let data = legacyDefaults.data(forKey: "soloRoundHistory.v1"),
              let rounds = try? JSONDecoder().decode([RoundSummary].self, from: data) else { return }
        do {
            for round in rounds {
                let request = NSFetchRequest<NSManagedObject>(entityName: "CompletedRound")
                request.predicate = NSPredicate(format: "id == %@", round.id as NSUUID)
                if try context.count(for: request) == 0 { try insert(round) }
            }
            try context.save()
        } catch {
            context.rollback()
        }
    }

    /// Saves atomically; rollback leaves previously saved rounds intact after a failure.
    func save(_ round: RoundSummary) throws {
        if let startupError { throw startupError }
        do {
            try insert(round)
            try context.save()
        } catch {
            context.rollback()
            throw error
        }
    }

    func recentRounds(limit: Int) throws -> [RoundSummary] {
        if let startupError { throw startupError }
        let request = NSFetchRequest<NSManagedObject>(entityName: "CompletedRound")
        request.sortDescriptors = [NSSortDescriptor(key: "completedAt", ascending: false)]
        request.fetchLimit = max(1, limit)
        return try context.fetch(request).map { object in
            guard let data = object.value(forKey: "snapshot") as? Data else { throw CocoaError(.coderReadCorrupt) }
            return try JSONDecoder().decode(RoundSummary.self, from: data)
        }
    }

    func bestScore(for settings: TriviaSettings) throws -> Int? {
        if let startupError { throw startupError }
        let request = NSFetchRequest<NSManagedObject>(entityName: "CompletedRound")
        request.predicate = NSPredicate(format: "settingsKey == %@", Self.key(settings))
        request.sortDescriptors = [NSSortDescriptor(key: "score", ascending: false)]
        request.fetchLimit = 1
        return try context.fetch(request).first?.value(forKey: "score") as? Int
    }

    private func insert(_ round: RoundSummary) throws {
        let data = try JSONEncoder().encode(round)
        let object = NSEntityDescription.insertNewObject(forEntityName: "CompletedRound", into: context)
        object.setValue(round.id, forKey: "id")
        object.setValue(round.completedAt, forKey: "completedAt")
        object.setValue(Self.key(round.settings), forKey: "settingsKey")
        object.setValue(round.score, forKey: "score")
        object.setValue(data, forKey: "snapshot")
    }

    private static func key(_ settings: TriviaSettings) -> String {
        "\(settings.category?.id ?? -1)|\(settings.questionCount)|\(settings.difficulty.rawValue)|\(settings.questionType.rawValue)"
    }

    private static func attribute(_ name: String, _ type: NSAttributeType) -> NSAttributeDescription {
        let attribute = NSAttributeDescription()
        attribute.name = name
        attribute.attributeType = type
        attribute.isOptional = false
        return attribute
    }
}
