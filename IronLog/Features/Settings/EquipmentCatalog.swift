import Foundation

/// The example movements each piece of equipment unlocks, plus the rationale
/// shown in the toast — transcribed from the mockup's `equipmentToggles`
/// (CLAUDE.md §3.6). In the real app these come back from Claude; here they seed
/// the confirmation toast so the interaction reads correctly offline.
enum EquipmentCatalog {
    static func unlock(for name: String) -> (exercise: String, rationale: String)? {
        switch name {
        case "Barbells & Plates":
            return ("Barbell Bench Press",
                    "Allows heavier absolute loads than dumbbells — drives greater strength/power adaptation over time")
        case "Cable Machine":
            return ("Cable Fly",
                    "Constant tension through the full range of motion increases time-under-tension — enhances hypertrophy vs. dumbbells alone")
        case "Full Gym Access":
            return ("Machine Chest Press",
                    "Guided machine path lets you safely push closer to failure without a spotter")
        default:
            return nil   // Pull-Up Bar / Kettlebells had no unlock wired in the mockup
        }
    }
}
