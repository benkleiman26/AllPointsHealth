import Foundation

/// The biometric metrics Iron Log tracks. Raw values are persisted in
/// `BiometricEntry.metricType`, so **do not rename existing cases** without a
/// data migration.
enum MetricType: String, CaseIterable, Identifiable {
    case bodyWeight
    case bodyFatPercentage
    case visceralFatIndex
    case skeletalMuscleMass
    case bodyWaterPercentage
    case metabolicAge
    case estimatedOneRepMax

    var id: String { rawValue }

    /// Order the Biometrics screen presents metrics in.
    static var biometricOrder: [MetricType] {
        [.bodyWeight, .bodyFatPercentage, .visceralFatIndex,
         .skeletalMuscleMass, .bodyWaterPercentage, .metabolicAge]
    }

    var displayName: String {
        switch self {
        case .bodyWeight: return "Body Weight"
        case .bodyFatPercentage: return "Body Fat %"
        case .visceralFatIndex: return "Visceral Fat Index"
        case .skeletalMuscleMass: return "Skeletal Muscle Mass"
        case .bodyWaterPercentage: return "Body Water %"
        case .metabolicAge: return "Metabolic Age"
        case .estimatedOneRepMax: return "Est. 1RM"
        }
    }

    /// Short unit label, e.g. "lb", "%", "yrs". Empty for unitless indices.
    var unit: String {
        switch self {
        case .bodyWeight, .skeletalMuscleMass, .estimatedOneRepMax: return "lb"
        case .bodyFatPercentage, .bodyWaterPercentage: return "%"
        case .visceralFatIndex: return ""
        case .metabolicAge: return "yrs"
        }
    }

    /// How many decimal places to show when displaying a value.
    var fractionDigits: Int {
        switch self {
        case .visceralFatIndex, .metabolicAge: return 0
        default: return 1
        }
    }

    func formatted(_ value: Double) -> String {
        let number = String(format: "%.\(fractionDigits)f", value)
        return unit.isEmpty ? number : "\(number) \(unit)"
    }
}
