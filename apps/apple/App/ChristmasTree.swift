import CoreGraphics
import Foundation

struct ChristmasTier: Equatable {
    let top: CGFloat
    let bottom: CGFloat
    let topWidth: CGFloat
    let bottomWidth: CGFloat
}

struct ChristmasDecoration: Equatable {
    enum Kind: Equatable {
        case bulb
        case ornament
        case present
    }

    let kind: Kind
    let position: CGPoint
    let size: CGFloat
    let hue: Int
}

struct ChristmasTreeLayout: Equatable {
    static let tiers = [
        ChristmasTier(top: 0, bottom: 0.34, topWidth: 0, bottomWidth: 0.46),
        ChristmasTier(top: 0.2, bottom: 0.58, topWidth: 0.14, bottomWidth: 0.66),
        ChristmasTier(top: 0.42, bottom: 0.8, topWidth: 0.24, bottomWidth: 0.84),
        ChristmasTier(top: 0.64, bottom: 1, topWidth: 0.34, bottomWidth: 1),
    ]

    let size: CGSize
    let groundLevel: CGFloat
    let treeTop: CGPoint
    let treeHeight: CGFloat
    let halfWidth: CGFloat
    let starRadius: CGFloat

    init(size: CGSize, stage: CGRect? = nil, top: CGFloat = 0) {
        let width = max(0, size.width.isFinite ? size.width : 0)
        let height = max(0, size.height.isFinite ? size.height : 0)
        let stage = stage ?? CGRect(x: 0, y: 0, width: width, height: height)
        self.size = CGSize(width: width, height: height)
        groundLevel = height * 0.86
        let room = max(1, groundLevel - max(top, stage.minY))
        halfWidth = max(1, min(stage.width * 0.42, room * 0.36, 230))
        treeHeight = halfWidth / 0.42
        starRadius = halfWidth * 0.14
        treeTop = CGPoint(x: stage.midX, y: groundLevel - treeHeight * 1.05)
    }

    var treeBase: CGFloat {
        treeTop.y + treeHeight
    }

    func reach(at fraction: CGFloat) -> CGFloat {
        let widest = Self.tiers.filter { fraction >= $0.top && fraction <= $0.bottom }.map { tier -> CGFloat in
            let down = (fraction - tier.top) / (tier.bottom - tier.top)
            let step = (1.24 - (1.5376 - 0.96 * down).squareRoot()) / 0.48
            return tier.topWidth + (tier.bottomWidth - tier.topWidth) * (0.84 * step + 0.16 * step * step)
        }.max() ?? 0
        return widest * halfWidth
    }

    func point(_ across: CGFloat, _ fraction: CGFloat) -> CGPoint {
        CGPoint(x: treeTop.x + across * reach(at: fraction), y: treeTop.y + fraction * treeHeight)
    }

    func groundY(at x: CGFloat) -> CGFloat {
        let offset = (x - treeTop.x) / max(1, size.width * 0.5)
        return groundLevel - size.height * 0.02 * exp(-offset * offset * 2)
    }
}

struct ChristmasTreeScene: Equatable {
    let hung: [Double]
    let ornaments: Int
    let star: Double
    let snowfall: Double
    let finished: Bool
}

struct ChristmasTree {
    struct Key: Equatable {
        let seed: UUID
        let size: CGSize
        let goalSeconds: Int
        var stage: CGRect?
        var top: CGFloat = 0
    }

    static let garlands: [(fraction: CGFloat, bulbs: Int)] = [(0.94, 11), (0.76, 9), (0.55, 7), (0.34, 5), (0.2, 3)]
    static let rows: [(fraction: CGFloat, ornaments: Int)] = [(0.87, 7), (0.68, 6), (0.48, 5), (0.28, 3), (0.14, 1)]
    static let garlandSag: CGFloat = 0.035
    static let presents = 3
    static let hangDuration: TimeInterval = 0.7
    static let starDuration: TimeInterval = 1.5
    static let undressDuration: TimeInterval = 2
    static let hues = 5

    static var ornamentCount: Int {
        rows.reduce(0) { $0 + $1.ornaments }
    }

    let key: Key
    let layout: ChristmasTreeLayout
    let decorations: [ChristmasDecoration]
    private let hangTimes: [TimeInterval]

