import SwiftUI
import CoreData

/// Biometrics screen (CLAUDE.md §3.7): one row per tracked metric showing the
/// latest logged value, with a "history" button and a pencil edit control.
/// `BiometricEntry` is append-only, so editing never overwrites a row — it
/// inserts a new dated entry, which is exactly how the previous value ends up
/// preserved in history while the display always shows the latest. A "+ Log
/// Today's Weigh-In" button offers the same manual path across all metrics at
/// once, parallel to the (future) HealthKit sync.
struct BiometricsView: View {
    @Environment(\.managedObjectContext) private var context

    @State private var latest: [MetricType: BiometricEntry] = [:]
    @State private var editingMetric: MetricType?
    @State private var historyMetric: MetricType?
    @State private var showWeighIn = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                metricsCard
                weighInButton
            }
            .padding(Theme.pagePadding)
        }
        .background(Theme.background.ignoresSafeArea())
        .navigationTitle("Biometrics")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(Theme.background, for: .navigationBar)
        .tint(Theme.accent)
        .onAppear(perform: reload)
        .sheet(item: $editingMetric) { metric in
            EditBiometricSheet(metric: metric, currentValue: latest[metric]?.value) { value in
                logEntry(metric: metric, value: value)
                save(); reload()
            }
            .presentationDetents([.height(300)]).presentationBackground(Theme.surface)
        }
        .sheet(item: $historyMetric) { metric in
            BiometricHistorySheet(metric: metric,
                                   entries: Array(BiometricEntry.history(metric, in: context).reversed()))
                .presentationDetents([.medium, .large]).presentationBackground(Theme.surface)
        }
        .sheet(isPresented: $showWeighIn) {
            WeighInSheet(initialValues: latest.mapValues(\.value)) { changed in
                for (metric, value) in changed { logEntry(metric: metric, value: value) }
                save(); reload()
            }
            .presentationDetents([.large]).presentationBackground(Theme.surface)
        }
    }

    // MARK: Rows

    private var metricsCard: some View {
        VStack(spacing: 0) {
            ForEach(MetricType.biometricOrder) { metric in
                bioRow(metric)
                if metric != MetricType.biometricOrder.last {
                    Divider().overlay(Theme.stroke)
                }
            }
        }
        .ironCard()
    }

    private func bioRow(_ metric: MetricType) -> some View {
        HStack(spacing: 12) {
            Text(metric.displayName)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(Theme.textPrimary)
            Spacer(minLength: 8)
            Text(latest[metric].map { metric.formatted($0.value) } ?? "—")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Theme.textSecondary)
            Button("history") { historyMetric = metric }
                .font(.caption.weight(.semibold))
                .foregroundStyle(Theme.accentSteel)
                .buttonStyle(.plain)
            Button {
                editingMetric = metric
            } label: {
                Image(systemName: "square.and.pencil")
                    .font(.subheadline)
                    .foregroundStyle(Theme.accent)
            }
            .buttonStyle(.plain)
        }
        .padding(.vertical, 12)
    }

    private var weighInButton: some View {
        Button("+ Log Today's Weigh-In") { showWeighIn = true }
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(Color.black)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(Theme.accent, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
    }

    // MARK: Data

    private func logEntry(metric: MetricType, value: Double, date: Date = Date()) {
        let entry = BiometricEntry(context: context)
        entry.id = UUID()
        entry.metricType = metric.rawValue
        entry.value = value
        entry.date = date
    }

    private func reload() {
        var map: [MetricType: BiometricEntry] = [:]
        for metric in MetricType.biometricOrder {
            if let entry = BiometricEntry.latest(metric, in: context) {
                map[metric] = entry
            }
        }
        latest = map
    }

    private func save() {
        guard context.hasChanges else { return }
        try? context.save()
    }
}

// MARK: - Edit sheet

/// Numeric entry for a single metric. Saving always inserts a new
/// `BiometricEntry` rather than mutating an existing one.
private struct EditBiometricSheet: View {
    @Environment(\.dismiss) private var dismiss
    let metric: MetricType
    let currentValue: Double?
    let onSave: (Double) -> Void

    @State private var text: String

    init(metric: MetricType, currentValue: Double?, onSave: @escaping (Double) -> Void) {
        self.metric = metric
        self.currentValue = currentValue
        self.onSave = onSave
        _text = State(initialValue: currentValue.map { String(format: "%.\(metric.fractionDigits)f", $0) } ?? "")
    }

    private var parsedValue: Double? { Double(text) }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Capsule().fill(Theme.stroke).frame(width: 40, height: 5)
                .frame(maxWidth: .infinity).padding(.top, 10)

