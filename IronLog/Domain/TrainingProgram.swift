import Foundation

/// The seven selectable training styles (CLAUDE.md §3.6 / §4).
/// Raw values are persisted in `TrainingCycle.trainingProgram` — **do not rename**.
///
/// NOTE: `displayName` labels are spec-exact. The `blurb` one-liners are sensible
/// placeholders — swap them for the exact copy in the mockup's Settings preview
/// when that file is available (low-risk, string-only change).
enum TrainingProgram: String, CaseIterable, Identifiable {
    case hypertrophy
    case toning
    case hiit
    case bodyWeight
    case muscularEndurance
    case explosiveSpeed
    case isometric

    var id: String { rawValue }

    /// Order shown in the Settings "Training Program" accordion.
    static var displayOrder: [TrainingProgram] {
        [.hypertrophy, .toning, .hiit, .bodyWeight,
         .muscularEndurance, .explosiveSpeed, .isometric]
    }

    var displayName: String {
        switch self {
        case .hypertrophy: return "Hypertrophy / Build"
        case .toning: return "Toning"
        case .hiit: return "HIIT Training"
        case .bodyWeight: return "Body Weight"
        case .muscularEndurance: return "Muscular Endurance"
        case .explosiveSpeed: return "Explosive Speed"
        case .isometric: return "Isometric Training"
        }
    }

    /// One-line description shown under each style. (Placeholder copy — see NOTE.)
    var blurb: String {
        switch self {
        case .hypertrophy: return "Moderate loads, 8–12 reps to failure — maximize muscle growth."
        case .toning: return "Lighter loads, higher reps for definition without heavy bulk."
        case .hiit: return "Short, intense circuits — conditioning plus lean-muscle retention."
        case .bodyWeight: return "Equipment-free calisthenics scaled to your ability."
        case .muscularEndurance: return "High-rep, low-rest sets to build stamina under load."
        case .explosiveSpeed: return "Fast, powerful reps for rate-of-force and athleticism."
        case .isometric: return "Static holds and time-under-tension for joint-friendly strength."
        }
    }

    /// Typical prescription summary used when generating/regenerating plans.
    var repScheme: (sets: Int, lowerReps: Int, upperReps: Int) {
        switch self {
        case .hypertrophy: return (4, 8, 12)
        case .toning: return (3, 12, 15)
        case .hiit: return (4, 15, 20)
        case .bodyWeight: return (3, 10, 20)
        case .muscularEndurance: return (3, 15, 25)
        case .explosiveSpeed: return (5, 3, 5)
        case .isometric: return (3, 1, 1)   // reps == holds; duration handled separately
        }
    }
}
