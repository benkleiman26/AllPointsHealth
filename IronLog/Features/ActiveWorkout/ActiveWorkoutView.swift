import SwiftUI
import CoreData

/// Active Workout (CLAUDE.md §3.4): single-exercise focus with a segmented
/// per-exercise progress bar, one-tap Approve, an adjust bottom-sheet, the 60s
/// rest overlay, and a demo pane that links out to the exercise's source.
struct ActiveWorkoutView: View {
    @Environment(\.managedObjectContext) private var context
    @Environment(\.dismiss) private var dismiss

    /// `true` only when reached via cold-launch resume; `false` from Begin Workout.
    let resume: Bool

    @State private var session: WorkoutSession?
    @State private var showAdjust = false
    @State private var showDemo = false

    var body: some View {
        ZStack {
            Theme.background.ignoresSafeArea()

            if let session {
                if session.isComplete && !session.isResting {
                    completion
                } else if let rx = session.currentRx {
                    content(session, rx)
                }
                if session.isResting {
                    RestOverlay(session: session)
                        .transition(.opacity)
                }
            } else {
                ProgressView().tint(Theme.accent)
            }
        }
        .navigationTitle("").navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(Theme.background, for: .navigationBar)
        .onAppear(perform: startIfNeeded)
        .sheet(isPresented: $showAdjust) {
            if let session, let rx = session.currentRx {
                AdjustSetSheet(session: session, rx: rx)
                    .presentationDetents([.medium])
                    .presentationBackground(Theme.surface)
            }
        }
        .sheet(isPresented: $showDemo) {
            if let rx = session?.currentRx {
                DemoSheet(rx: rx)
                    .presentationDetents([.medium])
                    .presentationBackground(Theme.surface)
            }
        }
    }

    private func startIfNeeded() {
        guard session == nil, let template = WorkoutTemplate.todaysBuilt(in: context) else { return }
        session = WorkoutSession(context: context, template: template, resuming: resume)
    }

    // MARK: Main content

    private func content(_ session: WorkoutSession, _ rx: ExercisePrescription) -> some View {
        VStack(spacing: 0) {
            topBar(session)
            Spacer()
            focus(session, rx)
            Spacer()
            actions(session)
        }
        .padding(.horizontal, Theme.pagePadding)
        .padding(.bottom, 24)
    }

    private func topBar(_ session: WorkoutSession) -> some View {
        VStack(spacing: 10) {
            Text("Set \(session.currentSetIndex + 1) of \(session.totalSets)")
                .ironCaption().foregroundStyle(Theme.textSecondary)
            HStack(spacing: 6) {
                ForEach(0..<max(session.totalSets, 1), id: \.self) { i in
                    Capsule()
                        .fill(segColor(i, current: session.currentSetIndex))
                        .frame(height: 5)
                }
            }
        }
        .padding(.top, 8)
    }

    private func segColor(_ index: Int, current: Int) -> Color {
        if index < current { return Theme.accent }
        if index == current { return Theme.accentSteel }
        return Theme.surfaceRaised
    }

    private func focus(_ session: WorkoutSession, _ rx: ExercisePrescription) -> some View {
        VStack(spacing: 18) {
            Text(rx.isFinisher ? "Ab Finisher" : rx.muscleGroupName)
                .font(.ironLabel(12)).tracking(1.5).textCase(.uppercase)
                .foregroundStyle(rx.isFinisher ? Theme.positive : Theme.accentSteel)

            HStack(spacing: 8) {
                Text(rx.exerciseName).font(.ironHeading(26)).foregroundStyle(Theme.textPrimary)
                Button { showDemo = true } label: {
                    Image(systemName: "play.circle").font(.title3).foregroundStyle(Theme.textSecondary)
                }
                .accessibilityLabel("See how to perform this movement")
            }
            .multilineTextAlignment(.center)

            plateStack(weight: rx.targetWeight)

            HStack(spacing: 40) {
                readout(rx.weightDisplay, label: rx.targetWeight > 0 ? "Lbs / side" : "Bodyweight")
                readout(rx.repDisplay ?? "\(rx.targetReps)", label: "Target Reps")
            }

            Text(hint(session, rx))
                .font(.caption).foregroundStyle(Theme.textFaint)
                .multilineTextAlignment(.center)
        }
    }

    private func readout(_ value: String, label: String) -> some View {
        VStack(spacing: 4) {
            Text(value).font(.system(size: 44, weight: .heavy, design: .rounded)).foregroundStyle(Theme.textPrimary)
            Text(label).ironCaption()
        }
    }

    private func plateStack(weight: Double) -> some View {
        let h = max(28, min(72, CGFloat(weight) * 1.4 + 28))
        return HStack(spacing: 4) {
            ForEach(0..<2, id: \.self) { _ in RoundedRectangle(cornerRadius: 3).fill(Theme.accentSteel).frame(width: 12, height: h) }
            Rectangle().fill(Theme.stroke).frame(width: 40, height: 6)
            ForEach(0..<2, id: \.self) { _ in RoundedRectangle(cornerRadius: 3).fill(Theme.accentSteel).frame(width: 12, height: h) }
        }
        .frame(height: 72)
        .opacity(weight > 0 ? 1 : 0.25)
    }

    private func hint(_ session: WorkoutSession, _ rx: ExercisePrescription) -> String {
        if rx.targetWeight > 0 {
            let bump = session.nextProgressionBump
            let progress = bump > 0 ? " → next session +\(Int(bump)) lb" : " → at rack max, add reps"
            return "Target: \(Int(rx.targetWeight)) lb × \(rx.repDisplay ?? "\(rx.targetReps)") · hit all \(session.totalSets) sets\(progress)"
        } else {
            return "Target: \(rx.repDisplay ?? "\(rx.targetReps)") · complete all \(session.totalSets) set\(session.totalSets == 1 ? "" : "s")"
        }
    }

    private func actions(_ session: WorkoutSession) -> some View {
        VStack(spacing: 10) {
            Button {
                withAnimation { session.approveHitTarget() }
            } label: {
                Text(approveLabel(session))
                    .font(.headline).frame(maxWidth: .infinity).padding(.vertical, 16)
                    .background(Theme.accent, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .foregroundStyle(Color.black)
            }
            Button { showAdjust = true } label: {
                Text("Unable to Achieve Workout")
                    .font(.subheadline.weight(.semibold)).frame(maxWidth: .infinity).padding(.vertical, 14)
                    .background(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(Theme.stroke))
                    .foregroundStyle(Theme.textSecondary)
            }
        }
    }

    private func approveLabel(_ session: WorkoutSession) -> String {
        guard let rx = session.currentRx else { return "✓ Approve — Hit Target" }
        let reps = rx.repDisplay ?? "\(rx.targetReps)"
        return rx.targetWeight > 0
            ? "✓ Approve — Hit Target (\(Int(rx.targetWeight)) × \(reps))"
            : "✓ Approve — Hit Target (\(reps))"
    }

    // MARK: Completion

    private var completion: some View {
        VStack(spacing: 16) {
            Image(systemName: "checkmark.seal.fill").font(.system(size: 56)).foregroundStyle(Theme.accent)
            Text("Workout Complete").font(.ironHeading()).foregroundStyle(Theme.textPrimary)
            Text("Every set logged. Nice work.").font(.subheadline).foregroundStyle(Theme.textSecondary)
            Button { dismiss() } label: {
                Text("Done").font(.headline).padding(.horizontal, 40).padding(.vertical, 14)
                    .background(Theme.accent, in: Capsule()).foregroundStyle(Color.black)
            }
            .padding(.top, 8)
        }
        .padding()
    }
}