            Text(metric.displayName).font(.headline).foregroundStyle(Theme.textPrimary)
            Text("Current: \(currentValue.map(metric.formatted) ?? "—")")
                .font(.caption).foregroundStyle(Theme.textSecondary)

            TextField("", text: $text, prompt: Text("Value").foregroundColor(Theme.textFaint))
                .keyboardType(.decimalPad)
                .foregroundStyle(Theme.textPrimary).padding(12)
                .background(Theme.surfaceRaised, in: RoundedRectangle(cornerRadius: 10, style: .continuous))

            Button {
                if let value = parsedValue {
                    onSave(value)
                    dismiss()
                }
            } label: {
                Text("Save — Adds to History")
                    .font(.headline).frame(maxWidth: .infinity).padding(.vertical, 14)
                    .background(parsedValue != nil ? Theme.accent : Theme.surfaceRaised,
                                in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .foregroundStyle(parsedValue != nil ? Color.black : Theme.textFaint)
            }
            .disabled(parsedValue == nil)
        }
        .padding(Theme.pagePadding)
    }
}

// MARK: - History sheet

private struct BiometricHistorySheet: View {
    let metric: MetricType
    let entries: [BiometricEntry]

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Capsule().fill(Theme.stroke).frame(width: 40, height: 5)
                .frame(maxWidth: .infinity).padding(.top, 10)

            Text("\(metric.displayName) History").font(.headline).foregroundStyle(Theme.textPrimary)

            if entries.isEmpty {
                Text("No entries yet.").font(.subheadline).foregroundStyle(Theme.textFaint)
                Spacer()
            } else {
                ScrollView {
                    VStack(spacing: 0) {
                        ForEach(entries, id: \.objectID) { entry in
                            HStack {
                                Text(metric.formatted(entry.value))
                                    .font(.subheadline.weight(.semibold)).foregroundStyle(Theme.textPrimary)
                                Spacer()
                                Text(entry.date?.formatted(.dateTime.month().day().year()) ?? "—")
                                    .font(.caption).foregroundStyle(Theme.textSecondary)
                            }
                            .padding(.vertical, 10)
                            if entry.objectID != entries.last?.objectID {
                                Divider().overlay(Theme.stroke)
                            }
                        }
                    }
                }
            }
        }
        .padding(Theme.pagePadding)
    }
}

// MARK: - Weigh-in sheet

/// One field per tracked metric, prefilled with the latest value. Only fields
/// the user actually changed (or filled in for the first time) get logged.
private struct WeighInSheet: View {
    @Environment(\.dismiss) private var dismiss
    let initialValues: [MetricType: Double]
    let onSave: (_ changed: [(MetricType, Double)]) -> Void

    @State private var text: [MetricType: String]

    init(initialValues: [MetricType: Double], onSave: @escaping (_ changed: [(MetricType, Double)]) -> Void) {
        self.initialValues = initialValues
        self.onSave = onSave
        var seed: [MetricType: String] = [:]
        for metric in MetricType.biometricOrder {
            seed[metric] = initialValues[metric].map { String(format: "%.\(metric.fractionDigits)f", $0) } ?? ""
        }
        _text = State(initialValue: seed)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Capsule().fill(Theme.stroke).frame(width: 40, height: 5)
                .frame(maxWidth: .infinity).padding(.top, 10)

            Text("Log Today's Weigh-In").font(.headline).foregroundStyle(Theme.textPrimary)
            Text("Prefilled with your latest values — edit any that changed.")
                .font(.caption).foregroundStyle(Theme.textSecondary)

            ScrollView {
                VStack(spacing: 14) {
                    ForEach(MetricType.biometricOrder) { metric in
                        field(metric)
                    }
                }
            }

            Button(action: saveChanged) {
                Text("Save").font(.headline).frame(maxWidth: .infinity).padding(.vertical, 14)
                    .background(Theme.accent, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .foregroundStyle(Color.black)
            }
        }
        .padding(Theme.pagePadding)
    }

    private func field(_ metric: MetricType) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(metric.displayName).ironCaption()
            TextField("", text: Binding(get: { text[metric] ?? "" }, set: { text[metric] = $0 }),
                       prompt: Text(metric.unit.isEmpty ? "Value" : "Value (\(metric.unit))").foregroundColor(Theme.textFaint))
                .keyboardType(.decimalPad)
                .foregroundStyle(Theme.textPrimary).padding(12)
                .background(Theme.surfaceRaised, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
        }
    }

    private func saveChanged() {
        var changed: [(MetricType, Double)] = []
        for metric in MetricType.biometricOrder {
            guard let raw = text[metric], let value = Double(raw) else { continue }
            if value != initialValues[metric] { changed.append((metric, value)) }
        }
        onSave(changed)
        dismiss()
    }
}
