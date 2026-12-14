//
//  PassAndPlayView.swift
//  Trivia
//
//  Created by Stefan Bayne on 12/13/26.
//

import SwiftUI

/// Sets up two local players and presents private handoffs between their turns.
struct PassAndPlayView: View {
    let onHome: () -> Void
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @State private var names = ["Player 1", "Player 2"]
    @State private var manager: PassAndPlayManager?
    @State private var loadID = UUID()
    @State private var confirmsExit = false
    @State private var draft = TriviaSettings(questionCount: 10)
    @State private var questionsPerPlayer = 5
    @State private var showsBuilder = false
    @StateObject private var categories = CategoryStore()
    @State private var categoryLoadID = UUID()

    var body: some View {
        Group {
            if let manager {
                game(manager)
            } else {
                setup
            }
        }
        .navigationTitle("Pass & Play")
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarBackButtonHidden(manager != nil)
        .toolbar {
            if manager != nil {
                ToolbarItem(placement: .cancellationAction) {
                    Button("End game") { confirmsExit = true }
                }
            }
        }
        .confirmationDialog("End this game?", isPresented: $confirmsExit, titleVisibility: .visible) {
            Button("End game", role: .destructive, action: onHome)
            Button("Keep playing", role: .cancel) {}
        }
        .background { TriviaPaper() }
    }

    private var setup: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                HStack {
                    Text("Quiz night, one phone")
                        .triviaTitle()
                        .accessibilityAddTraits(.isHeader)
                    Spacer(minLength: 0)
                    if !dynamicTypeSize.isAccessibilitySize {
                        TriviaHost(pose: .flying, width: 105)
                    }
                }
                Text("Take turns answering questions. Pass the phone when the handoff screen appears.")
                    .foregroundStyle(TriviaTheme.titleInk.opacity(0.8))
                ForEach(names.indices, id: \.self) { index in
                    TextField("Player \(index + 1) name", text: $names[index])
                        .textInputAutocapitalization(.words)
                        .accessibilityLabel("Player \(index + 1) name")
                        .padding(14)
                        .triviaPanel(TriviaTheme.surface)
                }
                DisclosureGroup("Build a round", isExpanded: $showsBuilder) {
                    roundSettings
                }
                .triviaCard()
                Text("\(questionsPerPlayer) questions each · \(draft.difficulty.title) · \(draft.questionType.title)")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                Button {
                    var settings = draft
                    settings.questionCount = questionsPerPlayer * 2
                    manager = PassAndPlayManager(names: names, settings: settings)
                } label: {
                    PrimaryButton(text: "Start game")
                }
                .buttonStyle(.plain)
            }
            .frame(maxWidth: 520, alignment: .leading)
            .padding(24)
            .frame(maxWidth: .infinity)
        }
    }

    private var roundSettings: some View {
        VStack(alignment: .leading, spacing: 16) {
            Picker("Topic", selection: $draft.category) {
                Text("All topics").tag(nil as TriviaCategory?)
                ForEach(categories.categories) { category in
                    Text(category.name).tag(Optional(category))
                }
            }
            if categories.isLoading {
                ProgressView("Finding topics…")
            } else if let message = categories.errorMessage {
                Text(message).font(.footnote).foregroundStyle(.secondary)
                Button("Retry topics") { categoryLoadID = UUID() }
            }
            Picker("Difficulty", selection: $draft.difficulty) {
                ForEach(TriviaSettings.Difficulty.allCases) { level in
                    Text(level.title).tag(level)
                }
            }
            Picker("Format", selection: $draft.questionType) {
                ForEach(TriviaSettings.QuestionType.allCases) { type in
                    Text(type.title).tag(type)
                }
            }
            Stepper("\(questionsPerPlayer) questions per player", value: $questionsPerPlayer, in: 1...25)
            Text("\(questionsPerPlayer * 2) questions total")
                .font(.footnote).foregroundStyle(.secondary)
        }
        .padding(.top, 12)
        .task(id: categoryLoadID) { await categories.loadCategories() }
    }

    private func game(_ manager: PassAndPlayManager) -> some View {
        PassAndPlayGameView(manager: manager, loadID: $loadID, onHome: onHome) {
            self.manager = nil
            showsBuilder = true
        }
    }
}

private struct PassAndPlayGameView: View {
    @ObservedObject var manager: PassAndPlayManager
    @Binding var loadID: UUID
    let onHome: () -> Void
    let onEdit: () -> Void

