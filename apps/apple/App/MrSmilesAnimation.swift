import CoreGraphics
import Foundation

struct MrSmilesAnimation {
    private struct Layout: Equatable {
        let size: CGSize
        let faceRadius: CGFloat
        let screenCornerRadius: CGFloat

        var isEmpty: Bool {
            !(size.width > 0 && size.height > 0)
        }
    }

    private enum Interaction {
        case stop
        case flick(CGVector)
        case move(CGPoint)
        case resize(Layout)
    }

    private struct InteractionEvent {
        let elapsed: TimeInterval
        let interaction: Interaction
    }

    private(set) var motion: MrSmilesMotion?
    private var runID: UUID?
    private var startLayout: Layout?
    private var startHome: CGPoint?
    private var layout: Layout?
    private var latestSnapshot: TimerSnapshot?
    private var interactions: [InteractionEvent] = []
    private var appliedInteractionCount = 0

    mutating func update(
        snapshot incomingSnapshot: TimerSnapshot,
        at date: Date,
        size: CGSize,
        faceRadius: CGFloat,
        screenCornerRadius: CGFloat,
        home: CGPoint? = nil,
    ) {
        let snapshot: TimerSnapshot
        if let latestSnapshot, latestSnapshot.runID == incomingSnapshot.runID, latestSnapshot.sampledAt > incomingSnapshot.sampledAt {
            snapshot = latestSnapshot
        } else {
            snapshot = incomingSnapshot
        }
        let elapsed = activeElapsed(snapshot: snapshot, at: date)
        let layout = Layout(
            size: size,
            faceRadius: faceRadius,
            screenCornerRadius: screenCornerRadius,
        )

        if runID != snapshot.runID {
            interactions.removeAll()
        } else if snapshot.status != .running {
            interactions.removeAll { $0.elapsed > elapsed }
        }

        let moved = self.layout != layout || startHome != home
        let restarts = runID != snapshot.runID || startLayout?.isEmpty != false || (elapsed <= 0 && moved)
        if restarts {
            interactions.removeAll()
            startLayout = layout
            startHome = home
        }
        if restarts || elapsed < (motion?.elapsed ?? 0) || motion == nil {
            let start = startLayout ?? layout
            motion = MrSmilesMotion(
                seed: snapshot.runID,
                size: start.size,
                faceRadius: start.faceRadius,
                screenCornerRadius: start.screenCornerRadius,
                home: startHome,
            )
            runID = snapshot.runID
            self.layout = start
            appliedInteractionCount = 0
        }

        latestSnapshot = snapshot
        if var motion {
            while appliedInteractionCount < interactions.count && interactions[appliedInteractionCount].elapsed <= elapsed {
                let event = interactions[appliedInteractionCount]
                motion.advance(to: event.elapsed)
                apply(event.interaction, to: &motion)
                appliedInteractionCount += 1
            }
            motion.advance(to: elapsed)
            if self.layout != layout, !layout.isEmpty {
                apply(.resize(layout), to: &motion)
                if appliedInteractionCount > 0,
                   case .resize = interactions[appliedInteractionCount - 1].interaction,
                   interactions[appliedInteractionCount - 1].elapsed == motion.elapsed {
                    interactions.remove(at: appliedInteractionCount - 1)
                    appliedInteractionCount -= 1
                }
                interactions.insert(InteractionEvent(elapsed: motion.elapsed, interaction: .resize(layout)), at: appliedInteractionCount)
                appliedInteractionCount += 1
            }
            self.motion = motion
        }
    }

    @discardableResult
    mutating func flick(velocity: CGVector, snapshot: TimerSnapshot, at date: Date) -> Bool {
        interact(.flick(velocity), snapshot: snapshot, at: date)
    }

    @discardableResult
    mutating func stop(snapshot: TimerSnapshot, at date: Date) -> Bool {
        interact(.stop, snapshot: snapshot, at: date)
    }

    @discardableResult
    mutating func move(to position: CGPoint, snapshot: TimerSnapshot, at date: Date) -> Bool {
        interact(.move(position), snapshot: snapshot, at: date)
    }

    private mutating func interact(_ interaction: Interaction, snapshot: TimerSnapshot, at date: Date) -> Bool {
        guard snapshot.status == .running,
              runID == snapshot.runID,
              let latestSnapshot,
              latestSnapshot.status == .running,
              snapshot.sampledAt >= latestSnapshot.sampledAt,
              date.timeIntervalSinceReferenceDate.isFinite,
              activeElapsed(snapshot: snapshot, at: date) < TimeInterval(snapshot.totalSeconds),
              let layout else { return false }

        update(
            snapshot: snapshot,
            at: date,
            size: layout.size,
            faceRadius: layout.faceRadius,
            screenCornerRadius: layout.screenCornerRadius,
            home: startHome,
        )
        guard var motion, apply(interaction, to: &motion) else { return false }
        interactions.removeAll { $0.elapsed > motion.elapsed }
        interactions.append(InteractionEvent(elapsed: motion.elapsed, interaction: interaction))
        appliedInteractionCount = interactions.count
        self.motion = motion
        return true
    }

    @discardableResult
    private mutating func apply(_ interaction: Interaction, to motion: inout MrSmilesMotion) -> Bool {
        switch interaction {
        case .stop:
            motion.stop()
            return true
        case let .flick(velocity):
            return motion.flick(velocity: velocity)
        case let .move(position):
            return motion.move(to: position)
        case let .resize(layout):
            motion.resize(size: layout.size, faceRadius: layout.faceRadius, screenCornerRadius: layout.screenCornerRadius)
            self.layout = layout
            return true
        }
    }

    private func activeElapsed(snapshot: TimerSnapshot, at date: Date) -> TimeInterval {
        let interval = date.timeIntervalSince(snapshot.sampledAt)
        let additional = snapshot.status == .running && interval.isFinite ? max(0, interval) : 0
        return snapshot.status == .ready ? 0 : min(
            TimeInterval(max(0, snapshot.totalSeconds)),
            snapshot.elapsedSeconds + additional,
        )
    }
}
