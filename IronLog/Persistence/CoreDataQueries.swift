import CoreData

// Convenience fetches over the auto-generated managed-object subclasses.
// Kept in one place so the (stringly-typed) predicates live together.

extension UserProfile {
    /// The single user profile, if setup has been completed.
    static func current(in context: NSManagedObjectContext) -> UserProfile? {
        let request = UserProfile.fetchRequest()
        request.fetchLimit = 1
        return (try? context.fetch(request))?.first
    }
}

extension BiometricEntry {
    /// Most recent value logged for a metric.
    static func latest(_ metric: MetricType, in context: NSManagedObjectContext) -> BiometricEntry? {
        let request = BiometricEntry.fetchRequest()
        request.predicate = NSPredicate(format: "metricType == %@", metric.rawValue)
        request.sortDescriptors = [NSSortDescriptor(key: "date", ascending: false)]
        request.fetchLimit = 1
        return (try? context.fetch(request))?.first
    }

    /// Full history for a metric, oldest first — powers the trend charts.
    static func history(_ metric: MetricType, in context: NSManagedObjectContext) -> [BiometricEntry] {
        let request = BiometricEntry.fetchRequest()
        request.predicate = NSPredicate(format: "metricType == %@", metric.rawValue)
        request.sortDescriptors = [NSSortDescriptor(key: "date", ascending: true)]
        return (try? context.fetch(request)) ?? []
    }
}

extension WorkoutTemplate {
    /// All templates for the week, ordered by weekday.
    static func allSortedByDay(in context: NSManagedObjectContext) -> [WorkoutTemplate] {
        let request = WorkoutTemplate.fetchRequest()
        request.sortDescriptors = [NSSortDescriptor(key: "dayOfWeek", ascending: true)]
        return (try? context.fetch(request)) ?? []
    }

    /// The fully-built day (the one with prescriptions) — today's workout.
    static func todaysBuilt(in context: NSManagedObjectContext) -> WorkoutTemplate? {
        allSortedByDay(in: context).first { !$0.orderedPrescriptions.isEmpty }
    }

    var orderedPrescriptions: [ExercisePrescription] {
        let set = (prescriptions as? Set<ExercisePrescription>) ?? []
        return set.sorted { $0.orderIndex < $1.orderIndex }
    }

    var workingPrescriptions: [ExercisePrescription] { orderedPrescriptions.filter { !$0.isFinisher } }
    var finisherPrescriptions: [ExercisePrescription] { orderedPrescriptions.filter { $0.isFinisher } }

    /// Non-finisher prescriptions grouped into consecutive muscle-group sections,
    /// preserving order (Chest…, then Triceps…).
    var muscleGroupSections: [(group: String, items: [ExercisePrescription])] {
        var sections: [(String, [ExercisePrescription])] = []
        for rx in workingPrescriptions {
            let group = rx.exercise?.muscleGroup ?? "—"
            if sections.last?.0 == group {
                sections[sections.count - 1].1.append(rx)
            } else {
                sections.append((group, [rx]))
            }
        }
        return sections.map { ($0.0, $0.1) }
    }

    var eyebrow: String {
        let weekday = Calendar.current.weekdaySymbols[max(0, Int(dayOfWeek) - 1) % 7]
        return "\(weekday) · \(splitFocus ?? "") Day · Week \(weekNumber) of \(totalWeeks)"
    }
}

extension ExercisePrescription {
    var exerciseName: String { exercise?.name ?? "—" }
    var muscleGroupName: String { exercise?.muscleGroup ?? "—" }

    /// Weight shown as "35" or "BW" for bodyweight movements.
    var weightDisplay: String { targetWeight > 0 ? "\(Int(targetWeight))" : "BW" }

    /// Full target line, e.g. "35 × 4×8" or "BW × 1×45s".
    var targetDisplay: String {
        "\(weightDisplay) × \(targetSets)×\(repDisplay ?? "\(targetReps)")"
    }
}

extension InProgressWorkoutState {
    /// The single resume row (there is only ever one). Created if absent.
    static func singleton(in context: NSManagedObjectContext) -> InProgressWorkoutState {
        let request = InProgressWorkoutState.fetchRequest()
        request.fetchLimit = 1
        if let existing = (try? context.fetch(request))?.first { return existing }
        let row = InProgressWorkoutState(context: context)
        row.id = UUID()
        return row
    }
}

extension LoggedSet {
    /// Distinct calendar days on which any set was logged during the current week.
    static func completedDaysThisWeek(in context: NSManagedObjectContext) -> Int {
        let calendar = Calendar.current
        guard let weekStart = calendar.dateInterval(of: .weekOfYear, for: Date())?.start else { return 0 }
        let request = LoggedSet.fetchRequest()
        request.predicate = NSPredicate(format: "timestamp >= %@", weekStart as NSDate)
        let sets = (try? context.fetch(request)) ?? []
        let days = Set(sets.compactMap { $0.timestamp.map { calendar.startOfDay(for: $0) } })
        return days.count
    }
}
