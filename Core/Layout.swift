import Foundation
#if canImport(CoreGraphics)
import CoreGraphics
#endif

enum Page: Equatable {
    case letters, symbols, moreSymbols
}

enum KeyAction: Equatable {
    case character(String)
    case shift, backspace, globe, space, enter
    case page(Page)
}

struct Key: Equatable {
    let action: KeyAction
    let units: CGFloat
}

struct PlacedKey: Equatable {
    let key: Key
    let frame: CGRect
}

struct Row: Equatable {
    let keys: [Key]
    var isNumberBar = false
}

struct KeyboardLayout: Equatable {
    static let unitsPerRow: CGFloat = 10

    let rows: [Row]

    init(page: Page, showsGlobe: Bool, extras: [String] = []) {
        let numbers = Row(keys: Self.characters("1234567890"), isNumberBar: true)
        rows = [numbers] + Self.middleRows(page) + [Self.bottomRow(page, showsGlobe: showsGlobe, extras: extras)]
    }

    func place(in size: CGSize) -> [PlacedKey] {
        guard size.width > 0, size.height > 0 else { return [] }

        let side: CGFloat = 3
        let unit = (size.width - side * 2) / Self.unitsPerRow
        // the number bar is a bit shorter than the other rows
        let barWeight: CGFloat = 0.85
        let rowHeight = size.height / (CGFloat(rows.count - 1) + barWeight)
        let gapY = min(10, rowHeight * 0.2)

        var placed: [PlacedKey] = []
        var y: CGFloat = 0

        for row in rows {
            let height = row.isNumberBar ? rowHeight * barWeight : rowHeight
            let used = row.keys.reduce(0) { $0 + $1.units }
            var x = side + (Self.unitsPerRow - used) / 2 * unit

            for key in row.keys {
                let width = key.units * unit
                let cell = CGRect(x: x, y: y, width: width, height: height)
                placed.append(PlacedKey(key: key, frame: cell.insetBy(dx: 3, dy: gapY / 2)))
                x += width
            }
            y += height
        }
        return placed
    }

    private static func characters(_ string: String, units: CGFloat = 1) -> [Key] {
        string.map { Key(action: .character(String($0)), units: units) }
    }

    private static func middleRows(_ page: Page) -> [Row] {
        let backspace = Key(action: .backspace, units: 1.5)

        switch page {
        case .letters:
            return [
                Row(keys: characters("qwertyuiop")),
                Row(keys: characters("asdfghjkl")),
                Row(keys: [Key(action: .shift, units: 1.5)] + characters("zxcvbnm") + [backspace]),
            ]
        case .symbols:
            return [
                Row(keys: characters("-/:;()$&@\"")),
                Row(keys: characters("[]{}#%^*+=")),
                Row(keys: [Key(action: .page(.moreSymbols), units: 1.5)] + characters(".,?!'", units: 1.4) + [backspace]),
            ]
        case .moreSymbols:
            return [
                Row(keys: characters("_\\|~<>€£¥•")),
                Row(keys: characters("§°…–—¿¡«»¢")),
                Row(keys: [Key(action: .page(.symbols), units: 1.5)] + characters(".,?!'", units: 1.4) + [backspace]),
            ]
        }
    }

    private static func bottomRow(_ page: Page, showsGlobe: Bool, extras: [String]) -> Row {
        var left = [Key(action: .page(page == .letters ? .symbols : .letters), units: 1.5)]
        if showsGlobe {
            left.append(Key(action: .globe, units: 1.2))
        }
        let right = extras.map { Key(action: .character($0), units: 1) } + [Key(action: .enter, units: 2.3)]
        let used = (left + right).reduce(0) { $0 + $1.units }
        return Row(keys: left + [Key(action: .space, units: unitsPerRow - used)] + right)
    }
}

extension Array where Element == PlacedKey {
    /// gaps between keys still count, so a slightly missed tap goes to the closest key
    func nearest(to point: CGPoint) -> Int? {
        indices
            .filter { self[$0].key.action != .globe }
            .min { self[$0].frame.squaredDistance(to: point) < self[$1].frame.squaredDistance(to: point) }
    }
}

extension CGRect {
    func squaredDistance(to point: CGPoint) -> CGFloat {
        let dx = max(minX - point.x, 0, point.x - maxX)
        let dy = max(minY - point.y, 0, point.y - maxY)
        return dx * dx + dy * dy
    }
}
