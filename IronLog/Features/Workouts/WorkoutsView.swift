import SwiftUI
import CoreData

/// Workouts screen (CLAUDE.md §3.3): day-specific header, a minimized-by-default
/// focus card (expand/collapse chevron + always-visible "Begin Workout"), the
/// exercise list grouped by muscle group with an Ab Finisher section, and
/// label-only tiles for the other days of the split.
struct WorkoutsView: View {
    @Environment(\.managedObjectContext) private var context
    @State private var expanded = false

    private var today: WorkoutTemplate? { WorkoutTemplate.todaysBuilt(in: context) }
    private var upcoming: [WorkoutTemplate] {
        WorkoutTemplate.allSortedByDay(in: context).filter { $0.orderedPrescriptions.isEmpty }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                if let today {
                    header(today)
                    focusCard(today)
                }
                ForEach(upcoming, id: \.objectID) { dayTile($0) }
            }
            .padding(Theme.pagePadding)
        }
        .background(Theme.background.ignoresSafeArea())
        .navigationTitle("Workouts")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(Theme.background, for: .navigationBar)
        .tint(Theme.accent)
    }

    // MARK: Header

    private func header(_ t: WorkoutTemplate) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(t.eyebrow).ironCaption().foregroundStyle(Theme.accent)
            Text(t.dayLabel ?? "").font(.ironHeading()).foregroundStyle(Theme.textPrimary)
        }
    }

    // MARK: Focus card

    private func focusCard(_ t: WorkoutTemplate) -> some View {
        let total = t.workingPrescriptions.count + t.finisherPrescriptions.count
        return VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .top) {
                Text("\(total) movements · 4 per muscle group + ab finisher · ~68 min")
                    .font(.footnote).foregroundStyle(Theme.textSecondary)
                Spacer(minLength: 12)
                Button {
                    withAnimation(.easeInOut(duration: 0.2)) { expanded.toggle() }
                } label: {
                    Image(systemName: "chevron.down")
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(Theme.textSecondary)
                        .rotationEffect(.degrees(expanded ? 180 : 0))
                        .padding(8)
                        .background(Theme.surfaceRaised, in: Circle())
                }
                .accessibilityLabel(expanded ? "Collapse workout" : "Review workout")
            }

            NavigationLink(value: AppRoute.activeWorkout(resume: false)) {
                Text("Begin Workout  →")
                    .font(.headline).frame(maxWidth: .infinity).padding(.vertical, 14)
                    .background(Theme.accent, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .foregroundStyle(Color.black)
            }
            .buttonStyle(.plain)

            if expanded {
                VStack(alignment: .leading, spacing: 14) {
                    ForEach(Array(t.muscleGroupSections.enumerated()), id: \.offset) { _, section in
                        exerciseGroup(label: "\(section.group) · \(groupScheme(section.items))",
                                      items: section.items, color: Theme.textSecondary)
                    }
                    if !t.finisherPrescriptions.isEmpty {
                        exerciseGroup(label: "Ab Finisher · rotates daily",
                                      items: t.finisherPrescriptions, color: Theme.positive)
                    }
                }
                .padding(.top, 2)
            }
        }
        .ironCard()
    }

    private func exerciseGroup(label: String, items: [ExercisePrescription], color: Color) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(label).font(.ironLabel(12)).tracking(0.5).foregroundStyle(color)
            ForEach(items, id: \.objectID) { rx in
                HStack(spacing: 12) {
                    RoundedRectangle(cornerRadius: 7).fill(Theme.surfaceRaised).frame(width: 34, height: 34)
                        .overlay(Image(systemName: rx.isFinisher ? "timer" : "dumbbell.fill")
                            .font(.caption).foregroundStyle(Theme.accentSteel))
                    Text(rx.exerciseName).font(.subheadline.weight(.medium)).foregroundStyle(Theme.textPrimary)
                    Spacer(minLength: 8)
                    Text(rx.targetDisplay).font(.caption.monospacedDigit()).foregroundStyle(Theme.textSecondary)
                }
            }
        }
    }

    /// Group scheme label like "4×8–12" derived from the section's prescriptions.
    private func groupScheme(_ items: [ExercisePrescription]) -> String {
        let sets = items.map { Int($0.targetSets) }.max() ?? 0
        let reps = items.map { Int($0.targetReps) }
        let lo = reps.min() ?? 0, hi = reps.max() ?? 0
        return lo == hi ? "\(sets)×\(lo)" : "\(sets)×\(lo)–\(hi)"
    }

    // MARK: Upcoming day tiles (label-only)

    private func dayTile(_ t: WorkoutTemplate) -> some View {
        let weekday = Calendar.current.weekdaySymbols[max(0, Int(t.dayOfWeek) - 1) % 7]
        let isRest = (t.dayLabel ?? "").caseInsensitiveCompare("Rest") == .orderedSame
        return HStack {
            VStack(alignment: .leading, spacing: 3) {
                Text(weekday).ironCaption()
                Text(t.dayLabel ?? "").font(.headline)
                    .foregroundStyle(isRest ? Theme.textFaint : Theme.textPrimary)
            }
            Spacer()
            Image(systemName: "chevron.right").font(.subheadline).foregroundStyle(Theme.textFaint)
        }
        .ironCard()
        .opacity(isRest ? 0.7 : 1)
    }
}
