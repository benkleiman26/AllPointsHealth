import Foundation

/// Destinations reachable from App Home. Real screens are attached in later
/// phases; until then they route to `ComingSoonView`.
enum AppRoute: Hashable {
    case workouts
    /// `resume: true` restores an in-progress workout (cold-launch); `false`
    /// starts the day fresh at set 1 (the "Begin Workout" button).
    case activeWorkout(resume: Bool)
    case dashboard
    case biometrics
    case settings
    case user

    var title: String {
        switch self {
        case .workouts: return "Workouts"
        case .activeWorkout: return "Active Workout"
        case .dashboard: return "Dashboard"
        case .biometrics: return "Biometrics"
        case .settings: return "Settings"
        case .user: return "User"
        }
    }
}
