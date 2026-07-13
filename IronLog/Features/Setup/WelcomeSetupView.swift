import SwiftUI
import CoreData

/// First-time setup, shown once before anything else when `hasCompletedSetup`
/// is false (CLAUDE.md §3.1). Collects Name, Date of Birth, Username, Location,
/// saves a `UserProfile`, and flips the flag via the `onComplete` callback.
///
/// No password / email / account of any kind — this is a local single-user app.
struct WelcomeSetupView: View {
    @Environment(\.managedObjectContext) private var context

    @State private var name = ""
    @State private var username = ""
    @State private var location = ""
    @State private var dateOfBirth = Calendar.current.date(byAdding: .year, value: -30, to: Date()) ?? Date()

    /// Called after the profile is saved; RootView sets the @AppStorage flag.
    let onComplete: () -> Void

    private var canContinue: Bool {
        !name.trimmingCharacters(in: .whitespaces).isEmpty &&
        !username.trimmingCharacters(in: .whitespaces).isEmpty
    }

    var body: some View {
        ZStack {
            Theme.background.ignoresSafeArea()

            ScrollView {
                VStack(alignment: .leading, spacing: 28) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("IRON LOG")
                            .font(.ironLabel(14)).tracking(3).foregroundStyle(Theme.accent)
                        Text("Let's set up your log")
                            .font(.ironHeading()).foregroundStyle(Theme.textPrimary)
                        Text("A few details to get started. This stays on your device.")
                            .font(.subheadline).foregroundStyle(Theme.textSecondary)
                    }

                    VStack(spacing: 16) {
                        field("Name", text: $name, prompt: "Your name")
                        field("Username", text: $username, prompt: "A handle for yourself")
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Date of Birth").ironCaption()
                            DatePicker("", selection: $dateOfBirth, in: ...Date(), displayedComponents: .date)
                                .labelsHidden()
                                .datePickerStyle(.compact)
                                .tint(Theme.accent)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        field("Location", text: $location, prompt: "City, region")
                    }

                    Button(action: save) {
                        Text("Get Started  →")
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 16)
                            .background(canContinue ? Theme.accent : Theme.surfaceRaised,
                                        in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                            .foregroundStyle(canContinue ? Color.black : Theme.textFaint)
                    }
                    .disabled(!canContinue)
                }
                .padding(Theme.pagePadding)
            }
        }
        .preferredColorScheme(.dark)
    }

    private func field(_ label: String, text: Binding<String>, prompt: String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(label).ironCaption()
            TextField("", text: text, prompt: Text(prompt).foregroundColor(Theme.textFaint))
                .textInputAutocapitalization(label == "Username" ? .never : .words)
                .autocorrectionDisabled(label == "Username")
                .foregroundStyle(Theme.textPrimary)
                .padding(14)
                .background(Theme.surface, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(Theme.stroke))
        }
    }

    private func save() {
        let profile = UserProfile.current(in: context) ?? UserProfile(context: context)
        if profile.id == nil { profile.id = UUID() }
        profile.name = name.trimmingCharacters(in: .whitespaces)
        profile.username = username.trimmingCharacters(in: .whitespaces)
        profile.location = location.trimmingCharacters(in: .whitespaces)
        profile.dateOfBirth = dateOfBirth
        try? context.save()
        onComplete()
    }
}
