import Foundation

enum Shift: Equatable {
    case off, on, locked
}

enum AutoCapitals: Equatable {
    case none, words, sentences, all
}

enum Edit: Equatable {
    case insert(String)
    case delete(Int)
}

/// turns key presses into text edits
struct Typist {
    private(set) var page: Page = .letters
    private(set) var shift: Shift = .off

    private var lastShiftTap: TimeInterval?
    private var lastSpaceTap: TimeInterval?
    // stops auto capitals from undoing a shift the user just tapped
    private var shiftIsManual = false

    private static let doubleTap: TimeInterval = 0.35
    private static let doubleSpace: TimeInterval = 0.8

    mutating func press(_ action: KeyAction, before: String, now: TimeInterval) -> [Edit] {
        let previousSpace = lastSpaceTap
        if action != .shift { lastShiftTap = nil }
        lastSpaceTap = nil

        switch action {
        case .character(let character):
            let text = page == .letters && shift != .off ? character.uppercased() : character
            if page == .letters {
                releaseShift()
            } else if character == "'" {
                page = .letters
            }
            return [.insert(text)]

        case .space:
            if page != .letters { page = .letters }
            releaseShift()
            if let previousSpace, now - previousSpace < Self.doubleSpace, Self.canEndSentence(before) {
                return [.delete(1), .insert(". ")]
            }
            lastSpaceTap = now
            return [.insert(" ")]

        case .enter:
            page = .letters
            releaseShift()
            return [.insert("\n")]

        case .backspace:
            return [.delete(1)]

        case .shift:
            tapShift(now: now)
            return []

        case .page(let newPage):
            page = newPage
            return []

        case .globe:
            return []
        }
    }

    mutating func updateAutoCapitals(_ mode: AutoCapitals, before: String) {
        guard shift != .locked, !shiftIsManual else { return }
        shift = Self.wantsCapital(mode, before: before) ? .on : .off
    }

    /// back to a clean state when the keyboard opens
    mutating func reset() {
        self = Typist()
    }

    /// how much to delete to remove the last word and any spaces after it
    static func lastWordLength(in before: String) -> Int {
        let spaces = before.reversed().prefix { $0.isWhitespace }.count
        let word = before.dropLast(spaces).reversed().prefix { !$0.isWhitespace }.count
        return max(1, spaces + word)
    }

    private mutating func releaseShift() {
        shiftIsManual = false
        if shift == .on { shift = .off }
    }

    private mutating func tapShift(now: TimeInterval) {
        shiftIsManual = true
        if shift == .locked {
            shift = .off
            lastShiftTap = nil
        } else if let lastShiftTap, now - lastShiftTap < Self.doubleTap {
            shift = .locked
            self.lastShiftTap = nil
        } else {
            shift = shift == .off ? .on : .off
            lastShiftTap = now
        }
    }

    private static func canEndSentence(_ before: String) -> Bool {
        guard before.last == " ", let previous = before.dropLast().last else { return false }
        return previous.isLetter || previous.isNumber || ")]\"'”’".contains(previous)
    }

    private static func wantsCapital(_ mode: AutoCapitals, before: String) -> Bool {
        switch mode {
        case .none:
            return false
        case .all:
            return true
        case .words:
            return before.last.map(\.isWhitespace) ?? true
        case .sentences:
            let spaces = before.reversed().prefix { $0.isWhitespace }
            if spaces.count == before.count || spaces.contains(where: \.isNewline) { return true }
            guard !spaces.isEmpty else { return false }
            let end = before.dropLast(spaces.count).reversed().first { !")]\"'”’".contains($0) }
            return end.map { ".?!".contains($0) } ?? false
        }
    }
}
