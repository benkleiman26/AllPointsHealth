import SwiftUI

@main
struct IronLogApp: App {
    let persistenceController = PersistenceController.shared

    var body: some Scene {
        WindowGroup {
            // Placeholder root — replaced in Phase 2 by the first-time-setup /
            // App Home routing keyed on the `hasCompletedSetup` @AppStorage flag.
            RootPlaceholderView()
                .environment(\.managedObjectContext, persistenceController.container.viewContext)
        }
    }
}

/// Temporary launch screen so the app builds and runs while the real screens are
/// built out. Confirms the Core Data stack loads. Remove in Phase 2.
struct RootPlaceholderView: View {
    var body: some View {
        VStack(spacing: 12) {
            Text("IRON LOG")
                .font(.system(.largeTitle, design: .rounded).weight(.heavy))
                .tracking(2)
            Text("Scaffold ready — screens land in Phases 2–8.")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(white: 0.1).ignoresSafeArea())
        .foregroundStyle(.white)
    }
}
