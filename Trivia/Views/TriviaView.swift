//
//  TriviaView.swift
//  Trivia
//
//  Created by Stefan Bayne on 10/29/26.
//

import SwiftUI

/// Switches between loading, gameplay, and results for the requested round.
///
/// - Author: Stefan Bayne
/// - Since: 2026-10-29
struct TriviaView: View {
    @Environment(\.dismiss) private var dismiss
    @StateObject private var triviaManager: TriviaManager
    @State private var gameID = UUID()
    @State private var confirmsExit = false
    @State private var showsMissedQuestions = false
    @State private var showsMissedQuestionPractice = false
    @ObservedObject private var roundHistory: RoundHistoryStore
    let onEdit: (String?) -> Void
    let onHome: () -> Void

    init(
        settings: TriviaSettings,
        roundHistory: RoundHistoryStore,
        onEdit: @escaping (String?) -> Void,
        onHome: @escaping () -> Void
    ) {
        _triviaManager = StateObject(wrappedValue: TriviaManager(settings: settings, roundHistory: roundHistory))
        self.roundHistory = roundHistory
        self.onEdit = onEdit
        self.onHome = onHome
    }

    private var topic: String { triviaManager.settings.category?.name ?? "Mixed topics" }

    private var isPlaying: Bool {
        triviaManager.hasQuestions && !triviaManager.reachedEnd
            && !triviaManager.isLoading && triviaManager.loadFailure == nil
    }

