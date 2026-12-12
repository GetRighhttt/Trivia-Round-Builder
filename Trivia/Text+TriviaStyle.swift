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
    static let accent = Color(red: 45 / 255, green: 71 / 255, blue: 195 / 255)
    static let highlight = paperColor(light: (45, 71, 195), dark: (185, 199, 255))
    static let ink = Color(red: 32 / 255, green: 37 / 255, blue: 39 / 255)
    static let scorePaper = Color(red: 243 / 255, green: 223 / 255, blue: 147 / 255)
    static let background = paperColor(light: (246, 241, 231), dark: (35, 40, 42))
    static let surface = paperColor(light: (255, 252, 247), dark: (46, 52, 54))
    static let topicPaper = paperColor(light: (232, 224, 251), dark: (60, 49, 83))
    static let homeAccent = paperColor(light: (100, 68, 167), dark: (196, 170, 255))
    static let rule = paperColor(light: (165, 155, 142), dark: (117, 128, 128))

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

extension View {
    func triviaCard() -> some View {
        padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(TriviaTheme.surface, in: RoundedRectangle(cornerRadius: 12))
            .overlay { RoundedRectangle(cornerRadius: 12).strokeBorder(TriviaTheme.rule) }
    }
}

extension Text {
    func triviaTitle() -> some View {
        font(.system(.largeTitle, design: .serif).weight(.bold))
    }

    func triviaQuestion() -> some View {
        font(.system(.title2, design: .serif).weight(.bold))
    }
}
