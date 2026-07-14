import Foundation

/// The seven selectable training styles (CLAUDE.md §3.6). Raw values are
/// persisted in `TrainingCycle.trainingProgram` — **do not rename**.
/// Display names, descriptions, and preview days are verbatim from the mockup.
enum TrainingProgram: String, CaseIterable, Identifiable {
    case hypertrophy
    case toning
    case hiit
    case bodyWeight
    case muscularEndurance
    case explosiveSpeed
    case isometric

    var id: String { rawValue }

    static var displayOrder: [TrainingProgram] {
        [.hypertrophy, .toning, .hiit, .bodyWeight,
         .muscularEndurance, .explosiveSpeed, .isometric]
    }

    var displayName: String {
        switch self {
        case .hypertrophy: return "Hypertrophy (Build)"
        case .toning: return "Toning"
        case .hiit: return "HIIT Training"
        case .bodyWeight: return "Body Weight"
        case .muscularEndurance: return "Muscular Endurance"
        case .explosiveSpeed: return "Explosive Speed"
        case .isometric: return "Isometric Training"
        }
    }

    var blurb: String {
        switch self {
        case .hypertrophy: return "4 sets, 8–15 reps, moderate rest"
        case .toning: return "Lighter loads, higher reps, shorter rest between sets"
        case .hiit: return "Circuit-style supersets, minimal rest, cardio-strength blend"
        case .bodyWeight: return "No-equipment movements, ideal when traveling"
        case .muscularEndurance: return "Lighter loads, 15–25 reps, longer time-under-tension"
        case .explosiveSpeed: return "Power-focused, ballistic and plyometric movements"
        case .isometric: return "Static holds, joint-friendly — well suited to the shoulder limitation"
        }
    }

    /// Citation shown on the preview pane.
    var previewSource: String {
        switch self {
        case .hypertrophy: return "PureGym / ExRx.net"
        case .toning: return "Muscle & Strength"
        case .hiit: return "Muscle & Strength / Tom's Guide"
        case .bodyWeight: return "Muscle & Strength"
        case .muscularEndurance: return "PureGym"
        case .explosiveSpeed: return "Muscle & Strength / Strength and Conditioning Courses"
        case .isometric: return "PureGym"
        }
    }

    /// Sample day shown by the "Preview" button: (exercise, sets×reps).
    var previewSampleDay: [(exercise: String, setsReps: String)] {
        switch self {
        case .hypertrophy:
            return [("Flat DB Press", "4×8"), ("DB Fly", "4×12"), ("DB Pullover", "4×12"),
                    ("Overhead Triceps Ext.", "4×12"), ("Triceps Kickback", "4×15"), ("Plank", "1×45s")]
        case .toning:
            return [("DB Goblet Squat", "3×15"), ("DB Lateral Raise", "3×20"), ("DB Bicep Curl", "3×15"),
                    ("Bodyweight Glute Bridge", "3×20"), ("DB Row", "3×15")]
        case .hiit:
            return [("DB Thruster", "45s work"), ("Mountain Climbers", "45s work"), ("DB Renegade Row", "45s work"),
                    ("Jump Squat", "45s work"), ("Rest between exercises", "15s ×3–6 rounds")]
        case .bodyWeight:
            return [("Push-Up", "4×15"), ("Bodyweight Squat", "4×20"), ("Walking Lunge", "4×12/leg"),
                    ("Plank", "3×45s"), ("Glute Bridge", "3×20")]
        case .muscularEndurance:
            return [("DB Row", "3×20"), ("DB Shoulder Press", "3×20"), ("DB Romanian Deadlift", "3×25"),
                    ("Step-Up", "3×20/leg"), ("Bodyweight Squat", "3×25")]
        case .explosiveSpeed:
            return [("DB Squat Jump", "4×8"), ("DB Snatch", "4×6/side"), ("Explosive Push-Up", "4×8"),
                    ("Lateral Bound", "4×10/side")]
        case .isometric:
            return [("Wall Sit", "3×45s"), ("Plank", "3×60s"),
                    ("Isometric DB Front Raise Hold", "3×30s"), ("Glute Bridge Hold", "3×45s")]
        }
    }

    var repScheme: (sets: Int, lowerReps: Int, upperReps: Int) {
        switch self {
        case .hypertrophy: return (4, 8, 12)
        case .toning: return (3, 12, 15)
        case .hiit: return (4, 15, 20)
        case .bodyWeight: return (3, 10, 20)
        case .muscularEndurance: return (3, 15, 25)
        case .explosiveSpeed: return (5, 3, 5)
        case .isometric: return (3, 1, 1)
        }
    }
}
