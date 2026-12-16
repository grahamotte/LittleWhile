import CoreGraphics
import XCTest
@testable import LittleWhileCore

final class ChristmasTreeTests: XCTestCase {
    private let date = Date(timeIntervalSince1970: 10_000)
    private let size = CGSize(width: 402, height: 874)
    private let seed = UUID(uuidString: "6D2B79F5-0C1A-4E3B-9C8D-7A6F5E4D3C2B")!
    private let goal = 1_500

    private var tree: ChristmasTree {
        ChristmasTree(key: ChristmasTree.Key(seed: seed, size: size, goalSeconds: goal, top: 252))
    }

    func testTreeStandsOnTheSnowBelowTheCaption() {
        let layout = tree.layout

        XCTAssertEqual(layout.treeTop.x, 201)
        XCTAssertGreaterThan(layout.treeTop.y - layout.starRadius * 1.25, 252)
        XCTAssertLessThan(layout.treeBase, layout.groundLevel)
        XCTAssertGreaterThan(layout.treeTop.x - layout.halfWidth, 0)
        XCTAssertLessThan(layout.groundY(at: 201), layout.groundY(at: 0))
    }

    func testTreeStaysInsideItsStageOnEveryFoldableLayout() {
        let layouts: [(CGSize, CGRect?, CGFloat)] = [
            (CGSize(width: 466, height: 678), nil, 190),
            (CGSize(width: 951, height: 669), nil, 190),
            (CGSize(width: 669, height: 951), nil, 272),
            (CGSize(width: 951, height: 669), CGRect(x: 495, y: 0, width: 456, height: 669), 24),
            (CGSize(width: 669, height: 951), CGRect(x: 0, y: 495, width: 669, height: 456), 519),
        ]
        for (size, stage, top) in layouts {
            let layout = ChristmasTreeLayout(size: size, stage: stage, top: top)
            let area = stage ?? CGRect(origin: .zero, size: size)
            XCTAssertGreaterThanOrEqual(layout.treeTop.y - layout.starRadius * 1.25, top)
            XCTAssertGreaterThan(layout.treeTop.x - layout.halfWidth, area.minX)
            XCTAssertLessThan(layout.treeTop.x + layout.halfWidth, area.maxX)
            XCTAssertGreaterThan(layout.treeHeight, 200)
        }
    }

    func testDegenerateSizesStillProduceAUsableTree() {
        let layout = ChristmasTreeLayout(size: CGSize(width: CGFloat.nan, height: -10))

        XCTAssertEqual(layout.size, .zero)
        XCTAssertGreaterThan(layout.halfWidth, 0)
        XCTAssertTrue(layout.treeTop.y.isFinite)
    }

    func testReachWidensDownEachTierAndEndsAtTheFullWidth() {
        let layout = tree.layout

        XCTAssertEqual(layout.reach(at: 0), 0, accuracy: 0.0001)
        XCTAssertEqual(layout.reach(at: 1), layout.halfWidth, accuracy: 0.0001)
        XCTAssertGreaterThan(layout.reach(at: 0.3), layout.reach(at: 0.15))
        XCTAssertEqual(layout.reach(at: 1.2), 0)
    }

    func testDecorationsHangOnTheBoughsAndClimbTheTree() {
        let tree = tree
        let bulbs = tree.decorations.filter { $0.kind == .bulb }
        let ornaments = tree.decorations.filter { $0.kind == .ornament }
        let boughs = ChristmasTreeLayout.tiers.map {
            ChristmasBoughs(tier: $0).path(in: CGRect(
                x: tree.layout.treeTop.x - tree.layout.halfWidth,
                y: tree.layout.treeTop.y,
                width: tree.layout.halfWidth * 2,
                height: tree.layout.treeHeight,
            ))
        }

        XCTAssertEqual(bulbs.count, ChristmasTree.garlands.reduce(0) { $0 + $1.bulbs })
        XCTAssertEqual(ornaments.count, ChristmasTree.ornamentCount)
        XCTAssertEqual(tree.decorations.filter { $0.kind == .present }.count, ChristmasTree.presents)
        for decoration in bulbs + ornaments {
            XCTAssertTrue(boughs.contains { $0.contains(decoration.position) }, "\(decoration)")
            XCTAssertTrue((0..<ChristmasTree.hues).contains(decoration.hue))
        }
        XCTAssertGreaterThan(ornaments.first!.position.y, ornaments.last!.position.y)
        XCTAssertGreaterThan(bulbs.first!.position.y, bulbs.last!.position.y)
    }

    func testEveryRunDecoratesItsOwnTreeTheSameWayEachTime() {
        let other = ChristmasTree(key: ChristmasTree.Key(seed: UUID(uuidString: "1B2B79F5-0C1A-4E3B-9C8D-7A6F5E4D3C2B")!, size: size, goalSeconds: goal, top: 252))

        XCTAssertEqual(tree.decorations, tree.decorations)
        XCTAssertNotEqual(tree.decorations, other.decorations)
    }

    func testReadyTreeIsBare() {
        let scene = tree.scene(elapsed: 0, restSeconds: 300, settled: false)

        XCTAssertTrue(scene.hung.allSatisfy { $0 == 0 })
        XCTAssertEqual(scene.ornaments, 0)
        XCTAssertEqual(scene.star, 0)
        XCTAssertFalse(scene.finished)
        XCTAssertEqual(ChristmasTree.caption(scene: scene, started: false), "a bare little tree")
        XCTAssertEqual(ChristmasTree.caption(scene: scene, started: true), "stringing the lights")
    }

