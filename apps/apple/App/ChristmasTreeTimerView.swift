import SwiftUI

private enum ChristmasPalette {
    static let sky = [
        Color(red: 0.03, green: 0.06, blue: 0.16),
        Color(red: 0.08, green: 0.15, blue: 0.32),
        Color(red: 0.24, green: 0.33, blue: 0.5),
    ]
    static let woods = Color(red: 0.07, green: 0.14, blue: 0.25)
    static let snow = [Color(red: 0.86, green: 0.91, blue: 0.98), Color(red: 0.58, green: 0.68, blue: 0.84)]
    static let cap = Color(red: 0.93, green: 0.96, blue: 1)
    static let needles = [Color(red: 0.13, green: 0.38, blue: 0.26), Color(red: 0.05, green: 0.2, blue: 0.16)]
    static let trunk = Color(red: 0.3, green: 0.19, blue: 0.13)
    static let wire = Color(red: 0.03, green: 0.12, blue: 0.1)
    static let gold = Color(red: 1, green: 0.82, blue: 0.36)
    static let star = Color(red: 1, green: 0.93, blue: 0.66)
    static let shadow = Color(red: 0.1, green: 0.17, blue: 0.34)
    static let ink = Color(red: 0.95, green: 0.96, blue: 1)
    static let love = Color(red: 0.95, green: 0.35, blue: 0.36)
    static let bulbs = [
        Color(red: 1, green: 0.36, blue: 0.34),
        Color(red: 1, green: 0.8, blue: 0.35),
        Color(red: 0.42, green: 0.9, blue: 0.5),
        Color(red: 0.45, green: 0.75, blue: 1),
        Color(red: 1, green: 0.58, blue: 0.85),
    ]
    static let ornaments = [
        Color(red: 0.83, green: 0.16, blue: 0.2),
        Color(red: 0.9, green: 0.68, blue: 0.24),
        Color(red: 0.8, green: 0.85, blue: 0.93),
        Color(red: 0.2, green: 0.42, blue: 0.78),
        Color(red: 0.58, green: 0.24, blue: 0.56),
    ]
}

struct ChristmasTreeTimerView: View {
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var tree: ChristmasTree?

    let snapshot: TimerSnapshot

    var body: some View {
        GeometryReader { safeGeometry in
            GeometryReader { geometry in
                let layout = TimerLayout(safe: safeGeometry, full: geometry)
                let key = ChristmasTree.Key(
                    seed: snapshot.runID,
                    size: geometry.size,
                    goalSeconds: snapshot.goalSeconds,
                    stage: layout.stage,
                    top: layout.fold == nil ? layout.safeArea.top + 190 : max(layout.stage.minY, layout.safeArea.top + TimerLayout.controlsHeight) + 24,
                )
                let tree = tree(for: key)

                TimelineView(.animation(
                    minimumInterval: 1.0 / 60,
                    paused: snapshot.status != .running || scenePhase != .active || reduceMotion,
                )) { context in
                    let elapsed = ChristmasTree.elapsed(snapshot: snapshot, at: context.date)
                    let scene = tree.scene(
                        elapsed: elapsed,
                        restSeconds: snapshot.restSeconds,
                        settled: reduceMotion,
                        looping: snapshot.loops && snapshot.status == .running,
                    )
                    let caption = ChristmasTree.caption(scene: scene, started: snapshot.status != .ready)

                    ZStack(alignment: .top) {
                        ChristmasNight(tree: tree, scene: scene, time: reduceMotion ? 0 : elapsed)
                            .accessibilityHidden(true)

                        VStack(spacing: 2) {
                            Text(snapshot.clockText)
                                .font(.system(size: 58, weight: .light, design: .serif))
                                .monospacedDigit()
                                .contentTransition(.numericText(countsDown: true))

                            HStack(spacing: 7) {
                                Text(caption)
                                    .font(.system(.title3, design: .serif).italic())
                                    .monospacedDigit()
                                if scene.finished {
                                    Image(systemName: "heart.fill")
                                        .font(.system(size: 15))
                                        .foregroundStyle(ChristmasPalette.love)
                                }
                            }
                            .id(scene.finished)
                            .transition(.opacity)
                        }
                        .foregroundStyle(ChristmasPalette.ink)
                        .shadow(color: ChristmasPalette.shadow.opacity(0.6), radius: 6)
                        .timerHeader(layout)
                        .animation(.easeInOut(duration: 0.6), value: scene.finished)
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel("\(accessibilityStatus). \(snapshot.clockText) remaining. \(caption). \(snapshot.goalSeconds / 60) minute focus. \(snapshot.restSeconds / 60) minute rest.")
                    }
                }
                .onChange(of: key, initial: true) { _, key in
                    self.tree = self.tree(for: key)
                }
            }
            .ignoresSafeArea()
        }
    }

