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
    @State private var names = ["Player 1", "Player 2"]
    @State private var manager: PassAndPlayManager?
    @State private var loadID = UUID()
    @State private var confirmsExit = false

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
        .background(TriviaTheme.background.ignoresSafeArea())
    }

    private var setup: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                Text("Quiz night, one phone")
                    .triviaTitle()
                    .accessibilityAddTraits(.isHeader)
                Text("Take turns answering five questions each. Pass the phone when the handoff screen appears.")
                    .foregroundStyle(.secondary)
                ForEach(names.indices, id: \.self) { index in
                    TextField("Player \(index + 1) name", text: $names[index])
                        .textInputAutocapitalization(.words)
                        .accessibilityLabel("Player \(index + 1) name")
                        .padding(14)
                        .background(TriviaTheme.surface, in: RoundedRectangle(cornerRadius: 12))
                }
                Button {
                    manager = PassAndPlayManager(names: names)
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

    private func game(_ manager: PassAndPlayManager) -> some View {
        PassAndPlayGameView(manager: manager, loadID: $loadID, onHome: onHome)
    }
}

private struct PassAndPlayGameView: View {
    @ObservedObject var manager: PassAndPlayManager
    @Binding var loadID: UUID
    let onHome: () -> Void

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
        VStack(alignment: .leading, spacing: 18) {
            Text("PASS THE PHONE")
                .font(.subheadline.monospaced().weight(.semibold))
                .foregroundStyle(TriviaTheme.highlight)
            Text("\(manager.currentPlayer.name)'s turn")
                .triviaTitle()
                .accessibilityAddTraits(.isHeader)
            Text("Question \(manager.index + 1) of 10")
                .foregroundStyle(.secondary)
            Button { manager.revealQuestion() } label: {
                PrimaryButton(text: "I'm ready")
            }
            .buttonStyle(.plain)
        }
        .frame(maxWidth: 520, alignment: .leading)
        .padding(24)
    }

    private var question: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                HStack {
                    Text(manager.currentPlayer.name)
                        .font(.headline)
                    Spacer()
                    Text("Question \(manager.index + 1) of 10")
                        .font(.subheadline.monospacedDigit())
                }
                ProgressBar(progress: manager.progress)
                if !manager.questionText.isEmpty {
                    VStack(alignment: .leading, spacing: 8) {
                        if let category = manager.questionTopic {
                            Text(category).font(.subheadline.monospaced().weight(.semibold))
                        }
                        Text(manager.questionText)
                            .triviaQuestion()
                            .accessibilityAddTraits(.isHeader)
                    }
                    .padding(18)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(TriviaTheme.topicPaper, in: RoundedRectangle(cornerRadius: 12))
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
            }
            .frame(maxWidth: 520)
            .padding(24)
            .frame(maxWidth: .infinity)
        }
        .safeAreaInset(edge: .bottom) {
            if manager.phase == .feedback {
                Button { manager.advance() } label: {
                    PrimaryButton(text: manager.index == 9 ? "See results" : "Pass the phone")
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

    private var results: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("Game complete")
                    .font(.subheadline.monospaced().weight(.semibold))
                Text(manager.winnerNames)
                    .triviaTitle()
                    .accessibilityAddTraits(.isHeader)
                ForEach(manager.players) { player in
                    HStack {
                        Text(player.name)
                        Spacer()
                        Text("\(player.score) / 5")
                            .monospacedDigit()
                    }
                    .font(.headline)
                    .triviaCard()
                }
                Button { loadID = UUID() } label: { PrimaryButton(text: "Play again") }
                    .buttonStyle(.plain)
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