    init(key: Key) {
        self.key = key
        let layout = ChristmasTreeLayout(size: key.size, stage: key.stage, top: key.top)
        self.layout = layout
        var random = Random(seed: key.seed)
        var decorations: [ChristmasDecoration] = []
        let gifts: [(across: CGFloat, size: CGFloat)] = [(-0.62, 0.3), (0.58, 0.34), (-0.22, 0.24)]
        for (index, garland) in Self.garlands.enumerated() {
            let leftward = random.next() % 2 == 0
            for bulb in 0..<garland.bulbs {
                let step = CGFloat(bulb) / CGFloat(max(1, garland.bulbs - 1))
                let across = leftward ? 1 - 2 * step : 2 * step - 1
                decorations.append(ChristmasDecoration(
                    kind: .bulb,
                    position: Self.garlandPoint(index, across: across, layout: layout),
                    size: layout.halfWidth * 0.028,
                    hue: bulb % Self.hues,
                ))
            }
            let row = Self.rows[index]
            var hung: [ChristmasDecoration] = []
            for ornament in 0..<row.ornaments {
                let across = (CGFloat(ornament) + 0.5) / CGFloat(row.ornaments) * 2 - 1
                let jitter = CGFloat(random.unit() - 0.5)
                let fraction = row.fraction + 0.025 * CGFloat(random.unit() - 0.5)
                hung.append(ChristmasDecoration(
                    kind: .ornament,
                    position: layout.point((across + jitter * 0.12) * 0.86, fraction),
                    size: layout.halfWidth * CGFloat(0.052 + 0.016 * random.unit()),
                    hue: Int(random.next() % UInt64(Self.hues)),
                ))
            }
            for position in hung.indices.reversed() where position > 0 {
                hung.swapAt(position, Int(random.next() % UInt64(position + 1)))
            }
            decorations += hung
            if index < Self.presents {
                let gift = gifts[index]
                let x = layout.treeTop.x + gift.across * layout.halfWidth
                decorations.append(ChristmasDecoration(
                    kind: .present,
                    position: CGPoint(x: x, y: layout.groundY(at: x) + layout.halfWidth * 0.09),
                    size: layout.halfWidth * gift.size,
                    hue: Int(random.next() % UInt64(Self.hues)),
                ))
            }
        }
        self.decorations = decorations
        let goal = TimeInterval(max(0, key.goalSeconds))
        hangTimes = decorations.indices.map { goal * TimeInterval($0 + 1) / TimeInterval(decorations.count + 1) }
    }

    static func garlandPoint(_ index: Int, across: CGFloat, layout: ChristmasTreeLayout) -> CGPoint {
        let end = garlands[index].fraction - garlandSag
        return CGPoint(
            x: layout.treeTop.x + across * layout.reach(at: end) * 0.93,
            y: layout.treeTop.y + (end + garlandSag * (1 - across * across)) * layout.treeHeight,
        )
    }

    static func caption(scene: ChristmasTreeScene, started: Bool) -> String {
        if scene.finished {
            return "merry Christmas"
        }
        if !started {
            return "a bare little tree"
        }
        return scene.ornaments == 0 ? "stringing the lights" : "ornament \(scene.ornaments) of \(ornamentCount)"
    }

    static func elapsed(snapshot: TimerSnapshot, at date: Date) -> TimeInterval {
        let total = TimeInterval(max(0, snapshot.totalSeconds))
        guard snapshot.status != .ready, total > 0 else { return 0 }
        let saved = snapshot.elapsedSeconds.isFinite ? max(0, snapshot.elapsedSeconds) : 0
        let interval = date.timeIntervalSince(snapshot.sampledAt)
        let additional = snapshot.status == .running && interval.isFinite ? max(0, interval) : 0
        let elapsed = saved + additional
        return snapshot.loops && snapshot.status == .running ? elapsed.truncatingRemainder(dividingBy: total) : min(total, elapsed)
    }

    func scene(elapsed rawElapsed: TimeInterval, restSeconds: Int, settled: Bool, looping: Bool = false) -> ChristmasTreeScene {
        let goal = TimeInterval(max(0, key.goalSeconds))
        let rest = TimeInterval(max(0, restSeconds))
        let elapsed = min(goal + rest, max(0, rawElapsed.isFinite ? rawElapsed : 0))
        let finished = elapsed >= goal
        let gap = goal / TimeInterval(decorations.count + 1)
        let duration = max(0.001, min(Self.hangDuration, gap * 0.8))
        let dressed = looping && !settled && rest > 0 && finished
            ? Self.smoothstep((goal + rest - elapsed) / min(Self.undressDuration, rest))
            : 1
        let hung = hangTimes.map { time -> Double in
            guard elapsed >= time || finished else { return 0 }
            return (settled ? 1 : Self.smoothstep((elapsed - time) / duration)) * dressed
        }
        let ornaments = zip(decorations, hangTimes).filter { $0.kind == .ornament && (elapsed >= $1 || finished) }.count
        let resting = finished && elapsed < goal + rest
        let snowfall = settled ? (resting ? 1 : 0) : resting ? Self.smoothstep(min(elapsed - goal, goal + rest - elapsed) / 3) : 0
        let star = finished ? (settled || rest <= 0 ? 1 : Self.smoothstep((elapsed - goal) / min(Self.starDuration, rest))) * dressed : 0
        return ChristmasTreeScene(hung: hung, ornaments: ornaments, star: star, snowfall: snowfall, finished: finished)
    }

    static func glow(bulb index: Int, time: TimeInterval, resting: Bool) -> Double {
        let phase = Double(index) * 2.1
        return resting ? 0.55 + 0.45 * sin(time * 3.2 + phase) : 0.88 + 0.12 * sin(time * 0.9 + phase)
    }

    private static func smoothstep(_ value: Double) -> Double {
        let x = min(1, max(0, value.isFinite ? value : 0))
        return x * x * (3 - 2 * x)
    }

    private struct Random {
        var state: UInt64

        init(seed: UUID) {
            state = seed.uuidString.utf8.reduce(UInt64(14_695_981_039_346_656_037)) { ($0 ^ UInt64($1)) &* 1_099_511_628_211 }
        }

        mutating func next() -> UInt64 {
            state &+= 0x9E37_79B9_7F4A_7C15
            var value = state
            value = (value ^ (value >> 30)) &* 0xBF58_476D_1CE4_E5B9
            value = (value ^ (value >> 27)) &* 0x94D0_49BB_1331_11EB
            return value ^ (value >> 31)
        }

        mutating func unit() -> Double {
            Double(next() >> 11) / 9_007_199_254_740_992
        }
    }
}
