import UIKit

@MainActor
protocol KeyboardViewDelegate: AnyObject {
    func keyboardView(_ view: KeyboardView, pressed action: KeyAction)
    func keyboardViewDeleteWord(_ view: KeyboardView)
    func keyboardView(_ view: KeyboardView, moveCursorBy offset: Int)
}

/// handles every touch itself instead of using buttons, so fast typing with two thumbs doesn't drop keys
final class KeyboardView: UIView {
    weak var delegate: KeyboardViewDelegate?
    let globeButton = UIButton(type: .custom)

    private var layout: KeyboardLayout?
    private var placed: [PlacedKey] = []
    private var caps: [KeyCap] = []

    private var pending: [UITouch: KeyCap] = [:]
    private var deleteTouch: UITouch?
    private var deleteTimer: Timer?
    private var deleteCount = 0
    private var cursorTouch: UITouch?
    private var cursorTimer: Timer?
    private var cursorX: CGFloat = 0

    private static let pointsPerCursorStep: CGFloat = 9

    override init(frame: CGRect) {
        super.init(frame: frame)
        isMultipleTouchEnabled = true
        // ios ignores touches on fully clear parts of a keyboard
        backgroundColor = UIColor(white: 1, alpha: 0.001)
        globeButton.accessibilityLabel = "Next keyboard"
    }

    required init?(coder: NSCoder) {
        fatalError("not used")
    }

    func show(_ newLayout: KeyboardLayout, shift: Shift, page: Page, returnTitle: String) {
        if newLayout != layout {
            layout = newLayout
            rebuild()
        }
        caps.forEach { $0.update(shift: shift, page: page, returnTitle: returnTitle) }
    }

    func cancelTouches() {
        pending.values.forEach { $0.isPressed = false }
        pending.removeAll()
        stopDeleting()
        stopMovingCursor()
    }

    private func rebuild() {
        guard let layout else { return }
        caps.forEach { $0.removeFromSuperview() }
        // old frames don't match the new keys
        placed = []
        caps = layout.rows.flatMap(\.keys).map { key in
            let cap = KeyCap(key: key)
            cap.onActivate = { [weak self] in
                guard let self else { return }
                self.delegate?.keyboardView(self, pressed: key.action)
            }
            addSubview(cap)
            return cap
        }

        let globe = caps.first { $0.key.action == .globe }
        // the button on top is what voiceover should find
        globe?.isAccessibilityElement = false
        if globe != nil {
            addSubview(globeButton)
        } else {
            globeButton.removeFromSuperview()
        }
        setNeedsLayout()
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        placed = layout?.place(in: bounds.size) ?? []
        for (cap, place) in zip(caps, placed) {
            cap.frame = place.frame
            if place.key.action == .globe { globeButton.frame = place.frame }
        }
    }

    private func cap(at point: CGPoint) -> KeyCap? {
        placed.nearest(to: point).map { caps[$0] }
    }

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        for touch in touches {
            // a new finger finishes the previous key, which keeps letters in order
            commitPending()
            layoutIfNeeded()
            guard cursorTouch == nil, let cap = cap(at: touch.location(in: self)) else { continue }

            cap.isPressed = true
            pending[touch] = cap

            switch cap.key.action {
            case .shift, .page:
                delegate?.keyboardView(self, pressed: cap.key.action)
            case .backspace:
                delegate?.keyboardView(self, pressed: .backspace)
                startDeleting(touch)
            case .space:
                waitForCursor(touch)
            default:
                break
            }
        }
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        for touch in touches {
            let point = touch.location(in: self)

            if touch == cursorTouch {
                let steps = Int((point.x - cursorX) / Self.pointsPerCursorStep)
                if steps != 0 {
                    cursorX += CGFloat(steps) * Self.pointsPerCursorStep
                    delegate?.keyboardView(self, moveCursorBy: steps)
                }
                continue
            }

            // sliding off a letter picks the next one, with some slack so a shaky tap doesn't
            guard let old = pending[touch], case .character = old.key.action,
                  !old.frame.insetBy(dx: -8, dy: -8).contains(point),
                  let new = cap(at: point), new !== old, case .character = new.key.action
            else { continue }
            old.isPressed = false
            new.isPressed = true
            pending[touch] = new
        }
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        touches.forEach { finish($0, commit: true) }
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        touches.forEach { finish($0, commit: false) }
    }

    private func commitPending() {
        for touch in pending.keys where touch != cursorTouch {
            finish(touch, commit: true)
        }
    }

    private func finish(_ touch: UITouch, commit: Bool) {
        guard let cap = pending.removeValue(forKey: touch) else { return }
        cap.isPressed = false

        if touch == deleteTouch { stopDeleting() }
        let wasMovingCursor = touch == cursorTouch
        if cap.key.action == .space { stopMovingCursor() }

        switch cap.key.action {
        case .character, .space, .enter:
            if commit, !wasMovingCursor {
                delegate?.keyboardView(self, pressed: cap.key.action)
            }
        default:
            // already handled on touch down
            break
        }
    }

    private func startDeleting(_ touch: UITouch) {
        stopDeleting()
        deleteTouch = touch
        deleteTimer = after(0.45) { [weak self] in self?.repeatDelete() }
    }

    private func repeatDelete() {
        deleteCount += 1
        // letters first, then whole words
        let byWord = deleteCount > 20
        if byWord {
            delegate?.keyboardViewDeleteWord(self)
        } else {
            delegate?.keyboardView(self, pressed: .backspace)
        }
        deleteTimer = after(byWord ? 0.25 : 0.08) { [weak self] in self?.repeatDelete() }
    }

    private func stopDeleting() {
        deleteTimer?.invalidate()
        deleteTimer = nil
        deleteTouch = nil
        deleteCount = 0
    }

    private func waitForCursor(_ touch: UITouch) {
        cursorTimer?.invalidate()
        cursorTimer = after(0.4) { [weak self] in
            guard let self, self.pending[touch] != nil else { return }
            self.cursorTouch = touch
            self.cursorX = touch.location(in: self).x
            self.caps.forEach { $0.setTextHidden(true) }
        }
    }

    private func stopMovingCursor() {
        cursorTimer?.invalidate()
        cursorTimer = nil
        if cursorTouch != nil {
            cursorTouch = nil
            caps.forEach { $0.setTextHidden(false) }
        }
    }

    private func after(_ delay: TimeInterval, _ work: @escaping @MainActor () -> Void) -> Timer {
        Timer.scheduledTimer(withTimeInterval: delay, repeats: false) { _ in
            MainActor.assumeIsolated { work() }
        }
    }
}