    var body: some View {
        Group {
            switch manager.phase {
            case .loading:
                ProgressView("Getting your game ready")
                    .controlSize(.large)
            case .handoff:
                handoff
            case .question, .feedback:
                question
            case .results:
                results
            case .failure:
                failure
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .task(id: loadID) { await manager.load() }
    }

    private var handoff: some View {
        GeometryReader { geometry in
            ScrollView {
                VStack(spacing: 18) {
                    TriviaHost(pose: .flying, width: 220)
                        .triviaRoundEntrance(.handoff)
                    Text("Pass the phone")
                        .font(.triviaDisplay(24))
                        .tracking(0.7)
                        .foregroundStyle(TriviaTheme.ink)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 6)
                        .triviaPanel(TriviaTheme.gold, stroke: TriviaTheme.outline)
                        .rotationEffect(.degrees(-3))
                    Text("\(manager.currentPlayer.name)'s turn")
                        .triviaTitle()
                        .multilineTextAlignment(.center)
                        .accessibilityAddTraits(.isHeader)
                        .triviaRoundEntrance(.handoff)
                    Text(manager.questionProgress)
                        .font(.system(.headline, design: .rounded))
                        .foregroundStyle(.secondary)
                    Button { manager.revealQuestion() } label: {
                        PrimaryButton(text: "I'm ready")
                    }
                    .buttonStyle(.plain)
                }
                .frame(maxWidth: 520)
                .padding(24)
                .frame(maxWidth: .infinity, minHeight: geometry.size.height)
            }
        }
    }

    private var question: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                HStack {
                    Text(manager.currentPlayer.name)
                        .font(.headline)
                    Spacer()
                    Text(manager.questionProgress)
                        .font(.triviaDisplay(21, relativeTo: .subheadline))
                }
                ProgressBar(progress: manager.progress)
                if !manager.questionText.isEmpty {
                    TriviaQuestionCard(topic: manager.questionTopic, isCorrect: manager.selectedAnswer?.isCorrect == true) {
                        Text(manager.questionText)
                            .triviaQuestion()
                            .accessibilityAddTraits(.isHeader)
                    }
                }
                ForEach(manager.answerRows) { answer in
                    AnswerView(answer: answer) {
                        manager.chooseAnswer(id: answer.id)
                    }
                }
                if let feedback = manager.answerFeedback {
                    Text(feedback)
                        .font(.subheadline.weight(.semibold))
                }
                if let milestone = manager.streakMilestone {
                    TriviaStreakBadge(count: milestone)
                }
            }
            .frame(maxWidth: 520)
            .padding(24)
            .frame(maxWidth: .infinity)
        }
        .safeAreaInset(edge: .bottom) {
            if manager.phase == .feedback {
                Button { manager.advance() } label: {
                    PrimaryButton(text: manager.nextActionTitle)
                }
                .buttonStyle(.plain)
                .frame(maxWidth: 520)
                .padding(.horizontal, 24)
                .padding(.vertical, 12)
                .frame(maxWidth: .infinity)
                .background(TriviaTheme.background)
            }
        }
    }

    private var shareResultsText: String {
        let scores = manager.players.map { player in
            "\(player.name): \(player.score) / \(manager.questionsPerPlayer)"
        }
        return (["Trivia Round Builder · Pass & Play", manager.winnerNames] + scores)
            .joined(separator: "\n")
    }

    private var results: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                TriviaHost(pose: .trophy, width: 126)
                    .frame(maxWidth: .infinity)
                    .triviaRoundEntrance(.score)
                Text("Game complete")
                    .font(.triviaDisplay(23))
                    .frame(maxWidth: .infinity)
                    .foregroundStyle(TriviaTheme.highlight)
                Text(manager.winnerNames)
                    .triviaTitle()
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity)
                    .accessibilityAddTraits(.isHeader)
                    .triviaRoundEntrance(.score)
                ForEach(manager.players) { player in
                    HStack {
                        Text(player.name)
                        Spacer()
                        Text("\(player.score) / \(manager.questionsPerPlayer)")
                            .monospacedDigit()
                    }
                    .font(.headline)
                    .triviaCard()
                }
                Button { loadID = UUID() } label: { PrimaryButton(text: "Play again") }
                    .buttonStyle(.plain)

                ShareLink(item: shareResultsText) {
                    Label("Share results", systemImage: "square.and.arrow.up")
                }
                .frame(minHeight: 44)

                Button("Edit round", action: onEdit).frame(minHeight: 44)
                Button("Home", action: onHome).frame(minHeight: 44)
            }
            .frame(maxWidth: 520, alignment: .leading)
            .padding(24)
            .frame(maxWidth: .infinity)
        }
    }

    private var failure: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Couldn't load the game")
                .triviaTitle()
            Text(manager.errorMessage ?? "Please try again.")
                .foregroundStyle(.secondary)
            if let retryAt = manager.retryAt {
                TimelineView(.periodic(from: .now, by: 1)) { context in
                    let remaining = max(0, Int(ceil(retryAt.timeIntervalSince(context.date))))
                    retryButton(secondsRemaining: remaining)
                }
            } else {
                retryButton(secondsRemaining: 0)
            }
            if manager.canReturnToResults {
                Button("Back to results") { manager.returnToResults() }
                    .frame(minHeight: 44)
            }
            Button("Edit round", action: onEdit).frame(minHeight: 44)
            Button("Home", action: onHome).frame(minHeight: 44)
        }
        .frame(maxWidth: 520, alignment: .leading)
        .padding(24)
    }

    private func retryButton(secondsRemaining: Int) -> some View {
        Button { loadID = UUID() } label: {
            PrimaryButton(text: secondsRemaining == 0 ? "Try again" : "Try again in \(secondsRemaining)s")
        }
        .buttonStyle(.plain)
        .disabled(secondsRemaining > 0)
    }
}
