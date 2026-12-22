import UIKit

final class KeyboardViewController: UIInputViewController, KeyboardViewDelegate {
    private let keyboardView = KeyboardView()
    private var typist = Typist()
    private var height: NSLayoutConstraint?

    override func viewDidLoad() {
        super.viewDidLoad()

        keyboardView.delegate = self
        keyboardView.globeButton.addTarget(self, action: #selector(handleInputModeList(from:with:)), for: .allTouchEvents)
        keyboardView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(keyboardView)

        let height = view.heightAnchor.constraint(equalToConstant: 262)
        // ios adds its own height for a moment while the keyboard opens
        height.priority = UILayoutPriority(999)
        self.height = height

        NSLayoutConstraint.activate([
            keyboardView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            keyboardView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            keyboardView.topAnchor.constraint(equalTo: view.topAnchor, constant: 4),
            keyboardView.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            height,
        ])
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        typist.reset()
        refresh()
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        // the screen edge gestures hold back touches on q, a and p
        view.window?.gestureRecognizers?.forEach { $0.delaysTouchesBegan = false }
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        keyboardView.cancelTouches()
    }

    override func viewWillLayoutSubviews() {
        super.viewWillLayoutSubviews()
        let wanted: CGFloat = traitCollection.verticalSizeClass == .compact ? 200 : 262
        if height?.constant != wanted { height?.constant = wanted }
        // needsInputModeSwitchKey is only right once the keyboard is on screen
        render()
    }

    override func textDidChange(_ textInput: UITextInput?) {
        super.textDidChange(textInput)
        refresh()
    }

    private var before: String {
        textDocumentProxy.documentContextBeforeInput ?? ""
    }

    private func refresh() {
        typist.updateAutoCapitals(autoCapitals, before: before)
        render()
    }

    private func render() {
        let style: UIUserInterfaceStyle = textDocumentProxy.keyboardAppearance == .dark ? .dark : .unspecified
        if overrideUserInterfaceStyle != style { overrideUserInterfaceStyle = style }
        let layout = KeyboardLayout(page: typist.page, showsGlobe: needsInputModeSwitchKey, extras: extras)
        keyboardView.show(layout, shift: typist.shift, page: typist.page, returnTitle: returnTitle)
    }

    private func apply(_ edit: Edit) {
        switch edit {
        case .insert(let text):
            textDocumentProxy.insertText(text)
        case .delete(let count):
            for _ in 0..<count { textDocumentProxy.deleteBackward() }
        }
    }

    func keyboardView(_ view: KeyboardView, pressed action: KeyAction) {
        typist.press(action, before: before, now: ProcessInfo.processInfo.systemUptime).forEach(apply)
        refresh()
    }

    func keyboardViewDeleteWord(_ view: KeyboardView) {
        apply(.delete(Typist.lastWordLength(in: before)))
        refresh()
    }

    func keyboardView(_ view: KeyboardView, moveCursorBy offset: Int) {
        textDocumentProxy.adjustTextPosition(byCharacterOffset: offset)
    }

    private var autoCapitals: AutoCapitals {
        switch textDocumentProxy.autocapitalizationType ?? .sentences {
        case .none: return .none
        case .words: return .words
        case .allCharacters: return .all
        default: return .sentences
        }
    }

    private var extras: [String] {
        switch textDocumentProxy.keyboardType ?? .default {
        case .emailAddress: return ["@", "."]
        case .URL: return ["/", "."]
        case .twitter: return ["@", "#"]
        default: return []
        }
    }

    private var returnTitle: String {
        switch textDocumentProxy.returnKeyType ?? .default {
        case .go: return "go"
        case .google, .yahoo, .search: return "search"
        case .join: return "join"
        case .next: return "next"
        case .route: return "route"
        case .send: return "send"
        case .done: return "done"
        case .emergencyCall: return "SOS"
        case .continue: return "continue"
        default: return "return"
        }
    }
}
