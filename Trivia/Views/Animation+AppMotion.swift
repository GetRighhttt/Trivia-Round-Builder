//
//  Animation+AppMotion.swift
//  Trivia
//
//  Created by Stefan Bayne on 12/9/26.
//

import SwiftUI

extension Animation {
    static let triviaSplashExit = easeOut(duration: 0.2)
    static let triviaAnswerFeedback = easeOut(duration: 0.18)
    static let triviaFeedbackScroll = easeOut(duration: 0.18)
    static let triviaWalkthroughEntrance = easeOut(duration: 0.22)
}

/// Brief, one-shot motion at each meaningful beat of a round.
enum TriviaRoundEntrance {
    case question
    case answerStamp
    case handoff
    case score

    fileprivate var animation: Animation {
        switch self {
        case .question: .spring(duration: 0.38, bounce: 0.24)
        case .answerStamp: .spring(duration: 0.29, bounce: 0.22)
        case .handoff: .spring(duration: 0.34, bounce: 0.18)
        case .score: .spring(duration: 0.45, bounce: 0.25)
        }
    }

    fileprivate var initialScale: CGFloat {
        switch self {
        case .question: 0.93
        case .answerStamp: 1.42
        case .handoff: 0.90
        case .score: 0.88
        }
    }

    fileprivate var initialOffset: CGFloat {
        switch self {
        case .question: 18
        case .answerStamp: 0
        case .handoff: 10
        case .score: 14
        }
    }

    fileprivate var initialRotation: Angle {
        switch self {
        case .question: .degrees(-2.5)
        case .answerStamp: .degrees(-14)
        case .handoff: .zero
        case .score: .degrees(-1)
        }
    }

    fileprivate var initialOpacity: Double {
        switch self {
        case .question, .handoff, .score: 0.45
        case .answerStamp: 0.20
        }
    }
}

extension View {
    /// Animates the new view in place while keeping its layout and controls available immediately.
    func triviaRoundEntrance(_ entrance: TriviaRoundEntrance) -> some View {
        modifier(TriviaRoundEntranceModifier(entrance: entrance))
    }

    /// Adds a single decorative burst around a correct answer's result symbol.
    func triviaCorrectSparks() -> some View {
        overlay {
            TriviaCorrectSparks()
                .allowsHitTesting(false)
                .accessibilityHidden(true)
        }
    }
}

private struct TriviaRoundEntranceModifier: ViewModifier {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var hasSettled = false
    let entrance: TriviaRoundEntrance

    func body(content: Content) -> some View {
        let showFinalPose = reduceMotion || hasSettled
        content
            .scaleEffect(showFinalPose ? 1 : entrance.initialScale)
            .rotationEffect(showFinalPose ? .zero : entrance.initialRotation)
            .offset(y: showFinalPose ? 0 : entrance.initialOffset)
            .opacity(showFinalPose ? 1 : entrance.initialOpacity)
            .onAppear {
                guard !hasSettled else { return }
                withAnimation(reduceMotion ? nil : entrance.animation) { hasSettled = true }
            }
    }
}

private struct TriviaCorrectSparks: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var hasBurst = false

    var body: some View {
        ZStack {
            ForEach(0..<6) { ray in
                Capsule()
                    .fill(TriviaTheme.progress)
                    .frame(width: 2, height: 5)
                    .offset(y: reduceMotion ? -13 : (hasBurst ? -18 : -10))
                    .rotationEffect(.degrees(Double(ray) * 60 + 15))
            }
        }
        .opacity(reduceMotion ? 0.75 : (hasBurst ? 0 : 1))
        .task {
            guard !reduceMotion, !hasBurst else { return }
            await Task.yield()
            guard !Task.isCancelled else { return }
            withAnimation(.easeOut(duration: 0.42)) { hasBurst = true }
        }
    }
}

/// Gives answer tiles a small amount of compression under the player's finger.
struct TriviaAnswerPressStyle: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(!reduceMotion && configuration.isPressed ? 0.98 : 1)
            .contentShape(RoundedRectangle(cornerRadius: 12))
            .animation(reduceMotion ? nil : .easeOut(duration: 0.12), value: configuration.isPressed)
    }
}
