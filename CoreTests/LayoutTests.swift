import XCTest
#if canImport(CoreGraphics)
import CoreGraphics
#endif
@testable import NumberBarCore

final class LayoutTests: XCTestCase {
    private let size = CGSize(width: 390, height: 262)
    private let pages: [Page] = [.letters, .symbols, .moreSymbols]

    private func text(_ row: Row) -> String {
        row.keys.map { if case .character(let c) = $0.action { return c } else { return "" } }.joined()
    }

    func testNumberBarIsOnEveryPage() {
        for page in pages {
            let layout = KeyboardLayout(page: page, showsGlobe: true)
            XCTAssertEqual(text(layout.rows[0]), "1234567890")
        }
    }

    func testKeysFitAndNeverOverlap() {
        for page in pages {
            for globe in [true, false] {
                for extras in [[], ["@", "."]] {
                    for size in [CGSize(width: 320, height: 262), size, CGSize(width: 932, height: 196)] {
                        let keys = KeyboardLayout(page: page, showsGlobe: globe, extras: extras).place(in: size)
                        for (i, a) in keys.enumerated() {
                            XCTAssertGreaterThan(a.frame.width, 20)
                            XCTAssertGreaterThan(a.frame.height, 25)
                            XCTAssertGreaterThanOrEqual(a.frame.minX, 0)
                            XCTAssertLessThanOrEqual(a.frame.maxX, size.width)
                            XCTAssertLessThanOrEqual(a.frame.maxY, size.height)
                            for b in keys[(i + 1)...] {
                                XCTAssertFalse(a.frame.intersects(b.frame), "\(a.key) overlaps \(b.key)")
                            }
                        }
                    }
                }
            }
        }
    }

    func testNoCharacterIsRepeatedAcrossSymbolRows() {
        for page in pages {
            let all = KeyboardLayout(page: page, showsGlobe: false).rows.map(text).joined()
            XCTAssertEqual(Set(all).count, all.count)
        }
    }

    func testTapInAGapGoesToTheClosestKey() throws {
        let keys = KeyboardLayout(page: .letters, showsGlobe: false).place(in: size)
        let q = try XCTUnwrap(keys.first { $0.key.action == .character("q") })
        let hit = try XCTUnwrap(keys.nearest(to: CGPoint(x: q.frame.maxX + 1, y: q.frame.midY)))
        XCTAssertEqual(keys[hit].key.action, .character("q"))

        // left of "a" there is no key, but it is still the closest
        let a = try XCTUnwrap(keys.first { $0.key.action == .character("a") })
        let edge = try XCTUnwrap(keys.nearest(to: CGPoint(x: 0, y: a.frame.midY)))
        XCTAssertEqual(keys[edge].key.action, .character("a"))
    }

    func testGlobeIsNeverHitByNearest() throws {
        let keys = KeyboardLayout(page: .letters, showsGlobe: true).place(in: size)
        let globe = try XCTUnwrap(keys.first { $0.key.action == .globe })
        let hit = try XCTUnwrap(keys.nearest(to: CGPoint(x: globe.frame.midX, y: globe.frame.midY)))
        XCTAssertNotEqual(keys[hit].key.action, .globe)
    }

    func testEmptySize() {
        XCTAssertTrue(KeyboardLayout(page: .letters, showsGlobe: false).place(in: .zero).isEmpty)
    }
}
