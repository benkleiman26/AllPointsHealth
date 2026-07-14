import SwiftUI

// MARK: - Adjust set bottom sheet ("Unable to Achieve Workout")

/// Log what actually happened: weight/reps steppers, a flag for "couldn't
/// attempt the set at all" (ties into the limitations system), and Log Adjusted
/// Set. (CLAUDE.md §3.4.)
struct AdjustSetSheet: View {
    @Environment(\.dismiss) private var dismiss
    let session: WorkoutSession
    let rx: ExercisePrescription

    @State private var weight: Double
    @State private var reps: Int
    @State private var flagged = false

    init(session: WorkoutSession, rx: ExercisePrescription) {
        self.session = session
        self.rx = rx
        _weight = State(initialValue: rx.targetWeight)
        _reps = State(initialValue: Int(rx.targetReps))
    }

    var body: some View {
        VStack(spacing: 18) {
            Capsule().fill(Theme.stroke).frame(width: 40, height: 5).padding(.top, 10)
            VStack(spacing: 4) {
                Text("Log What Actually Happened").font(.headline).foregroundStyle(Theme.textPrimary)
                Text("\(rx.exerciseName) · target was \(Int(rx.targetWeight)) lb × \(rx.targetReps) reps")
                    .font(.caption).foregroundStyle(Theme.textSecondary)
            }

            HStack(spacing: 40) {
                bigReadout(flagged ? "—" : (rx.targetWeight > 0 ? "\(Int(weight))" : "BW"), "Lbs / side")
                bigReadout(flagged ? "0" : "\(reps)", "Reps")
            }
            .opacity(flagged ? 0.4 : 1)

            HStack(spacing: 14) {
                stepper("Weight", down: { weight = max(0, weight - 5) }, up: { weight += 5 }, disabled: flagged)
                Button {
                    flagged.toggle()
                } label: {
                    Image(systemName: "flag.fill")
                        .font(.title3)
                        .foregroundStyle(flagged ? Color.black : Theme.warning)
                        .frame(width: 52, height: 52)
                        .background(flagged ? Theme.warning : Theme.surfaceRaised, in: Circle())
                }
                .accessibilityLabel("Couldn't attempt — flag limitation")
                stepper("Reps", down: { reps = max(0, reps - 1) }, up: { reps += 1 }, disabled: flagged)
            }

            Button {
                session.logAdjusted(weight: flagged ? 0 : weight, reps: flagged ? 0 : reps, flagged: flagged)
                dismiss()
            } label: {
                Text("Log Adjusted Set").font(.headline).frame(maxWidth: .infinity).padding(.vertical, 14)
                    .background(Theme.accent, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .foregroundStyle(Color.black)
            }
            Button("Cancel") { dismiss() }
                .font(.subheadline).foregroundStyle(Theme.textSecondary)
        }
        .padding(Theme.pagePadding)
    }

    private func bigReadout(_ value: String, _ label: String) -> some View {
        VStack(spacing: 4) {
            Text(value).font(.system(size: 40, weight: .heavy, design: .rounded)).foregroundStyle(Theme.textPrimary)
            Text(label).ironCaption()
        }
    }

    private func stepper(_ label: String, down: @escaping () -> Void, up: @escaping () -> Void, disabled: Bool) -> some View {
        VStack(spacing: 6) {
            HStack(spacing: 8) {
                stepButton("minus", action: down)
                stepButton("plus", action: up)
            }
            Text(label).ironCaption()
        }
        .disabled(disabled)
        .opacity(disabled ? 0.4 : 1)
    }

    private func stepButton(_ symbol: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol).font(.headline.weight(.bold))
                .frame(width: 44, height: 44)
                .background(Theme.surfaceRaised, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                .foregroundStyle(Theme.textPrimary)
        }
    }
}

// MARK: - Demo pane

/// Written form cue + a link out to a reputable third-party demonstration page,
/// with a light "Source: {site}" credit. We link out (never embed/scrape) —
/// that's the copyright-safe choice. (CLAUDE.md §3.4.1.)
struct DemoSheet: View {
    @Environment(\.dismiss) private var dismiss
    let rx: ExercisePrescription

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Capsule().fill(Theme.stroke).frame(width: 40, height: 5)
                .frame(maxWidth: .infinity).padding(.top, 10)

            Text(rx.exerciseName).font(.headline).foregroundStyle(Theme.textPrimary)

            if let site = rx.exercise?.sourceSite, let urlString = rx.exercise?.sourceUrl, let url = URL(string: urlString) {
                Link(destination: url) {
                    HStack {
                        Image(systemName: "play.circle").font(.title3)
                        Text("Watch on \(site) ↗").font(.subheadline.weight(.semibold))
                        Spacer()
                    }
                    .foregroundStyle(Theme.accentSteel)
                    .padding()
                    .frame(maxWidth: .infinity)
                    .background(Theme.surfaceRaised, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                }
            }

            Text(rx.exercise?.formCue ?? "")
                .font(.subheadline).foregroundStyle(Theme.textSecondary)

            if let site = rx.exercise?.sourceSite {
                Text("Source: \(site)").font(.caption2).foregroundStyle(Theme.textFaint)
            }

            Button("Close") { dismiss() }
                .font(.subheadline).foregroundStyle(Theme.textSecondary)
                .frame(maxWidth: .infinity).padding(.top, 4)
        }
        .padding(Theme.pagePadding)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

// MARK: - Rest overlay

/// Yellow/amber circular countdown shown after every logged set, with Skip Rest.
struct RestOverlay: View {
    let session: WorkoutSession

    private var progress: Double {
        Double(session.restRemaining) / Double(WorkoutSession.restDuration)
    }

    var body: some View {
        ZStack {
            Theme.background.opacity(0.96).ignoresSafeArea()
            VStack(spacing: 28) {
                ZStack {
                    Circle().stroke(Theme.surfaceRaised, lineWidth: 10)
                    Circle()
                        .trim(from: 0, to: progress)
                        .stroke(Theme.warning, style: StrokeStyle(lineWidth: 10, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                        .animation(.linear(duration: 1), value: session.restRemaining)
                    VStack(spacing: 2) {
                        Text("\(session.restRemaining)")
                            .font(.system(size: 56, weight: .heavy, design: .rounded))
                            .foregroundStyle(Theme.textPrimary)
                            .contentTransition(.numericText())
                        Text("REST").ironCaption()
                    }
                }
                .frame(width: 200, height: 200)

                Text(session.restNextLabel).font(.subheadline).foregroundStyle(Theme.textSecondary)

                Button { session.skipRest() } label: {
                    Text("Skip Rest").font(.headline).padding(.horizontal, 36).padding(.vertical, 14)
                        .background(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(Theme.stroke))
                        .foregroundStyle(Theme.textPrimary)
                }
            }
            .padding()
        }
    }
}