    private func tree(for key: ChristmasTree.Key) -> ChristmasTree {
        if let tree, tree.key == key {
            return tree
        }
        return ChristmasTree(key: key)
    }

    private var accessibilityStatus: String {
        switch snapshot.status {
        case .ready: "Ready"
        case .running: snapshot.isResting ? "Resting" : "Focusing"
        case .paused: snapshot.isResting ? "Rest paused" : "Paused"
        case .complete: "Complete"
        }
    }
}

struct ChristmasTreeThemePreview: View {
    var body: some View {
        GeometryReader { geometry in
            let tree = ChristmasTree(key: ChristmasTree.Key(
                seed: UUID(uuid: (0x4F, 0x54, 0x61, 0x6E, 0x6E, 0x65, 0x6E, 0x62, 0x61, 0x75, 0x6D, 0x4F, 0x54, 0x61, 0x6E, 0x21)),
                size: geometry.size,
                goalSeconds: 1_500,
                top: 34,
            ))

            ZStack(alignment: .top) {
                ChristmasNight(tree: tree, scene: tree.scene(elapsed: 1_560, restSeconds: 300, settled: true), time: 0)

                Text("04:00")
                    .font(.system(size: 17, weight: .light, design: .serif))
                    .monospacedDigit()
                    .foregroundStyle(ChristmasPalette.ink)
                    .padding(.top, 12)
            }
        }
        .environment(\.colorScheme, .dark)
        .accessibilityHidden(true)
    }
}

struct ChristmasBoughs: Shape {
    let tier: ChristmasTier

    func path(in rect: CGRect) -> Path {
        func point(_ across: CGFloat, _ down: CGFloat) -> CGPoint {
            CGPoint(x: rect.midX + across * rect.width / 2, y: rect.minY + down * rect.height)
        }

        let drop = tier.bottom - tier.top
        var path = Path()
        path.move(to: point(-tier.topWidth, tier.top))
        path.addLine(to: point(tier.topWidth, tier.top))
        path.addQuadCurve(
            to: point(tier.bottomWidth, tier.bottom),
            control: point(tier.topWidth + (tier.bottomWidth - tier.topWidth) * 0.42, tier.top + drop * 0.62),
        )
        let scallops = Self.scallops(tier)
        for index in 0..<scallops {
            let start = 1 - 2 * CGFloat(index) / CGFloat(scallops)
            let end = 1 - 2 * CGFloat(index + 1) / CGFloat(scallops)
            path.addQuadCurve(
                to: point(end * tier.bottomWidth, tier.bottom - drop * (index == scallops - 1 ? 0 : 0.03)),
                control: point((start + end) / 2 * tier.bottomWidth, tier.bottom - drop * 0.2),
            )
        }
        path.addQuadCurve(
            to: point(-tier.topWidth, tier.top),
            control: point(-tier.topWidth - (tier.bottomWidth - tier.topWidth) * 0.42, tier.top + drop * 0.62),
        )
        path.closeSubpath()
        return path
    }

    static func scallops(_ tier: ChristmasTier) -> Int {
        max(3, Int((tier.bottomWidth * 9).rounded()))
    }
}

