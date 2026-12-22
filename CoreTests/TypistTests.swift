import XCTest
@testable import NumberBarCore

/// a text field that behaves like the real one, with everything typed through the typist
private struct Field {
    var text = ""
    var typist = Typist()
    var mode: AutoCapitals = .sentences
    var now: TimeInterval = 0

    init(_ text: String = "", mode: AutoCapitals = .sentences) {
        self.text = text
        self.mode = mode
        typist.updateAutoCapitals(mode, before: text)
    }

    mutating func press(_ action: KeyAction, after delay: TimeInterval = 0.2) {
        now += delay
        for edit in typist.press(action, before: text, now: now) {
            switch edit {
            case .insert(let string): text += string
            case .delete(let count): text.removeLast(min(count, text.count))
            }
        }
        typist.updateAutoCapitals(mode, before: text)
    }

    mutating func type(_ string: String) {
        for c in string { press(c == " " ? .space : .character(String(c)), after: 1) }
    }
}

final class TypistTests: XCTestCase {
    func testNumbersKeepShiftBehaviourSane() {
        var field = Field(mode: .none)
        field.type("1a2")
        XCTAssertEqual(field.text, "1a2")
    }

    func testFirstLetterIsCapital() {
        var field = Field()
        field.type("hello there")
        XCTAssertEqual(field.text, "Hello there")
    }

    func testCapitalAfterSentenceAndNewLine() {
        var field = Field("Done. ")
        field.type("ok")
        XCTAssertEqual(field.text, "Done. Ok")
        field.press(.enter)
        field.type("next")
        XCTAssertEqual(field.text, "Done. Ok\nNext")
    }

    func testNoCapitalInsideDecimalsOrDomains() {
        var field = Field("Pi is 3.")
        field.type("x")
        XCTAssertEqual(field.text, "Pi is 3.x")
    }

    func testCapitalAfterClosingQuote() {
        var field = Field("\"Stop!\" ")
        field.type("he")
        XCTAssertEqual(field.text, "\"Stop!\" He")
    }

    func testWordsAllAndNone() {
        var words = Field(mode: .words)
        words.type("ada king")
        XCTAssertEqual(words.text, "Ada King")
        var all = Field(mode: .all)
        all.type("ab c")
        XCTAssertEqual(all.text, "AB C")
        var none = Field(mode: .none)
        none.type("ab")
        XCTAssertEqual(none.text, "ab")
    }

    func testManualShiftSurvivesALateTextUpdate() {
        var field = Field("ab")
        field.press(.shift)
        field.typist.updateAutoCapitals(.sentences, before: field.text)
        XCTAssertEqual(field.typist.shift, .on)
        field.type("cd")
        XCTAssertEqual(field.text, "abCd")
    }

    func testShiftCanCancelAnAutoCapital() {
        var field = Field()
        field.press(.shift)
        field.type("iphone")
        XCTAssertEqual(field.text, "iphone")
    }

    func testCapsLock() {
        var field = Field("a ")
        field.press(.shift)
        field.press(.shift, after: 0.1)
        XCTAssertEqual(field.typist.shift, .locked)
        field.type("bc d")
        XCTAssertEqual(field.text, "a BC D")
        field.press(.shift)
        field.type("e")
        XCTAssertEqual(field.text, "a BC De")
    }

    func testSlowShiftTapsDoNotLock() {
        var field = Field("a")
        field.press(.shift)
        field.press(.shift, after: 1)
        XCTAssertEqual(field.typist.shift, .off)
    }

    func testDoubleSpaceMakesAFullStop() {
        var field = Field("Hi")
        field.press(.space)
        field.press(.space)
        XCTAssertEqual(field.text, "Hi. ")
        field.press(.space)
        XCTAssertEqual(field.text, "Hi.  ")
    }

    func testDoubleSpaceIgnoredWhenSlowOrAfterPunctuation() {
        var slow = Field("Hi")
        slow.press(.space)
        slow.press(.space, after: 2)
        XCTAssertEqual(slow.text, "Hi  ")
        var comma = Field("Hi,")
        comma.press(.space)
        comma.press(.space)
        XCTAssertEqual(comma.text, "Hi,  ")
    }

    func testSymbolsGoBackToLetters() {
        var field = Field("a")
        field.press(.page(.symbols))
        field.press(.character("?"))
        XCTAssertEqual(field.typist.page, .symbols)
        field.press(.space)
        XCTAssertEqual(field.typist.page, .letters)
        field.press(.page(.moreSymbols))
        field.press(.character("'"))
        XCTAssertEqual(field.typist.page, .letters)
    }

    func testLastWordLength() {
        XCTAssertEqual(Typist.lastWordLength(in: "hello big world"), 5)
        XCTAssertEqual(Typist.lastWordLength(in: "hello big  "), 5)
        XCTAssertEqual(Typist.lastWordLength(in: "hi 👩‍👩‍👧"), 1)
        XCTAssertEqual(Typist.lastWordLength(in: ""), 1)
    }
}
