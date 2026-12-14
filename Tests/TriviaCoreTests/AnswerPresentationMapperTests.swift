//
//  AnswerPresentationMapperTests.swift
//  Trivia
//
//  Created by Stefan Bayne on 12/14/26.
//

import XCTest
@testable import TriviaCore

/// Verifies shared answer presentation for both game modes.
final class AnswerPresentationMapperTests: XCTestCase {
    func testUnansweredChoicesKeepTheirIdentityAndRemainAvailable() {
        let answers = [Answer(text: "Right", isCorrect: true), Answer(text: "Wrong", isCorrect: false)]
        let rows = AnswerPresentationMapper().rows(from: answers, selectedID: nil)
        XCTAssertEqual(rows.map(\.id), answers.map(\.id))
        XCTAssertEqual(rows.map(\.marker), ["A", "B"])
        XCTAssertTrue(rows.allSatisfy { $0.state == .available })
        XCTAssertNil(AnswerPresentationMapper().feedback(from: answers, selectedID: nil))
    }

    func testIncorrectSelectionRevealsCorrectChoiceAndLocksOthers() throws {
        let answers = [
            Answer(text: "Right", isCorrect: true),
            Answer(text: "Wrong", isCorrect: false),
            Answer(text: "Other", isCorrect: false)
        ]
        let mapper = AnswerPresentationMapper()
        let rows = mapper.rows(from: answers, selectedID: answers[1].id)
        XCTAssertEqual(rows.map(\.state), [.correct, .incorrect, .locked])
        let feedback = try XCTUnwrap(mapper.feedback(from: answers, selectedID: answers[1].id))
        XCTAssertFalse(feedback.isCorrect)
        XCTAssertTrue(feedback.message.contains("Right"))
    }
}