struct ChristmasStar: Shape {
    func path(in rect: CGRect) -> Path {
        let center = CGPoint(x: rect.midX, y: rect.midY)
        let outer = min(rect.width, rect.height) / 2
        var path = Path()
        path.addLines((0..<10).map { index in
            let angle = Double(index) * .pi / 5 - .pi / 2
            let radius = index.isMultiple(of: 2) ? outer : outer * 0.45
            return CGPoint(x: center.x + CGFloat(cos(angle)) * radius, y: center.y + CGFloat(sin(angle)) * radius)
        })
        path.closeSubpath()
        return path
    }
}

private struct ChristmasNight: View {
    let tree: ChristmasTree
    let scene: ChristmasTreeScene
    let time: TimeInterval

    private var layout: ChristmasTreeLayout {
        tree.layout
    }

    var body: some View {
        Canvas { context, size in
            drawSky(in: context, size: size)
            drawWoods(in: context, size: size)
            drawSnow(in: context, size: size, near: false)
            drawGround(in: context, size: size)
            drawTree(in: context)
            drawDecorations(in: context)
            drawStar(in: context)
            drawSnow(in: context, size: size, near: true)
        }
    }

    private func drawSky(in context: GraphicsContext, size: CGSize) {
        context.fill(Path(CGRect(origin: .zero, size: size)), with: .linearGradient(
            Gradient(colors: ChristmasPalette.sky),
            startPoint: .zero,
            endPoint: CGPoint(x: 0, y: layout.groundLevel),
        ))
        var stars = Path()
        for index in 0..<60 {
            let twinkle = 0.5 + 0.5 * sin(time * 1.4 + Double(index) * 2.3)
            let radius = 0.4 + CGFloat(Self.noise(index, 3.1)) * CGFloat(0.4 + 0.6 * twinkle)
            let center = CGPoint(x: CGFloat(Self.noise(index, 12.9898)) * size.width, y: CGFloat(Self.noise(index, 78.233)) * layout.groundLevel * 0.75)
            stars.addEllipse(in: Self.circle(center, radius))
        }
        context.fill(stars, with: .color(.white.opacity(0.7)))
        let lit = scene.hung.reduce(0, +) / Double(max(1, scene.hung.count))
        let center = CGPoint(x: layout.treeTop.x, y: layout.treeTop.y + layout.treeHeight * 0.6)
        let glow = layout.treeHeight
        context.fill(Path(ellipseIn: Self.circle(center, glow)), with: .radialGradient(
            Gradient(colors: [ChristmasPalette.gold.opacity(0.22 * lit), ChristmasPalette.gold.opacity(0)]),
            center: center,
            startRadius: 0,
            endRadius: glow,
        ))
    }

    private func drawWoods(in context: GraphicsContext, size: CGSize) {
        for layer in 0..<2 {
            let count = max(8, Int(size.width / (layer == 0 ? 22 : 34)))
            var woods = Path()
            for index in 0...count {
                let seed = index + layer * 100
                let x = size.width * (CGFloat(index) + CGFloat(Self.noise(seed, 5.3) - 0.5)) / CGFloat(count)
                let height = size.height * CGFloat(layer == 0 ? 0.09 : 0.065) * CGFloat(0.6 + 0.7 * Self.noise(seed, 9.7))
                let base = layout.groundLevel + 6
                woods.addLines([CGPoint(x: x - height * 0.24, y: base), CGPoint(x: x, y: base - height), CGPoint(x: x + height * 0.24, y: base)])
                woods.closeSubpath()
            }
            context.fill(woods, with: .color(ChristmasPalette.woods.opacity(layer == 0 ? 0.45 : 0.85)))
        }
    }

