import CoreGraphics
import XCTest
@testable import LittleWhileCore

final class ChristmasTreeTimerViewTests: XCTestCase {
    private let rect = CGRect(x: 0, y: 0, width: 200, height: 240)

    func testBoughsStackIntoATreeInsideTheirBox() {
        for tier in ChristmasTreeLayout.tiers {
            let path = ChristmasBoughs(tier: tier).path(in: rect).cgPath
            let bounds = path.boundingBoxOfPath

            XCTAssertEqual(bounds.minY, tier.top * 240, accuracy: 0.5)
            XCTAssertEqual(bounds.maxY, tier.bottom * 240, accuracy: 0.5)
            XCTAssertEqual(bounds.width, tier.bottomWidth * 200, accuracy: 0.5)
            XCTAssertTrue(path.contains(CGPoint(x: 100, y: (tier.top + tier.bottom) * 120)))
            XCTAssertFalse(path.contains(CGPoint(x: 1, y: tier.top * 240 + 2)))
        }
    }

    func testWiderBoughsHaveMoreScallops() {
        XCTAssertEqual(ChristmasTreeLayout.tiers.map(ChristmasBoughs.scallops), [4, 6, 8, 9])
    }

    func testStarPointsUp() {
        let path = ChristmasStar().path(in: CGRect(x: 0, y: 0, width: 100, height: 100)).cgPath

        XCTAssertEqual(path.boundingBoxOfPath.minY, 0, accuracy: 0.5)
        XCTAssertTrue(path.contains(CGPoint(x: 50, y: 10)))
        XCTAssertTrue(path.contains(CGPoint(x: 50, y: 50)))
        XCTAssertFalse(path.contains(CGPoint(x: 50, y: 95)))
        XCTAssertFalse(path.contains(CGPoint(x: 20, y: 10)))
    }
}
