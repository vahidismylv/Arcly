import Foundation

/// Where the measurements stand against the personal target. The first and latest entries are
/// the only sources of "initial" and "current", so nothing here is stored twice.
nonisolated struct ArcWeightGoalProgress: Equatable {
    let initial: Double
    let current: Double
    let target: Double

    /// How far the measurements have moved from the first entry towards the target, clamped to 0...1
    /// for drawing. It works the same for losing and gaining. Nil when the target equals the first
    /// entry, because there is no distance to cover.
    var fraction: Double? {
        let distance = target - initial
        guard abs(distance) >= Self.sameWeightTolerance else { return nil }
        return min(max((current - initial) / distance, 0), 1)
    }

    /// Kilograms covered towards the target; negative when the measurements moved the other way.
    var covered: Double {
        let distance = target - initial
        guard abs(distance) >= Self.sameWeightTolerance else { return 0 }
        return (current - initial) * (distance > 0 ? 1 : -1)
    }

    var distance: Double {
        abs(target - initial)
    }

    static let sameWeightTolerance = 0.05

    /// Needs at least one entry and a target; with a single entry the first and latest are the same.
    static func make(entries: [ArcWeightEntry], target: Double?) -> ArcWeightGoalProgress? {
        guard let target,
              let first = entries.min(by: { $0.date < $1.date }),
              let latest = entries.max(by: { $0.date < $1.date }) else { return nil }
        return ArcWeightGoalProgress(initial: first.kilograms, current: latest.kilograms, target: target)
    }
}
