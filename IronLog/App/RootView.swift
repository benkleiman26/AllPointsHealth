import SwiftUI

/// Root of the app. On every launch it checks the `hasCompletedSetup` flag
/// (@AppStorage / UserDefaults, CLAUDE.md §3.1) and either shows first-time
/// setup or jumps straight to App Home. Also installs seed data once.
struct RootView: View {
    @AppStorage("hasCompletedSetup") private var hasCompletedSetup = false
    @Environment(\.managedObjectContext) private var context

    var body: some View {
        Group {
            if hasCompletedSetup {
                AppHomeView()
            } else {
                WelcomeSetupView { hasCompletedSetup = true }
            }
        }
        .onAppear { SeedData.installIfNeeded(in: context) }
    }
}
