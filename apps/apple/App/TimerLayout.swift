import SwiftUI

struct TimerLayout: Equatable {
    enum Fold: Equatable {
        case vertical(CGRect)
        case horizontal(CGRect)
    }

    static let controlsHeight: CGFloat = 62
    static let headerTop: CGFloat = 82

    let size: CGSize
    let safeArea: EdgeInsets
    let statusArea: CGRect?
    let fold: Fold?
    let adapts: Bool

    init(size: CGSize, safeArea: EdgeInsets = EdgeInsets(), occlusions: [CGRect] = [], division: CGRect? = nil, folds: Bool = false) {
        self.size = size
        self.safeArea = safeArea
        adapts = folds || safeArea.leading > 0 || safeArea.trailing > 0
        statusArea = adapts ? occlusions.filter { !$0.isEmpty }.reduce(nil) { $0?.union($1) ?? $1 } : nil
        fold = division.flatMap { Self.fold($0, size: size) }
    }

    init(safe: GeometryProxy, full: GeometryProxy) {
        var occlusions: [CGRect] = []
        var division: CGRect?
        var folds = false
        if #available(iOS 27.1, macOS 27.1, *) {
            occlusions = full.reservedRegions(kind: .occlusion).filter(\.isActive).map(\.frame)
            let divisions = full.reservedRegions(kind: .division, options: .includeInactive)
            division = divisions.first(where: \.isActive)?.frame
            folds = !divisions.isEmpty
        }
        self.init(size: full.size, safeArea: safe.safeAreaInsets, occlusions: occlusions, division: division, folds: folds)
    }

    var bounds: CGRect {
        CGRect(origin: .zero, size: size)
    }

    var clockArea: CGRect {
        switch fold {
        case .vertical(let division):
            return CGRect(x: 0, y: safeArea.top, width: division.minX, height: max(0, size.height - safeArea.top - safeArea.bottom))
        case .horizontal(let division):
            let top = safeArea.top + Self.controlsHeight
            return CGRect(x: 0, y: top, width: size.width, height: max(0, division.minY - top))
        case nil:
            return CGRect(x: 0, y: safeArea.top, width: size.width, height: max(0, size.height - safeArea.top - safeArea.bottom))
        }
    }

    var stage: CGRect {
        switch fold {
        case .vertical(let division):
            CGRect(x: division.maxX, y: 0, width: size.width - division.maxX, height: size.height)
        case .horizontal(let division):
            CGRect(x: 0, y: division.maxY, width: size.width, height: size.height - division.maxY)
        case nil:
            bounds
        }
    }

    var clockMargin: CGFloat {
        if case .vertical = fold {
            return safeArea.leading
        }
        return max(safeArea.leading, safeArea.trailing)
    }

    var cornerInset: CGFloat {
        guard let statusArea, statusArea.maxY < size.height / 2 else { return safeArea.trailing + 24 }
        return 0
    }

    private static func fold(_ division: CGRect, size: CGSize) -> Fold? {
        if division.height >= division.width {
            return min(division.minX, size.width - division.maxX) >= size.width / 4 ? .vertical(division) : nil
        }
        return min(division.minY, size.height - division.maxY) >= size.height / 4 ? .horizontal(division) : nil
    }
}

extension View {
    func timerHeader(_ layout: TimerLayout, centered: Bool = true) -> some View {
        let area = layout.clockArea
        let centered = centered && layout.fold != nil
        let top = layout.safeArea.top + TimerLayout.headerTop
        return padding(.horizontal, layout.clockMargin)
            .padding(.top, centered ? area.minY : top)
            .frame(width: area.width, height: centered ? area.maxY : nil, alignment: centered ? .center : .top)
            .frame(width: layout.size.width, alignment: .leading)
    }
}
