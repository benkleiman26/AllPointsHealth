import SwiftUI

/// Temporary destination for App Home routes whose real screens land in later
/// phases. Keeps the app fully navigable (and testable) in the meantime.
struct ComingSoonView: View {
    let route: AppRoute

    var body: some View {
        ZStack {
            Theme.background.ignoresSafeArea()
            VStack(spacing: 10) {
                Text(route.title.uppercased())
                    .font(.ironLabel(13)).tracking(2).foregroundStyle(Theme.accent)
                Text("Coming in a later phase")
                    .font(.subheadline).foregroundStyle(Theme.textSecondary)
            }
        }
        .navigationTitle(route.title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(Theme.background, for: .navigationBar)
    }
}