    var body: some View {
        Group {
            if triviaManager.isLoading {
                loadingView
            } else if let failure = triviaManager.loadFailure {
                loadFailureView(failure)
            } else if triviaManager.reachedEnd {
                resultsView
            } else if triviaManager.hasQuestions {
                QuestionView().environmentObject(triviaManager)
            } else {
                loadingView
            }
        }
        .navigationTitle(topic)
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarBackButtonHidden(isPlaying)
        .toolbar {
            if isPlaying {
                ToolbarItem(placement: .cancellationAction) {
                    Button("End round") { confirmsExit = true }
                }
            }
        }
        .confirmationDialog("End this round?", isPresented: $confirmsExit, titleVisibility: .visible) {
            Button("End round", role: .destructive) { dismiss() }
            Button("Keep playing", role: .cancel) {}
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background { TriviaPaper() }
        .sheet(isPresented: $showsMissedQuestionPractice) {
            MissedQuestionPracticeView(questions: triviaManager.missedQuestions)
        }
        .task(id: gameID) { await triviaManager.fetchTrivia() }
    }

    private var resultsView: some View {
        ScrollView {
            VStack(spacing: 16) {
                VStack(alignment: .leading, spacing: 12) {
                    Text(topic)
                        .font(.system(.subheadline, design: .rounded, weight: .semibold))
                    Text("Round complete")
                        .font(.triviaDisplay(31, relativeTo: .title))
                        .tracking(0.8)
                        .accessibilityAddTraits(.isHeader)
                    HStack {
                        Text("\(triviaManager.score) / \(triviaManager.length)")
                            .font(.triviaDisplay(52, relativeTo: .largeTitle))
                            .foregroundStyle(TriviaTheme.gold)
                            .accessibilityLabel("\(triviaManager.score) out of \(triviaManager.length)")
                        Spacer(minLength: 0)
                        TriviaHost(pose: .trophy, width: 88)
                    }
                    Text("\(triviaManager.score) correct · \(triviaManager.length - triviaManager.score) missed")
                        .font(.subheadline)
                    if let best = roundHistory.bestScore(for: triviaManager.settings) {
                        Text("Personal best for these settings: \(best) / \(triviaManager.length)")
                            .font(.subheadline)
                    }
                }
                .padding(24)
                .frame(maxWidth: .infinity, alignment: .leading)
                .foregroundStyle(.white)
                .triviaPanel(TriviaTheme.ink, depth: 5)
                .triviaRoundEntrance(.score)

                if !triviaManager.missedAnswers.isEmpty {
                    missedQuestionReview
                    Button {
                        showsMissedQuestionPractice = true
                    } label: {
                        Label("Retry missed questions", systemImage: "arrow.counterclockwise")
                    }
                    .frame(minHeight: 44)
                }
                if let message = roundHistory.persistenceError {
                    Text(message).font(.footnote).foregroundStyle(.secondary)
                }

                Button { gameID = UUID() } label: {
                    PrimaryButton(text: "Play again")
                }
                .buttonStyle(.plain)
                ShareLink(
                    item: "I scored \(triviaManager.score) out of \(triviaManager.length) in Trivia Round Builder."
                ) {
                    Label("Share results", systemImage: "square.and.arrow.up")
                }
                .frame(minHeight: 44)

                Button("Edit round") { onEdit(nil) }.frame(minHeight: 44)
                Button("Home", action: onHome).frame(minHeight: 44)
            }
            .frame(maxWidth: 520)
            .padding(24)
            .frame(maxWidth: .infinity)
        }
    }

    private var missedQuestionReview: some View {
        DisclosureGroup(
            "Review missed questions (\(triviaManager.missedAnswers.count))",
            isExpanded: $showsMissedQuestions
        ) {
            VStack(alignment: .leading, spacing: 16) {
                ForEach(triviaManager.missedAnswers) { answer in
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Question \(answer.questionNumber)")
                            .font(.caption.monospaced().weight(.semibold))
                            .foregroundStyle(.secondary)
                        if let topic = answer.topic {
                            Text(topic)
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                        }
                        Text(answer.question)
                            .font(.headline)
                            .accessibilityAddTraits(.isHeader)
                        Text("Your answer: \(answer.selectedAnswer)")
                            .foregroundStyle(.secondary)
                        Text("Correct answer: \(answer.correctAnswer)")
                            .fontWeight(.semibold)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    if answer.id != triviaManager.missedAnswers.last?.id {
                        Divider()
                    }
                }
            }
            .padding(.top, 12)
        }
        .font(.subheadline)
        .triviaCard()
    }

    private func loadFailureView(_ failure: TriviaLoadFailure) -> some View {
        let needsDifferentSettings = failure.recovery == .changeSettings

        return ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text(needsDifferentSettings ? "Adjust your round" : "Couldn’t load the round")
                    .triviaTitle()
                    .accessibilityAddTraits(.isHeader)
                Text(failure.message).foregroundStyle(.secondary)
                if needsDifferentSettings {
                    Button { onEdit(failure.message) } label: {
                        PrimaryButton(text: "Edit round")
                    }
                    .buttonStyle(.plain)
                } else {
                    if let retryAt = failure.retryAt {
                        TimelineView(.periodic(from: .now, by: 1)) { context in
                            let remaining = ceil(retryAt.timeIntervalSince(context.date))
                            let seconds = remaining > 0 ? Int(exactly: remaining) ?? Int.max : 0
                            retryButton(secondsRemaining: seconds)
                        }
                    } else {
                        retryButton(secondsRemaining: 0)
                    }
                    Button("Edit round") { onEdit(nil) }.frame(minHeight: 44)
                }
                if triviaManager.reachedEnd {
                    Button("Back to results") { triviaManager.dismissReplayFailure() }.frame(minHeight: 44)
                }
            }
            .frame(maxWidth: 520, alignment: .leading)
            .padding(24)
            .frame(maxWidth: .infinity)
        }
    }

    private func retryButton(secondsRemaining: Int) -> some View {
        Button { gameID = UUID() } label: {
            PrimaryButton(text: secondsRemaining == 0 ? "Try again" : "Try again in \(secondsRemaining)s")
        }
        .buttonStyle(.plain)
        .disabled(secondsRemaining > 0)
    }

    private var loadingView: some View {
        ProgressView("Getting your round ready")
            .controlSize(.large)
            .tint(TriviaTheme.highlight)
            .padding(24)
    }
}
