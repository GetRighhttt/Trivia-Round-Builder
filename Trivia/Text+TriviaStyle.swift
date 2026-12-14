//
//  Text+TriviaStyle.swift
//  Trivia
//
//  Created by Stefan Bayne on 10/29/26.
//

import SwiftUI

/// Defines the colors and type styles shared by setup and gameplay.
///
/// - Author: Stefan Bayne
/// - Since: 2026-10-29
enum TriviaTheme {
    static let accent = Color(red: 24 / 255, green: 67 / 255, blue: 169 / 255)
    static let highlight = paperColor(light: (24, 67, 169), dark: (166, 192, 255))
    static let ink = Color(red: 19 / 255, green: 37 / 255, blue: 78 / 255)
    static let titleInk = paperColor(light: (19, 37, 78), dark: (255, 239, 210))
    static let scorePaper = Color(red: 255 / 255, green: 222 / 255, blue: 151 / 255)
    static let background = paperColor(light: (249, 238, 224), dark: (17, 27, 49))
    static let surface = paperColor(light: (255, 249, 238), dark: (29, 47, 79))
    static let gold = Color(red: 1, green: 0.80, blue: 0.18)
    static let mint = Color(red: 0.34, green: 0.88, blue: 0.79)
    static let coral = Color(red: 1, green: 0.57, blue: 0.47)
    static let outline = paperColor(light: (10, 25, 56), dark: (5, 12, 31))
    static let rule = paperColor(light: (19, 37, 78), dark: (120, 151, 201))
    static let correct = paperColor(light: (62, 96, 36), dark: (193, 220, 142))
    static let incorrect = paperColor(light: (151, 45, 36), dark: (255, 163, 141))
    static let correctPaper = paperColor(light: (220, 246, 201), dark: (32, 66, 54))
    static let incorrectPaper = paperColor(light: (255, 224, 213), dark: (75, 43, 57))
    static let progress = paperColor(light: (155, 95, 8), dark: (255, 204, 112))

    private static func paperColor(
        light: (CGFloat, CGFloat, CGFloat),
        dark: (CGFloat, CGFloat, CGFloat)
    ) -> Color {
        Color(uiColor: UIColor { traits in
            let (red, green, blue) = traits.userInterfaceStyle == .dark ? dark : light
            return UIColor(red: red / 255, green: green / 255, blue: blue / 255, alpha: 1)
        })
    }
}

extension Font {
    /// Comic lettering follows the player's text size. Reserve it for short phrases.
    static func triviaDisplay(_ size: CGFloat, relativeTo style: TextStyle = .headline) -> Font {
        .custom("Bangers-Regular", size: size, relativeTo: style)
    }
}

extension View {
    func triviaCard() -> some View {
        padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .triviaPanel(TriviaTheme.surface)
    }

    /// Keeps the ink shadow behind the panel, leaving its contents and hit area unchanged.
    func triviaPanel(_ fill: Color, stroke: Color = TriviaTheme.rule, depth: CGFloat = 3) -> some View {
        let shape = RoundedRectangle(cornerRadius: 16)
        return background {
            shape.fill(TriviaTheme.outline).offset(x: depth * 0.6, y: depth)
            shape.fill(fill)
                .overlay { shape.strokeBorder(stroke, lineWidth: 2) }
        }
    }
}

extension Text {
    func triviaTitle() -> some View {
        font(.triviaDisplay(39, relativeTo: .largeTitle))
            .tracking(0.8)
            .foregroundStyle(TriviaTheme.titleInk)
    }

    func triviaQuestion() -> some View {
        font(.system(.title2, design: .rounded, weight: .bold))
            .foregroundStyle(TriviaTheme.titleInk)
    }
}
