import SwiftUI
import CoreData

/// Settings (CLAUDE.md §3.6): three collapsible accordion panes, only one open
/// at a time — Training Program, Equipment, Limitations. Changes are applied to
/// local Core Data immediately; the Claude proxy calls are fired best-effort and
/// no-op cleanly until the proxy URL is configured (offline-first).
struct SettingsView: View {
    @Environment(\.managedObjectContext) private var context

    enum Pane { case program, equipment, limitations }
    @State private var openPane: Pane? = .program

    @State private var selectedProgram: TrainingProgram = .hypertrophy

    @FetchRequest(sortDescriptors: [SortDescriptor(\EquipmentItem.orderIndex)])
    private var equipment: FetchedResults<EquipmentItem>

    @FetchRequest(sortDescriptors: [SortDescriptor(\UserLimitation.name)])
    private var limitations: FetchedResults<UserLimitation>

    @State private var previewProgram: TrainingProgram?
    @State private var addTarget: AddItemSheet.Target?
    @State private var toast: String?

    var body: some View {
        ScrollView {
            VStack(spacing: 12) {
                programPane
                equipmentPane
                limitationsPane
            }
            .padding(Theme.pagePadding)
        }
        .background(Theme.background.ignoresSafeArea())
        .navigationTitle("Settings")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(Theme.background, for: .navigationBar)
        .tint(Theme.accent)
        .overlay(alignment: .bottom) { toastBanner }
        .onAppear(perform: reload)
        .sheet(item: $previewProgram) { ProgramPreviewSheet(program: $0).presentationDetents([.medium]).presentationBackground(Theme.surface) }
        .sheet(item: $addTarget) { target in
            AddItemSheet(target: target) { name, detail in add(target, name: name, detail: detail) }
                .presentationDetents([.height(280)]).presentationBackground(Theme.surface)
        }
    }

    // MARK: Accordion shell

