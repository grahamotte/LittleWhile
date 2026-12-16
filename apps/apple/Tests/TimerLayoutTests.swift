import SwiftUI
import XCTest
@testable import LittleWhileCore

final class TimerLayoutTests: XCTestCase {
    private let phone = TimerLayout(size: CGSize(width: 402, height: 874), safeArea: EdgeInsets(top: 62, leading: 0, bottom: 34, trailing: 0))
    private let outer = TimerLayout(
        size: CGSize(width: 466, height: 678),
        safeArea: EdgeInsets(top: 0, leading: 0, bottom: 34, trailing: 84),
        occlusions: [CGRect(x: 400, y: 29, width: 37, height: 37), CGRect(x: 382, y: 0, width: 84, height: 174)],
    )
    private let wideFold = CGRect(x: 455, y: 0, width: 40, height: 669)
    private let tallFold = CGRect(x: 0, y: 455, width: 669, height: 40)

    private func wide(folded: Bool) -> TimerLayout {
        TimerLayout(
            size: CGSize(width: 951, height: 669),
            safeArea: EdgeInsets(top: 0, leading: 0, bottom: 34, trailing: 84),
            occlusions: [CGRect(x: 867, y: 0, width: 84, height: 124)],
            division: folded ? wideFold : nil,
            folds: true,
        )
    }

    private func tall(folded: Bool) -> TimerLayout {
        TimerLayout(
            size: CGSize(width: 669, height: 951),
            safeArea: EdgeInsets(top: 82, leading: 0, bottom: 34, trailing: 0),
            occlusions: [CGRect(x: 525, y: 0, width: 144, height: 82)],
            division: folded ? tallFold : nil,
            folds: true,
        )
    }

    func testOrdinaryPhonesUseTheWholeScreenAndDoNotAdapt() {
        XCTAssertFalse(phone.adapts)
        XCTAssertNil(phone.fold)
        XCTAssertEqual(phone.stage, CGRect(x: 0, y: 0, width: 402, height: 874))
        XCTAssertEqual(phone.clockArea, phone.bounds)
        XCTAssertEqual(phone.clockMargin, 0)
        XCTAssertEqual(phone.cornerInset, 24)
    }

    func testOrdinaryPhonesIgnoreTheirCameraCutout() {
        let island = TimerLayout(size: phone.size, safeArea: phone.safeArea, occlusions: [CGRect(x: 140, y: 14, width: 122, height: 37)])

        XCTAssertFalse(island.adapts)
        XCTAssertNil(island.statusArea)
    }

    func testOuterDisplayCentersOnTheScreenBesideTheStatusColumn() {
        XCTAssertTrue(outer.adapts)
        XCTAssertEqual(outer.statusArea, CGRect(x: 382, y: 0, width: 84, height: 174))
        XCTAssertEqual(outer.clockArea, outer.bounds)
        XCTAssertEqual(outer.clockMargin, 84)
        XCTAssertEqual(outer.cornerInset, 0)
    }

    func testStatusColumnThatReachesTheBottomKeepsTheCornerInset() {
        let column = TimerLayout(size: outer.size, safeArea: outer.safeArea, occlusions: [CGRect(x: 382, y: 0, width: 84, height: 678)])

        XCTAssertEqual(column.cornerInset, 108)
        XCTAssertEqual(TimerLayout(size: outer.size, safeArea: outer.safeArea).cornerInset, 108)
    }

    func testFlatInnerDisplayHasNoFold() {
        XCTAssertTrue(wide(folded: false).adapts)
        XCTAssertNil(wide(folded: false).fold)
        XCTAssertEqual(wide(folded: false).stage, wide(folded: false).bounds)
        XCTAssertEqual(wide(folded: false).clockArea, wide(folded: false).bounds)
        XCTAssertTrue(tall(folded: false).adapts)
        XCTAssertNil(tall(folded: false).fold)
        XCTAssertEqual(tall(folded: false).clockArea, tall(folded: false).bounds)
    }

    func testVerticalFoldPutsTheClockAndStageInSeparateHalves() {
        let layout = wide(folded: true)

        XCTAssertEqual(layout.fold, .vertical(wideFold))
        XCTAssertEqual(layout.clockArea, CGRect(x: 0, y: 0, width: 455, height: 635))
        XCTAssertEqual(layout.stage, CGRect(x: 495, y: 0, width: 456, height: 669))
        XCTAssertEqual(layout.clockMargin, 0)
    }

    func testHorizontalFoldPutsTheClockBelowTheControlsAndTheStageBelowTheFold() {
        let layout = tall(folded: true)

        XCTAssertEqual(layout.fold, .horizontal(tallFold))
        XCTAssertEqual(layout.clockArea, CGRect(x: 0, y: 144, width: 669, height: 311))
        XCTAssertEqual(layout.stage, CGRect(x: 0, y: 495, width: 669, height: 456))
    }

    func testFoldAtTheEdgeOfASplitViewWindowIsIgnored() {
        let leading = TimerLayout(size: CGSize(width: 469, height: 669), division: CGRect(x: 0, y: 0, width: 13.5, height: 669), folds: true)
        let trailing = TimerLayout(size: CGSize(width: 469, height: 669), division: CGRect(x: 455.5, y: 0, width: 13.5, height: 669), folds: true)
        let top = TimerLayout(size: CGSize(width: 669, height: 469), division: CGRect(x: 0, y: 0, width: 669, height: 13.5), folds: true)

        for layout in [leading, trailing, top] {
            XCTAssertNil(layout.fold)
            XCTAssertEqual(layout.stage, layout.bounds)
            XCTAssertEqual(layout.clockArea, layout.bounds)
        }
    }
}