    private func drawGround(in context: GraphicsContext, size: CGSize) {
        var ground = Path()
        ground.move(to: CGPoint(x: 0, y: size.height))
        for step in 0...48 {
            let x = size.width * CGFloat(step) / 48
            ground.addLine(to: CGPoint(x: x, y: layout.groundY(at: x)))
        }
        ground.addLine(to: CGPoint(x: size.width, y: size.height))
        ground.closeSubpath()
        context.fill(ground, with: .linearGradient(
            Gradient(colors: ChristmasPalette.snow),
            startPoint: CGPoint(x: 0, y: layout.groundLevel - size.height * 0.02),
            endPoint: CGPoint(x: 0, y: size.height),
        ))
        let width = layout.halfWidth
        let shade = CGRect(x: layout.treeTop.x - width, y: layout.groundLevel - width * 0.06, width: width * 2, height: width * 0.24)
        context.fill(Path(ellipseIn: shade), with: .radialGradient(
            Gradient(colors: [ChristmasPalette.shadow.opacity(0.45), ChristmasPalette.shadow.opacity(0)]),
            center: CGPoint(x: shade.midX, y: shade.midY),
            startRadius: 0,
            endRadius: width,
        ))
    }

    private func drawTree(in context: GraphicsContext) {
        let half = layout.halfWidth
        let trunk = CGRect(
            x: layout.treeTop.x - half * 0.1,
            y: layout.treeBase - half * 0.2,
            width: half * 0.2,
            height: layout.groundLevel - layout.treeBase + half * 0.24,
        )
        context.fill(Path(roundedRect: trunk, cornerRadius: half * 0.02), with: .color(ChristmasPalette.trunk))
        let box = CGRect(x: layout.treeTop.x - half, y: layout.treeTop.y, width: half * 2, height: layout.treeHeight)
        for tier in ChristmasTreeLayout.tiers.reversed() {
            let boughs = ChristmasBoughs(tier: tier).path(in: box)
            let top = box.minY + tier.top * box.height
            let bottom = box.minY + tier.bottom * box.height
            var shadow = context
            shadow.translateBy(x: 0, y: half * 0.03)
            shadow.fill(boughs, with: .color(ChristmasPalette.wire.opacity(0.45)))
            context.fill(boughs, with: .linearGradient(
                Gradient(colors: ChristmasPalette.needles.reversed()),
                startPoint: CGPoint(x: 0, y: top),
                endPoint: CGPoint(x: 0, y: bottom),
            ))
            var dusting = context
            dusting.clip(to: boughs)
            for side in [CGFloat(-1), 1] {
                var cap = Path()
                let start = CGPoint(x: box.midX + side * tier.topWidth * half, y: top)
                let end = CGPoint(x: box.midX + side * tier.bottomWidth * half, y: bottom)
                let control = CGPoint(
                    x: box.midX + side * (tier.topWidth + (tier.bottomWidth - tier.topWidth) * 0.42) * half,
                    y: top + (bottom - top) * 0.62,
                )
                cap.move(to: start)
                cap.addQuadCurve(to: end, control: control)
                dusting.stroke(cap, with: .color(ChristmasPalette.cap.opacity(0.85)), style: StrokeStyle(lineWidth: half * 0.045, lineCap: .round))
            }
        }
    }

    private func drawDecorations(in context: GraphicsContext) {
        var bulb = 0
        for (index, garland) in ChristmasTree.garlands.enumerated() {
            let shown = tree.decorations[decorationIndices(of: garland, after: bulb)]
            let hung = scene.hung[decorationIndices(of: garland, after: bulb)]
            bulb = decorationIndices(of: garland, after: bulb).upperBound
            let strung = hung.reduce(0, +) / Double(max(1, garland.bulbs))
            if strung > 0, let first = shown.first {
                let start: CGFloat = first.position.x < layout.treeTop.x ? -1 : 1
                var wire = Path()
                for step in 0...32 {
                    let across = start - start * 2 * CGFloat(strung) * CGFloat(step) / 32
                    let point = ChristmasTree.garlandPoint(index, across: across, layout: layout)
                    step == 0 ? wire.move(to: point) : wire.addLine(to: point)
                }
                context.stroke(wire, with: .color(ChristmasPalette.wire), lineWidth: max(0.6, layout.halfWidth * 0.008))
            }
            while bulb < tree.decorations.count, tree.decorations[bulb].kind != .bulb {
                bulb += 1
            }
        }
        for (index, decoration) in tree.decorations.enumerated() where scene.hung[index] > 0 {
            switch decoration.kind {
            case .bulb: drawBulb(decoration, index: index, shown: scene.hung[index], in: context)
            case .ornament: drawOrnament(decoration, index: index, shown: scene.hung[index], in: context)
            case .present: drawPresent(decoration, shown: scene.hung[index], in: context)
            }
        }
    }

