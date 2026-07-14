import SwiftUI

/// Simple add sheet for a new limitation or equipment item (CLAUDE.md §3.6
/// "Add Limitation"). Name + optional detail; creates a local Core Data row.
struct AddItemSheet: View {
    enum Target: Identifiable {
        case equipment, limitation
        var id: String { self == .equipment ? "equipment" : "limitation" }
        var title: String { self == .equipment ? "Add Equipment" : "Add Limitation" }
        var namePrompt: String { self == .equipment ? "e.g. Kettlebells" : "e.g. Left Wrist — Curls" }
        var detailPrompt: String { self == .equipment ? "e.g. 20–40 lb" : "e.g. Capped at 15 lb" }
    }

    @Environment(\.dismiss) private var dismiss
    let target: Target
    let onAdd: (_ name: String, _ detail: String) -> Void

    @State private var name = ""
    @State private var detail = ""

    private var canAdd: Bool { !name.trimmingCharacters(in: .whitespaces).isEmpty }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Capsule().fill(Theme.stroke).frame(width: 40, height: 5)
                .frame(maxWidth: .infinity).padding(.top, 10)

            Text(target.title).font(.headline).foregroundStyle(Theme.textPrimary)

            field("Name", text: $name, prompt: target.namePrompt)
            field("Detail", text: $detail, prompt: target.detailPrompt)

            Button {
                onAdd(name.trimmingCharacters(in: .whitespaces), detail.trimmingCharacters(in: .whitespaces))
                dismiss()
            } label: {
                Text("Add").font(.headline).frame(maxWidth: .infinity).padding(.vertical, 14)
                    .background(canAdd ? Theme.accent : Theme.surfaceRaised, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .foregroundStyle(canAdd ? Color.black : Theme.textFaint)
            }
            .disabled(!canAdd)
        }
        .padding(Theme.pagePadding)
    }

    private func field(_ label: String, text: Binding<String>, prompt: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(label).ironCaption()
            TextField("", text: text, prompt: Text(prompt).foregroundColor(Theme.textFaint))
                .foregroundStyle(Theme.textPrimary).padding(12)
                .background(Theme.surfaceRaised, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
        }
    }
}
