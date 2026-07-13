import Foundation

/// Pure, dependency-free strength-training math. Deliberately free of Core Data
/// and SwiftUI so it can be unit-tested in isolation (and compiled/run outside
/// Xcode during early development). All business rules here come from CLAUDE.md §5.
enum LiftingMath {

    // MARK: Dumbbell inventory

    /// The user's actual home dumbbell inventory (lb). Progression is constrained
    /// to these discrete increments. (CLAUDE.md §5 / §3.6 Equipment.)
    static let dumbbellIncrements: [Double] = [5, 8, 10, 12, 15, 20, 25, 30, 35, 40, 45, 50]

    /// Smallest available dumbbell strictly heavier than `weight`, or `nil` if the
    /// user is already at (or above) the top of the rack.
    static func nextDumbbell(above weight: Double) -> Double? {
        dumbbellIncrements.first { $0 > weight + 0.0001 }
    }

    /// Nearest available dumbbell to an arbitrary target weight (ties round up).
    static func nearestDumbbell(to weight: Double) -> Double {
        dumbbellIncrements.min { lhs, rhs in
            let dl = abs(lhs - weight), dr = abs(rhs - weight)
            return dl == dr ? lhs > rhs : dl < dr
        } ?? weight
    }

    // MARK: Progressive overload

    /// The next working weight after a successful cycle at `currentWeight`.
    ///
    /// Rule (§5): increase load by 5% **or the nearest available dumbbell
    /// increment**, whichever the rack allows. Because dumbbells are discrete, we
    /// target +5% and then snap **up** to the next real dumbbell that is at least
    /// that heavy. If already at the top of the rack, weight is unchanged
    /// (further progress comes from reps only).
    static func progressedWeight(currentWeight: Double) -> Double {
        let fivePercentTarget = currentWeight * 1.05
        // Smallest dumbbell that is both heavier than current AND >= the +5% target.
        if let next = dumbbellIncrements.first(where: { $0 > currentWeight + 0.0001 && $0 + 0.0001 >= fivePercentTarget }) {
            return next
        }
        // No increment satisfies both — just take the next dumbbell up if any.
        return nextDumbbell(above: currentWeight) ?? currentWeight
    }

    // MARK: Rep progression window

    /// Reps a lift restarts at after a weight bump. New weight "starts at reduced
    /// reps and rebuilds to 12–15 before progressing again" (§5).
    static let rebuildLowerReps = 8
    static let rebuildUpperReps = 15
    /// Reps that must be reached (at the working weight, across all sets) to earn
    /// a weight increase.
    static let progressionRepThreshold = 12

    /// Reps to prescribe immediately after a weight increase.
    static func startingRepsAfterProgression() -> Int { rebuildLowerReps }

    // MARK: Set outcome

    /// A set is successful only if the lifter met **both** the target weight and
    /// the target reps. Missing either counts as a failed set (§5).
    static func isSetSuccessful(actualWeight: Double, actualReps: Int,
                                targetWeight: Double, targetReps: Int) -> Bool {
        actualWeight + 0.0001 >= targetWeight && actualReps >= targetReps
    }

    /// Whether a lift has earned a weight increase: every logged set met the
    /// target weight AND reached the progression rep threshold.
    static func shouldProgressWeight(sets: [(weight: Double, reps: Int)],
                                     targetWeight: Double,
                                     repThreshold: Int = progressionRepThreshold) -> Bool {
        guard !sets.isEmpty else { return false }
        return sets.allSatisfy { $0.weight + 0.0001 >= targetWeight && $0.reps >= repThreshold }
    }

    // MARK: Estimated 1RM

    /// Epley one-rep-max estimate. Returns the raw weight for a single rep, and
    /// `weight * (1 + reps/30)` for multi-rep sets. (Standard formula; used for
    /// the Est. 1RM dashboard trend.)
    static func estimatedOneRepMax(weight: Double, reps: Int) -> Double {
        guard reps > 1 else { return weight }
        return weight * (1.0 + Double(reps) / 30.0)
    }

    /// Best (highest) Est. 1RM across a collection of sets — what the dashboard
    /// plots for a given day.
    static func bestEstimatedOneRepMax(sets: [(weight: Double, reps: Int)]) -> Double? {
        sets.map { estimatedOneRepMax(weight: $0.weight, reps: $0.reps) }.max()
    }

    // MARK: Rest-day placement

    /// Whether today should be a rest day. Rest falls on "every 4th or 5th day,
    /// placement adjusted by combined strength + cardio volume" (§5): the more
    /// accumulated load, the sooner the 4th-day rest triggers.
    ///
    /// - Parameters:
    ///   - daysSinceLastRest: consecutive training days completed since the last rest.
    ///   - recentLoadFactor: normalized 0...1 measure of recent combined
    ///     strength + imported cardio volume (1 = very high).
    static func shouldRestToday(daysSinceLastRest: Int, recentLoadFactor: Double) -> Bool {
        let load = min(max(recentLoadFactor, 0), 1)
        if daysSinceLastRest >= 5 { return true }        // hard cap at 5 days
        if daysSinceLastRest >= 4 { return true }        // baseline 4th-day rest
        if daysSinceLastRest >= 3 && load >= 0.75 { return true } // pull rest earlier under heavy load
        return false
    }
}