    func testDecorationsGoUpOneAtATimeThroughTheFocus() {
        let tree = tree
        var previous = 0
        for elapsed in stride(from: 0.0, to: 1_500, by: 5) {
            let count = tree.scene(elapsed: elapsed, restSeconds: 300, settled: false).hung.filter { $0 > 0 }.count
            XCTAssertGreaterThanOrEqual(count, previous)
            XCTAssertLessThanOrEqual(count - previous, 1)
            previous = count
        }
        XCTAssertEqual(previous, tree.decorations.count)
        let half = tree.scene(elapsed: 750, restSeconds: 300, settled: false)
        XCTAssertEqual(Double(half.hung.filter { $0 > 0 }.count), Double(tree.decorations.count) / 2, accuracy: 1)
        XCTAssertEqual(half.star, 0)
        XCTAssertEqual(ChristmasTree.caption(scene: half, started: true), "ornament \(half.ornaments) of \(ChristmasTree.ornamentCount)")
    }

    func testTheStarLightsAndSnowFallsWhenFocusEnds() {
        let tree = tree
        let rest = tree.scene(elapsed: 1_600, restSeconds: 300, settled: false)

        XCTAssertTrue(rest.finished)
        XCTAssertTrue(rest.hung.allSatisfy { $0 == 1 })
        XCTAssertEqual(rest.ornaments, ChristmasTree.ornamentCount)
        XCTAssertEqual(rest.star, 1)
        XCTAssertEqual(rest.snowfall, 1)
        XCTAssertEqual(ChristmasTree.caption(scene: rest, started: true), "merry Christmas")
        XCTAssertEqual(tree.scene(elapsed: 1_500, restSeconds: 300, settled: false).star, 0)
        let complete = tree.scene(elapsed: 1_800, restSeconds: 300, settled: false)
        XCTAssertEqual(complete.star, 1)
        XCTAssertEqual(complete.snowfall, 0)
        XCTAssertEqual(tree.scene(elapsed: 1_500, restSeconds: 0, settled: false).star, 1)
    }

    func testALoopTakesTheDecorationsDownBeforeTheNextCycle() {
        let tree = tree

        XCTAssertEqual(tree.scene(elapsed: 1_790, restSeconds: 300, settled: false, looping: true).star, 1)
        let undressing = tree.scene(elapsed: 1_799, restSeconds: 300, settled: false, looping: true)
        XCTAssertEqual(undressing.star, 0.5, accuracy: 0.0001)
        XCTAssertEqual(undressing.hung[0], 0.5, accuracy: 0.0001)
        XCTAssertEqual(tree.scene(elapsed: 1_800, restSeconds: 300, settled: false, looping: true).star, 0)
        XCTAssertEqual(tree.scene(elapsed: 1_799, restSeconds: 300, settled: true, looping: true).star, 1)
    }

    func testReducedMotionShowsFinishedDecorationsWithoutEasing() {
        let scene = tree.scene(elapsed: 700, restSeconds: 300, settled: true)

        XCTAssertTrue(scene.hung.allSatisfy { $0 == 0 || $0 == 1 })
        XCTAssertTrue(scene.hung.contains(1))
        XCTAssertEqual(tree.scene(elapsed: 1_500, restSeconds: 300, settled: true).star, 1)
    }

    func testUnusualTimesStayInRange() {
        for elapsed in [-5, .nan, .infinity, 1e9] {
            let scene = tree.scene(elapsed: elapsed, restSeconds: 300, settled: false)
            XCTAssertTrue(scene.hung.allSatisfy { (0...1).contains($0) })
            XCTAssertTrue((0...1).contains(scene.star))
        }
        let empty = ChristmasTree(key: ChristmasTree.Key(seed: seed, size: size, goalSeconds: 0))
        XCTAssertTrue(empty.scene(elapsed: 0, restSeconds: 0, settled: false).finished)
    }

    func testBulbsTwinkleMoreDuringRest() {
        let times = stride(from: 0.0, to: 20, by: 0.1)
        let focus = times.map { ChristmasTree.glow(bulb: 3, time: $0, resting: false) }
        let rest = times.map { ChristmasTree.glow(bulb: 3, time: $0, resting: true) }

        XCTAssertTrue((focus + rest).allSatisfy { (0...1.0001).contains($0) })
        XCTAssertGreaterThan(rest.max()! - rest.min()!, focus.max()! - focus.min()!)
    }

    func testElapsedFollowsTheSnapshot() {
        let ready = TimerSnapshot(run: FocusRun(createdAt: date, goalSeconds: 60), at: date)
        let running = TimerSnapshot(run: FocusRun(createdAt: date, startedAt: date, goalSeconds: 60, resumedAt: date), at: date)
        let loop = TimerSnapshot(run: FocusRun(createdAt: date, startedAt: date, goalSeconds: 60, resumedAt: date, loops: true), at: date)

        XCTAssertEqual(ChristmasTree.elapsed(snapshot: ready, at: date.addingTimeInterval(30)), 0)
        XCTAssertEqual(ChristmasTree.elapsed(snapshot: running, at: date.addingTimeInterval(30)), 30)
        XCTAssertEqual(ChristmasTree.elapsed(snapshot: running, at: date.addingTimeInterval(90)), 60)
        XCTAssertEqual(ChristmasTree.elapsed(snapshot: loop, at: date.addingTimeInterval(70)), 10, accuracy: 0.0001)
    }
}
