import SwiftUI

/// The "Preview" pane for a training program: a sample day's exercises with
/// sets/reps and a source citation (CLAUDE.md §3.6).
struct ProgramPreviewSheet: View {
    @Environment(\.dismiss) private var dismiss
    let program: TrainingProgram

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Capsule().fill(Theme.stroke).frame(width: 40, height: 5)
                .frame(maxWidth: .infinity).padding(.top, 10)

            VStack(alignment: .leading, spacing: 3) {
                Text(program.displayName).font(.headline).foregroundStyle(Theme.textPrimary)
                Text("Sample day").ironCaption()
            }

            VStack(spacing: 0) {
                ForEach(Array(program.previewSampleDay.enumerated()), id: \.offset) { index, row in
                    HStack {
                        Text(row.exercise).font(.subheadline).foregroundStyle(Theme.textPrimary)
                        Spacer()
                        Text(row.setsReps).font(.caption.monospacedDigit()).foregroundStyle(Theme.accentSteel)
                    }
                    .padding(.vertical, 10)
                    if index < program.previewSampleDay.count - 1 { Divider().overlay(Theme.stroke) }
                }
            }
            .padding(.horizontal, 14)
            .background(Theme.surfaceRaised, in: RoundedRectangle(cornerRadius: 12, style: .continuous))

            Text("Source: \(program.previewSource)").font(.caption2).foregroundStyle(Theme.textFaint)

            Button("Close") { dismiss() }
                .font(.subheadline).foregroundStyle(Theme.textSecondary)
                .frame(maxWidth: .infinity).padding(.top, 2)
        }
        .padding(Theme.pagePadding)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
