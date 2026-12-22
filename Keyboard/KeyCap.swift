import UIKit

final class KeyCap: UIView {
    let key: Key
    var onActivate: (() -> Void)?

    private let label = UILabel()
    private let icon = UIImageView()

    var isPressed = false {
        didSet { updateColour() }
    }
    private var isHighlighted = false

    private static let light = UIColor { $0.userInterfaceStyle == .dark ? UIColor(white: 0.42, alpha: 1) : .white }
    private static let grey = UIColor {
        $0.userInterfaceStyle == .dark ? UIColor(white: 0.27, alpha: 1) : UIColor(red: 0.67, green: 0.69, blue: 0.73, alpha: 1)
    }

    init(key: Key) {
        self.key = key
        super.init(frame: .zero)
        isUserInteractionEnabled = false

        layer.cornerRadius = 5
        layer.shadowOpacity = 0.3
        layer.shadowRadius = 0
        layer.shadowOffset = CGSize(width: 0, height: 1)

        label.textAlignment = .center
        label.adjustsFontSizeToFitWidth = true
        label.minimumScaleFactor = 0.6
        icon.contentMode = .center
        icon.tintColor = .label
        icon.preferredSymbolConfiguration = UIImage.SymbolConfiguration(pointSize: 18)
        addSubview(label)
        addSubview(icon)

        isAccessibilityElement = true
        accessibilityTraits = .keyboardKey
        updateColour()
    }

    required init?(coder: NSCoder) {
        fatalError("not used")
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        label.frame = bounds.insetBy(dx: 2, dy: 0)
        icon.frame = bounds
        layer.shadowPath = UIBezierPath(roundedRect: bounds, cornerRadius: layer.cornerRadius).cgPath
    }

    override func accessibilityActivate() -> Bool {
        onActivate?()
        return true
    }

    func update(shift: Shift, page: Page, returnTitle: String) {
        switch key.action {
        case .character(let character):
            let shown = page == .letters && shift != .off ? character.uppercased() : character
            show(text: shown, size: 23, spoken: shown)
        case .shift:
            let symbol = ["shift", "shift.fill", "capslock.fill"][shift == .off ? 0 : shift == .on ? 1 : 2]
            show(symbol: symbol, spoken: shift == .locked ? "Caps lock" : "Shift")
            isHighlighted = shift != .off
        case .backspace:
            show(symbol: "delete.left", spoken: "Delete")
        case .globe:
            show(symbol: "globe", spoken: "Next keyboard")
        case .space:
            show(text: "space", size: 16, spoken: "Space")
        case .enter:
            show(text: returnTitle, size: 16, spoken: returnTitle)
        case .page(let target):
            switch target {
            case .letters: show(text: "ABC", size: 16, spoken: "Letters")
            // the digits are always visible, so this only needs to promise symbols
            case .symbols: show(text: "#?!", size: 16, spoken: "Symbols")
            case .moreSymbols: show(text: "€<\\", size: 16, spoken: "More symbols")
            }
        }
        updateColour()
    }

    func setTextHidden(_ hidden: Bool) {
        label.alpha = hidden ? 0 : 1
        icon.alpha = hidden ? 0 : 1
    }

    private func show(text: String, size: CGFloat, spoken: String) {
        label.text = text
        label.font = .systemFont(ofSize: size)
        accessibilityLabel = spoken
    }

    private func show(symbol: String, spoken: String) {
        icon.image = UIImage(systemName: symbol)
        accessibilityLabel = spoken
    }

    private func updateColour() {
        let isLight: Bool
        switch key.action {
        case .character, .space: isLight = true
        default: isLight = isHighlighted
        }
        backgroundColor = isLight != isPressed ? Self.light : Self.grey
    }
}
