import Foundation
import CoreData
import Observation

/// Drives the Active Workout flow (CLAUDE.md §3.4): tracks the current exercise
/// and set, logs each set to Core Data **immediately** (continuous autosave so a
/// crash/relaunch resumes at the exact set), runs the 60-second rest timer, and
/// advances set → set → next exercise until the workout is complete.
@Observable
final class WorkoutSession {
    static let restDuration = 60

    private let context: NSManagedObjectContext
    private let stateRow: InProgressWorkoutState

    /// The full ordered list of prescriptions (working movements then ab finisher).
    let prescriptions: [ExercisePrescription]

    private(set) var currentExerciseIndex = 0
    private(set) var currentSetIndex = 0        // 0-based
    private(set) var isComplete = false

    // Rest timer
    private(set) var isResting = false
    private(set) var restRemaining = restDuration
    private var restTimer: Timer?

    /// - Parameter resuming: `true` only for cold-launch resume — restore the
    ///   saved set. `false` (the "Begin Workout" button) always starts fresh at
    ///   set 1, even if a stale in-progress state exists.
    init(context: NSManagedObjectContext, template: WorkoutTemplate, resuming: Bool) {
        self.context = context
        self.prescriptions = template.orderedPrescriptions
        self.stateRow = InProgressWorkoutState.singleton(in: context)

        if resuming,
           stateRow.isActive,
           stateRow.templateDayLabel == template.dayLabel,
           Int(stateRow.currentExerciseIndex) < prescriptions.count {
            currentExerciseIndex = Int(stateRow.currentExerciseIndex)
            currentSetIndex = Int(stateRow.currentSetIndex)
        } else {
            // Fresh start: reset to the first set of the first exercise.
            currentExerciseIndex = 0
            currentSetIndex = 0
            stateRow.isActive = true
            stateRow.workoutDate = Date()
            stateRow.templateDayLabel = template.dayLabel
            persistPosition()
        }
    }

    // MARK: Current context

    var currentRx: ExercisePrescription? {
        prescriptions.indices.contains(currentExerciseIndex) ? prescriptions[currentExerciseIndex] : nil
    }
    var totalSets: Int { Int(currentRx?.targetSets ?? 1) }
    var targetWeight: Double { currentRx?.targetWeight ?? 0 }
    var targetReps: Int { Int(currentRx?.targetReps ?? 0) }

    /// Weight this lift would bump to next session if all sets hit target (preview only).
    var nextProgressionBump: Double {
        guard targetWeight > 0 else { return 0 }
        return LiftingMath.progressedWeight(currentWeight: targetWeight) - targetWeight
    }

    // MARK: Logging actions

    /// "✓ Approve — Hit Target": log the set exactly as planned, then rest.
    func approveHitTarget() {
        logSet(weight: targetWeight, reps: targetReps, approved: true, flagged: false)
    }

    /// "Log Adjusted Set": record what actually happened (possibly flagged), then rest.
    func logAdjusted(weight: Double, reps: Int, flagged: Bool) {
        logSet(weight: weight, reps: reps, approved: false, flagged: flagged)
    }

    private func logSet(weight: Double, reps: Int, approved: Bool, flagged: Bool) {
        guard let rx = currentRx else { return }
        let set = LoggedSet(context: context)
        set.id = UUID()
        set.prescription = rx
        set.actualWeight = weight
        set.actualReps = Int16(reps)
        set.wasApproved = approved
        set.wasFlagged = flagged
        set.setIndex = Int16(currentSetIndex)
        set.timestamp = Date()
        save()                                   // autosave immediately

        advancePosition()                        // move to the next set/exercise now
        if isComplete {
            endWorkout()
        } else {
            startRest()
        }
    }

    // MARK: Advancement

    private func advancePosition() {
        if currentSetIndex + 1 < totalSets {
            currentSetIndex += 1
        } else if currentExerciseIndex + 1 < prescriptions.count {
            currentExerciseIndex += 1
            currentSetIndex = 0
        } else {
            isComplete = true
        }
        persistPosition()
    }

    /// What the rest overlay previews next — reflects the already-advanced position.
    var restNextLabel: String {
        if isComplete { return "Workout complete" }
        if currentSetIndex == 0 { return "Next: \(currentRx?.exerciseName ?? "")" }
        return "Next: Set \(currentSetIndex + 1) of \(totalSets)"
    }

    // MARK: Rest timer

    private func startRest() {
        isResting = true
        restRemaining = Self.restDuration
        restTimer?.invalidate()
        restTimer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
            guard let self else { return }
            self.restRemaining -= 1
            if self.restRemaining <= 0 { self.finishRest() }
        }
    }

    func skipRest() { finishRest() }

    private func finishRest() {
        restTimer?.invalidate()
        restTimer = nil
        isResting = false
    }

    // MARK: State persistence

    private func persistPosition() {
        stateRow.currentExerciseIndex = Int16(currentExerciseIndex)
        stateRow.currentSetIndex = Int16(currentSetIndex)
        save()
    }

    private func endWorkout() {
        stateRow.isActive = false
        finishRest()
        save()
    }

    private func save() {
        guard context.hasChanges else { return }
        do { try context.save() } catch { assertionFailure("WorkoutSession save error: \(error)") }
    }

    deinit { restTimer?.invalidate() }
}
