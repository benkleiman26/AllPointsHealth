import Foundation

/// Stand-in `BiometricDataSource` used under a free Apple ID (no HealthKit).
/// Returns plausible, self-consistent values for the single developer user so the
/// full app — biometrics entry, dashboards, rest-day logic — can be built and
/// demoed before HealthKit is wired in. Swapped for `HealthKitDataSource` in the
/// final phase without any call-site changes. (CLAUDE.md §2.)
struct MockBiometricDataSource: BiometricDataSource {

    /// Small deterministic jitter so repeated reads look "live" without a device.
    private func jitter(_ base: Double, _ spread: Double) -> Double {
        base + Double.random(in: -spread...spread)
    }

    func getBodyWeight() async -> Double? {
        // Advanced lifter, cutting visceral fat — trending gently down around 188 lb.
        jitter(188.2, 0.6)
    }

    func getBodyComposition() async -> BodyComposition? {
        BodyComposition(
            bodyFatPercentage: jitter(18.4, 0.4),
            visceralFatIndex: jitter(9, 0.0).rounded(),
            skeletalMuscleMass: jitter(82.1, 0.5),
            bodyWaterPercentage: jitter(55.2, 0.4),
            metabolicAge: jitter(34, 0.0).rounded()
        )
    }

    func getCardioSessions(since date: Date) async -> [CardioSession] {
        // A couple of Garmin Fenix–style sessions in the recent window.
        let now = Date()
        let candidates: [CardioSession] = [
            CardioSession(date: now.addingTimeInterval(-1 * 86_400), activityType: "Zone 2 Ride",
                          durationMinutes: 52, activeCalories: 640, averageHeartRate: 128),
            CardioSession(date: now.addingTimeInterval(-3 * 86_400), activityType: "Incline Walk",
                          durationMinutes: 40, activeCalories: 300, averageHeartRate: 112),
            CardioSession(date: now.addingTimeInterval(-6 * 86_400), activityType: "Rucking",
                          durationMinutes: 45, activeCalories: 420, averageHeartRate: 118)
        ]
        return candidates.filter { $0.date >= date }
    }

    // MARK: Seed history

    /// Deterministic ~90-day back-history for a metric, used to prime the
    /// Dashboard trend charts on a fresh install. Values ease toward `endValue`.
    static func seededHistory(for metric: MetricType, days: Int = 90) -> [(date: Date, value: Double)] {
        let (startValue, endValue): (Double, Double)
        switch metric {
        case .bodyWeight: (startValue, endValue) = (196.0, 188.2)
        case .bodyFatPercentage: (startValue, endValue) = (22.0, 18.4)
        case .visceralFatIndex: (startValue, endValue) = (12, 9)
        case .skeletalMuscleMass: (startValue, endValue) = (79.0, 82.1)
        case .bodyWaterPercentage: (startValue, endValue) = (52.0, 55.2)
        case .metabolicAge: (startValue, endValue) = (39, 34)
        case .estimatedOneRepMax: (startValue, endValue) = (52.0, 61.4)
        }
        var out: [(Date, Double)] = []
        let cal = Calendar.current
        // One reading roughly every 3 days.
        for step in stride(from: days, through: 0, by: -3) {
            guard let day = cal.date(byAdding: .day, value: -step, to: Date()) else { continue }
            let progress = 1.0 - (Double(step) / Double(days))       // 0 → 1
            let eased = startValue + (endValue - startValue) * progress
            let noise = Double.random(in: -0.4...0.4)
            let value = metric.fractionDigits == 0 ? (eased + noise).rounded() : eased + noise
            out.append((day, value))
        }
        return out
    }
}
