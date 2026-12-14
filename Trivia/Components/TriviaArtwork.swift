//
//  TriviaArtwork.swift
//  Trivia
//
//  Created by Stefan Bayne on 12/14/26.
//

import SwiftUI

/// The host illustrates the current state. Text and controls provide the same information to VoiceOver.
struct TriviaHost: View {
    enum Pose: String {
        case thinking = "HostThinking"
        case cheering = "HostCheering"
        case flying = "HostFlying"
        case trophy = "HostTrophy"
    }

    let pose: Pose
    let width: CGFloat

    var body: some View {
        Image(decorative: pose.rawValue)
            .resizable()
            .scaledToFit()
            .frame(width: width)
            .fixedSize(horizontal: false, vertical: true)
            .allowsHitTesting(false)
    }
}

/// Fades a printed dot pattern towards the center of the page.
struct TriviaPaper: View {
    var body: some View {
        TriviaTheme.background
            .overlay {
                Canvas { context, size in
                    let step: CGFloat = 12
                    var dots = Path()
                    for row in 0...Int(size.height / step) {
                        let y = CGFloat(row) * step
                        let inset: CGFloat = row.isMultiple(of: 2) ? 0 : step / 2
                        for x in stride(from: inset, through: size.width, by: step) {
                            let distance = abs(x - size.width / 2) / max(size.width, 1)
                            let radius = 0.55 + 2.6 * distance
                            dots.addEllipse(in: CGRect(x: x, y: y, width: radius * 2, height: radius * 2))
                        }
                    }
                    context.fill(dots, with: .color(TriviaTheme.titleInk.opacity(0.085)))
                }
            }
            .ignoresSafeArea()
            .accessibilityHidden(true)
    }
}

/// Reserves a corner of the topic row for the host so the question can use the full card width.
struct TriviaQuestionCard<Prompt: View>: View {
    let topic: String?
    let isCorrect: Bool
    @ViewBuilder let prompt: () -> Prompt

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(topic ?? "Trivia")
                .font(.triviaDisplay(21, relativeTo: .subheadline))
                .tracking(0.5)
                .foregroundStyle(TriviaTheme.ink)
                .padding(.horizontal, 12)
                .padding(.vertical, 5)
                .background(TriviaTheme.gold, in: RoundedRectangle(cornerRadius: 8))
                .padding(.trailing, 62)
                .frame(maxWidth: .infinity, alignment: .leading)
                .overlay(alignment: .topTrailing) {
                    TriviaHost(pose: isCorrect ? .cheering : .thinking, width: 64)
                        .offset(x: 7, y: -25)
                        .id(isCorrect)
                        .triviaRoundEntrance(.answerStamp)
                }
            prompt()
        }
        .padding(16)
        .triviaPanel(TriviaTheme.surface, depth: 5)
        .triviaRoundEntrance(.question)
    }
}