    private func pane<Content: View>(_ pane: Pane, icon: String, title: String, subtitle: String,
                                     @ViewBuilder content: () -> Content) -> some View {
        VStack(spacing: 0) {
            Button {
                withAnimation(.easeInOut(duration: 0.2)) { openPane = (openPane == pane) ? nil : pane }
            } label: {
                HStack(spacing: 12) {
                    Image(systemName: icon).font(.title3).foregroundStyle(Theme.accent).frame(width: 26)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(title).font(.headline).foregroundStyle(Theme.textPrimary)
                        Text(subtitle).font(.caption).foregroundStyle(Theme.textSecondary)
                    }
                    Spacer()
                    Image(systemName: "chevron.down").font(.subheadline.weight(.bold))
                        .foregroundStyle(Theme.textFaint)
                        .rotationEffect(.degrees(openPane == pane ? 180 : 0))
                }
                .padding(Theme.cardPadding)
            }
            .buttonStyle(.plain)

            if openPane == pane {
                VStack(spacing: 10) { content() }
                    .padding([.horizontal, .bottom], Theme.cardPadding)
            }
        }
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: Theme.cardRadius, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: Theme.cardRadius, style: .continuous).strokeBorder(Theme.stroke))
    }

    // MARK: Program pane

    private var programPane: some View {
        pane(.program, icon: "bolt.fill", title: "Training Program", subtitle: selectedProgram.displayName) {
            ForEach(TrainingProgram.displayOrder) { program in
                let isSelected = program == selectedProgram
                HStack(spacing: 12) {
                    Image(systemName: isSelected ? "largecircle.fill.circle" : "circle")
                        .foregroundStyle(isSelected ? Theme.accent : Theme.textFaint)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(program.displayName).font(.subheadline.weight(.semibold)).foregroundStyle(Theme.textPrimary)
                        Text(program.blurb + (isSelected ? " — current program" : ""))
                            .font(.caption).foregroundStyle(Theme.textSecondary)
                    }
                    Spacer(minLength: 6)
                    Button("Preview") { previewProgram = program }
                        .font(.caption.weight(.semibold)).foregroundStyle(Theme.accentSteel)
                        .padding(.horizontal, 10).padding(.vertical, 6)
                        .background(Theme.surfaceRaised, in: Capsule())
                        .buttonStyle(.plain)
                }
                .contentShape(Rectangle())
                .onTapGesture { selectProgram(program) }
                if program != TrainingProgram.displayOrder.last { Divider().overlay(Theme.stroke) }
            }
        }
    }

    // MARK: Equipment pane

    private var equipmentPane: some View {
        let count = equipment.filter { $0.isAvailable }.count
        return pane(.equipment, icon: "dumbbell.fill", title: "Equipment", subtitle: "\(count) of \(equipment.count) available") {
            ForEach(equipment, id: \.objectID) { item in
                toggleRow(name: item.name ?? "", detail: item.details ?? "", isOn: item.isAvailable) {
                    toggleEquipment(item)
                }
            }
            addButton("+ Add Equipment") { addTarget = .equipment }
        }
    }

    // MARK: Limitations pane

    private var limitationsPane: some View {
        let active = limitations.filter { $0.isActive }.count
        return pane(.limitations, icon: "exclamationmark.triangle.fill", title: "Limitations",
                    subtitle: "\(active) active restriction\(active == 1 ? "" : "s")") {
            ForEach(limitations, id: \.objectID) { limit in
                toggleRow(name: limit.name ?? "",
                          detail: "\(limit.limitationDescription ?? "") · \(limit.isActive ? "active" : "inactive")",
                          isOn: limit.isActive) {
                    toggleLimitation(limit)
                }
            }
            addButton("+ Add Limitation") { addTarget = .limitation }
        }
    }

    // MARK: Reusable rows

    private func toggleRow(name: String, detail: String, isOn: Bool, action: @escaping () -> Void) -> some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(name).font(.subheadline.weight(.medium)).foregroundStyle(Theme.textPrimary)
                Text(detail).font(.caption).foregroundStyle(Theme.textSecondary)
            }
            Spacer(minLength: 8)
            Toggle("", isOn: Binding(get: { isOn }, set: { _ in action() })).labelsHidden().tint(Theme.accent)
        }
    }

    private func addButton(_ title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title).font(.subheadline.weight(.semibold)).foregroundStyle(Theme.accent)
                .frame(maxWidth: .infinity).padding(.vertical, 12)
                .background(RoundedRectangle(cornerRadius: 10, style: .continuous).strokeBorder(Theme.stroke))
        }
        .buttonStyle(.plain)
    }

    // MARK: Toast

    private var toastBanner: some View {
        Group {
            if let toast {
                Text(toast)
                    .font(.footnote).foregroundStyle(Theme.textPrimary)
                    .padding(.horizontal, 16).padding(.vertical, 12)
                    .background(Theme.surfaceRaised, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(Theme.accent.opacity(0.4)))
                    .padding(.horizontal, Theme.pagePadding).padding(.bottom, 24)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .animation(.spring(duration: 0.3), value: toast)
    }

    private func showToast(_ message: String) {
        toast = message
        Task {
            try? await Task.sleep(for: .seconds(3.5))
            if toast == message { toast = nil }
        }
    }

    // MARK: Actions

    private func selectProgram(_ program: TrainingProgram) {
        selectedProgram = program
        let cycle = TrainingCycle.active(in: context) ?? TrainingCycle(context: context)
        if cycle.id == nil { cycle.id = UUID(); cycle.isActive = true; cycle.startDate = Date() }
        cycle.trainingProgram = program.rawValue
        save()
        showToast("Rebuilding plan for \(program.displayName)…")
        fireProxy { try await ClaudeProxyClient.shared.regeneratePlan(prompt: program.displayName, system: Self.planSystem) }
    }

    private func toggleEquipment(_ item: EquipmentItem) {
        item.isAvailable.toggle()
        save()
        if item.isAvailable, let unlock = EquipmentCatalog.unlock(for: item.name ?? "") {
            showToast("Added \(unlock.exercise) — \(unlock.rationale)")
            fireProxy { try await ClaudeProxyClient.shared.incorporateEquipment(prompt: item.name ?? "", system: Self.planSystem) }
        }
    }

    private func toggleLimitation(_ limit: UserLimitation) {
        limit.isActive.toggle()
        limit.dateCleared = limit.isActive ? nil : Date()
        save()
        if limit.isActive {
            showToast("Swapping in an alternative for \(limit.name ?? "this limitation")…")
            fireProxy { try await ClaudeProxyClient.shared.swapForLimitation(prompt: limit.name ?? "", system: Self.planSystem) }
        }
    }

    private func add(_ target: AddItemSheet.Target, name: String, detail: String) {
        switch target {
        case .equipment:
            let e = EquipmentItem(context: context)
            e.id = UUID(); e.name = name; e.details = detail.isEmpty ? "Available" : detail
            e.isAvailable = true; e.orderIndex = Int16(equipment.count)
        case .limitation:
            let l = UserLimitation(context: context)
            l.id = UUID(); l.name = name; l.limitationDescription = detail; l.isActive = true
        }
        save()
    }

    // MARK: Plumbing

    private static let planSystem = "You are Iron Log's programming engine. Rebuild the user's dumbbell-based training plan given their equipment, limitations, program style, and recent performance. Respect the right-shoulder overhead-press cap. Return JSON matching the app's workoutPlan schema."

    /// Fires a proxy call best-effort; a missing/unconfigured proxy is a no-op.
    private func fireProxy(_ call: @escaping () async throws -> String) {
        Task { _ = try? await call() }
    }

    private func reload() {
        // Equipment & limitations come from @FetchRequest (present at first draw,
        // auto-refresh on save). Only the selected program is loaded here.
        if let raw = TrainingCycle.active(in: context)?.trainingProgram,
           let program = TrainingProgram(rawValue: raw) {
            selectedProgram = program
        }
    }

    private func save() {
        guard context.hasChanges else { return }
        try? context.save()
    }
}
