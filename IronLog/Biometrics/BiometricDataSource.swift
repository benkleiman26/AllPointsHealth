import Foundation

/// A snapshot of body-composition metrics as read from a wearable/scale.
/// All fields optional because any given source (or weigh-in) may omit some.
struct BodyComposition: Equatable {
    var bodyFatPercentage: Double?
    var visceralFatIndex: Double?
    var skeletalMuscleMass: Double?
    var bodyWaterPercentage: Double?
    var metabolicAge: Double?

    /// Maps present fields to `MetricType` values for persistence.
    var asMetricValues: [(MetricType, Double)] {
        var out: [(MetricType, Double)] = []
        if let v = bodyFatPercentage { out.append((.bodyFatPercentage, v)) }
        if let v = visceralFatIndex { out.append((.visceralFatIndex, v)) }
        if let v = skeletalMuscleMass { out.append((.skeletalMuscleMass, v)) }
        if let v = bodyWaterPercentage { out.append((.bodyWaterPercentage, v)) }
        if let v = metabolicAge { out.append((.metabolicAge, v)) }
        return out
    }
}

/// A single cardio session imported from a wearable (Garmin → HealthKit).
struct CardioSession: Equatable, Identifiable {
    var id: UUID = UUID()
    var date: Date
    var activityType: String
    var durationMinutes: Double
    var activeCalories: Double?
    var averageHeartRate: Double?
}

/// The only interface the app uses to read wearable/scale data.
///
/// Isolating this behind a protocol is deliberate: the whole app is built and
/// tested against `MockBiometricDataSource` under a free Apple ID, then swapped
/// for a `HealthKitDataSource` once a paid Developer account is active — without
/// touching any UI or persistence code. (Spec §2.)
protocol BiometricDataSource {
    func getBodyWeight() async -> Double?
    func getBodyComposition() async -> BodyComposition?
    func getCardioSessions(since: Date) async -> [CardioSession]
}