    private func decorationIndices(of garland: (fraction: CGFloat, bulbs: Int), after start: Int) -> Range<Int> {
        start..<min(tree.decorations.count, start + garland.bulbs)
    }

    private func drawBulb(_ bulb: ChristmasDecoration, index: Int, shown: Double, in context: GraphicsContext) {
        let glow = ChristmasTree.glow(bulb: index, time: time, resting: scene.finished) * shown
        let color = ChristmasPalette.bulbs[bulb.hue]
        let halo = bulb.size * 4.5
        context.fill(Path(ellipseIn: Self.circle(bulb.position, halo)), with: .radialGradient(
            Gradient(colors: [color.opacity(0.55 * glow), color.opacity(0)]),
            center: bulb.position,
            startRadius: 0,
            endRadius: halo,
        ))
        context.fill(Path(ellipseIn: Self.circle(bulb.position, bulb.size)), with: .color(color.mix(with: .white, by: 0.45 * glow).opacity(shown)))
    }

    private func drawOrnament(_ ornament: ChristmasDecoration, index: Int, shown: Double, in context: GraphicsContext) {
        let swing = 0.1 * sin(time * 1.1 + Double(index)) + 0.5 * (1 - shown) * sin(shown * 9)
        var local = context
        local.opacity = min(1, shown * 2)
        local.translateBy(x: ornament.position.x, y: ornament.position.y - ornament.size * CGFloat(1.3 + 2.2 * (1 - shown)))
        local.rotate(by: .radians(swing))
        let radius = ornament.size
        let center = CGPoint(x: 0, y: radius * 1.3)
        let color = ChristmasPalette.ornaments[ornament.hue]
        local.fill(Path(CGRect(x: -radius * 0.24, y: 0, width: radius * 0.48, height: radius * 0.45)), with: .color(ChristmasPalette.gold))
        local.fill(Path(ellipseIn: Self.circle(center, radius)), with: .radialGradient(
            Gradient(colors: [color.mix(with: .white, by: 0.55), color, color.mix(with: .black, by: 0.4)]),
            center: CGPoint(x: -radius * 0.35, y: radius * 0.9),
            startRadius: 0,
            endRadius: radius * 1.7,
        ))
        if ornament.hue.isMultiple(of: 2) {
            var band = local
            band.clip(to: Path(ellipseIn: Self.circle(center, radius)))
            band.fill(Path(CGRect(x: -radius, y: center.y - radius * 0.14, width: radius * 2, height: radius * 0.28)), with: .color(.white.opacity(0.55)))
        }
        local.fill(Path(ellipseIn: Self.circle(CGPoint(x: -radius * 0.36, y: radius * 0.92), radius * 0.18)), with: .color(.white.opacity(0.8)))
    }

