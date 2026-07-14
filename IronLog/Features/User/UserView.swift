import SwiftUI
import CoreData

/// User screen (CLAUDE.md §3.8): the profile fields collected during Welcome
/// Setup, editable one-at-a-time via the same row + pencil pattern as
/// Biometrics. No email, password, or account of any kind — this is a local
/// single-user app.
struct UserView: View {
    @Environment(\.managedObjectContext) private var context

    enum Field: String, Identifiable {
        case name, username, dateOfBirth, location
        var id: String { rawValue }

        var label: String {
            switch self {
            case .name: return "Name"
            case .username: return "Username"
            case .dateOfBirth: return "Date of Birth"
            case .location: return "Location"
            }
        }
    }

    @State private var name = ""
    @State private var username = ""
    @State private var location = ""
    @State private var dateOfBirth: Date?

    @State private var editingField: Field?

    private var defaultDOB: Date { Calendar.current.date(byAdding: .year, value: -30, to: Date()) ?? Date() }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                fieldsCard
                Text("Your name is used for the greeting on the App Home screen.")
                    .font(.caption2).foregroundStyle(Theme.textFaint)
            }
            .padding(Theme.pagePadding)
        }
        .background(Theme.background.ignoresSafeArea())
        .navigationTitle("User")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(Theme.background, for: .navigationBar)
        .tint(Theme.accent)
        .onAppear(perform: reload)
        .sheet(item: $editingField) { field in
            EditProfileSheet(field: field, initialText: initialText(for: field), initialDate: dateOfBirth ?? defaultDOB,
                              onSaveText: { apply(field, text: $0) },
                              onSaveDate: { apply(field, date: $0) })
                .presentationDetents([.height(field == .dateOfBirth ? 340 : 280)])
                .presentationBackground(Theme.surface)
        }
    }

    // MARK: Rows

    private var fieldsCard: some View {
        VStack(spacing: 0) {
            row(.name, value: name)
            Divider().overlay(Theme.stroke)
            row(.username, value: username)
            Divider().overlay(Theme.stroke)
            row(.dateOfBirth, value: dateOfBirth.map { $0.formatted(.dateTime.month().day().year()) } ?? "—")
            Divider().overlay(Theme.stroke)
            row(.location, value: location)
        }
        .ironCard()
    }

    private func row(_ field: Field, value: String) -> some View {
        HStack(spacing: 12) {
            Text(field.label).font(.subheadline.weight(.medium)).foregroundStyle(Theme.textPrimary)
            Spacer(minLength: 8)
            Text(value.isEmpty ? "—" : value)
                .font(.subheadline.weight(.semibold)).foregroundStyle(Theme.textSecondary)
            Button {
                editingField = field
            } label: {
                Image(systemName: "square.and.pencil")
                    .font(.subheadline)
                    .foregroundStyle(Theme.accent)
            }
            .buttonStyle(.plain)
        }
        .padding(.vertical, 12)
    }

    // MARK: Data

    private func initialText(for field: Field) -> String {
        switch field {
        case .name: return name
        case .username: return username
        case .location: return location
        case .dateOfBirth: return ""
        }
    }

    private func apply(_ field: Field, text value: String) {
        let profile = UserProfile.current(in: context) ?? UserProfile(context: context)
        if profile.id == nil { profile.id = UUID() }
        switch field {
        case .name: profile.name = value
        case .username: profile.username = value
        case .location: profile.location = value
        case .dateOfBirth: break
        }
        save(); reload()
    }

    private func apply(_ field: Field, date value: Date) {
        let profile = UserProfile.current(in: context) ?? UserProfile(context: context)
        if profile.id == nil { profile.id = UUID() }
        profile.dateOfBirth = value
        save(); reload()
    }

    private func reload() {
        guard let profile = UserProfile.current(in: context) else { return }
        name = profile.name ?? ""
        username = profile.username ?? ""
        location = profile.location ?? ""
        dateOfBirth = profile.dateOfBirth
    }

    private func save() {
        guard context.hasChanges else { return }
        try? context.save()
    }
}

// MARK: - Edit sheet

private struct EditProfileSheet: View {
    @Environment(\.dismiss) private var dismiss
    let field: UserView.Field
    let onSaveText: (String) -> Void
    let onSaveDate: (Date) -> Void

    @State private var text: String
    @State private var date: Date

    init(field: UserView.Field, initialText: String, initialDate: Date,
         onSaveText: @escaping (String) -> Void, onSaveDate: @escaping (Date) -> Void) {
        self.field = field
        self.onSaveText = onSaveText
        self.onSaveDate = onSaveDate
        _text = State(initialValue: initialText)
        _date = State(initialValue: initialDate)
    }

    private var canSave: Bool {
        field == .dateOfBirth || !text.trimmingCharacters(in: .whitespaces).isEmpty
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Capsule().fill(Theme.stroke).frame(width: 40, height: 5)
                .frame(maxWidth: .infinity).padding(.top, 10)

            Text(field.label).font(.headline).foregroundStyle(Theme.textPrimary)

            if field == .dateOfBirth {
                DatePicker("", selection: $date, in: ...Date(), displayedComponents: .date)
                    .labelsHidden()
                    .datePickerStyle(.compact)
                    .tint(Theme.accent)
            } else {
                TextField("", text: $text, prompt: Text("Enter \(field.label.lowercased())").foregroundColor(Theme.textFaint))
                    .textInputAutocapitalization(field == .username ? .never : .words)
                    .autocorrectionDisabled(field == .username)
                    .foregroundStyle(Theme.textPrimary).padding(12)
                    .background(Theme.surfaceRaised, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            }

            Button {
                if field == .dateOfBirth {
                    onSaveDate(date)
                } else {
                    onSaveText(text.trimmingCharacters(in: .whitespaces))
                }
                dismiss()
            } label: {
                Text("Save").font(.headline).frame(maxWidth: .infinity).padding(.vertical, 14)
                    .background(canSave ? Theme.accent : Theme.surfaceRaised, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .foregroundStyle(canSave ? Color.black : Theme.textFaint)
            }
            .disabled(!canSave)
        }
        .padding(Theme.pagePadding)
    }
}