    private func drawPresent(_ present: ChristmasDecoration, shown: Double, in context: GraphicsContext) {
        let width = present.size
        let height = width * 0.74
        let color = ChristmasPalette.ornaments[present.hue]
        let ribbon = present.hue == 1 ? ChristmasPalette.ornaments[0] : ChristmasPalette.gold
        var local = context
        local.opacity = min(1, shown * 2)
        local.translateBy(x: present.position.x, y: present.position.y - width * CGFloat(1 - shown))
        let box = CGRect(x: -width / 2, y: -height, width: width, height: height)
        local.fill(Path(roundedRect: box, cornerRadius: width * 0.04), with: .linearGradient(
            Gradient(colors: [color.mix(with: .white, by: 0.12), color.mix(with: .black, by: 0.3)]),
            startPoint: CGPoint(x: box.minX, y: box.minY),
            endPoint: CGPoint(x: box.maxX, y: box.maxY),
        ))
        let lid = CGRect(x: box.minX - width * 0.04, y: box.minY, width: width * 1.08, height: height * 0.24)
        local.fill(Path(roundedRect: lid, cornerRadius: width * 0.03), with: .color(color.mix(with: .white, by: 0.2)))
        local.fill(Path(CGRect(x: -width * 0.07, y: box.minY, width: width * 0.14, height: height)), with: .color(ribbon))
        for side in [CGFloat(-1), 1] {
            var bow = Path()
            bow.move(to: CGPoint(x: 0, y: box.minY))
            bow.addCurve(
                to: CGPoint(x: 0, y: box.minY),
                control1: CGPoint(x: side * width * 0.5, y: box.minY - width * 0.36),
                control2: CGPoint(x: side * width * 0.46, y: box.minY + width * 0.06),
            )
            local.fill(bow, with: .color(ribbon))
        }
    }

    private func drawStar(in context: GraphicsContext) {
        guard scene.star > 0 else { return }
        let center = CGPoint(x: layout.treeTop.x, y: layout.treeTop.y - layout.starRadius * 0.25)
        let pulse = 1 + 0.08 * sin(time * 1.7)
        let halo = layout.starRadius * CGFloat(4.6 * pulse)
        context.fill(Path(ellipseIn: Self.circle(center, halo)), with: .radialGradient(
            Gradient(colors: [ChristmasPalette.star.opacity(0.75 * scene.star), ChristmasPalette.gold.opacity(0.2 * scene.star), ChristmasPalette.gold.opacity(0)]),
            center: center,
            startRadius: 0,
            endRadius: halo,
        ))
        let radius = layout.starRadius * CGFloat(0.4 + 0.6 * scene.star)
        var local = context
        local.opacity = min(1, scene.star * 2)
        local.fill(ChristmasStar().path(in: Self.circle(center, radius)), with: .linearGradient(
            Gradient(colors: [ChristmasPalette.star, ChristmasPalette.gold]),
            startPoint: CGPoint(x: center.x, y: center.y - radius),
            endPoint: CGPoint(x: center.x, y: center.y + radius),
        ))
    }

    private func drawSnow(in context: GraphicsContext, size: CGSize, near: Bool) {
        let count = near ? 26 : 70
        var flakes = Path()
        var flurry = Path()
        for index in 0..<count {
            let seed = index + (near ? 500 : 0)
            let speed = (near ? 46 : 24) * (0.7 + 0.6 * Self.noise(seed, 2.7))
            let span = size.height + 20
            let y = (CGFloat(Self.noise(seed, 78.233)) * span + CGFloat(time * speed)).truncatingRemainder(dividingBy: span) - 10
            let drift = CGFloat(sin(time * (0.4 + Self.noise(seed, 6.1) * 0.5) + Double(seed))) * 12
            let radius = CGFloat(near ? 1.5 : 0.8) * CGFloat(0.7 + 0.9 * Self.noise(seed, 4.4))
            let flake = Self.circle(CGPoint(x: CGFloat(Self.noise(seed, 12.9898)) * size.width + drift, y: y), radius)
            if index.isMultiple(of: 4) {
                flakes.addEllipse(in: flake)
            } else {
                flurry.addEllipse(in: flake)
            }
        }
        context.fill(flakes, with: .color(.white.opacity(0.65)))
        if scene.snowfall > 0 {
            context.fill(flurry, with: .color(.white.opacity(0.75 * scene.snowfall)))
        }
    }

    private static func circle(_ center: CGPoint, _ radius: CGFloat) -> CGRect {
        CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2)
    }

    private static func noise(_ index: Int, _ salt: Double) -> Double {
        let value = sin(Double(index + 1) * salt) * 43_758.5453
        return value - value.rounded(.down)
    }
}
