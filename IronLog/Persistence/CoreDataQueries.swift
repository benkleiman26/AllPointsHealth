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

extension EquipmentItem {
    static func allSorted(in context: NSManagedObjectContext) -> [EquipmentItem] {
        let request = EquipmentItem.fetchRequest()
        request.sortDescriptors = [NSSortDescriptor(key: "orderIndex", ascending: true)]
        return (try? context.fetch(request)) ?? []
    }
}

extension UserLimitation {
    static func allSorted(in context: NSManagedObjectContext) -> [UserLimitation] {
        let request = UserLimitation.fetchRequest()
        // Active first, then by name.
        request.sortDescriptors = [
            NSSortDescriptor(key: "isActive", ascending: false),
            NSSortDescriptor(key: "name", ascending: true)
        ]
        return (try? context.fetch(request)) ?? []
    }
}

extension TrainingCycle {
    static func active(in context: NSManagedObjectContext) -> TrainingCycle? {
        let request = TrainingCycle.fetchRequest()
        request.predicate = NSPredicate(format: "isActive == YES")
        request.fetchLimit = 1
        return (try? context.fetch(request))?.first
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
    /// Start-of-day for every calendar day on which any set was logged.
    static func loggedDays(in context: NSManagedObjectContext) -> Set<Date> {
        let calendar = Calendar.current
        let sets = (try? context.fetch(LoggedSet.fetchRequest())) ?? []
        return Set(sets.compactMap { $0.timestamp.map { calendar.startOfDay(for: $0) } })
    }

    /// Distinct calendar days on which any set was logged during the current week.
    static func completedDaysThisWeek(in context: NSManagedObjectContext) -> Int {
        let calendar = Calendar.current
        guard let week = calendar.dateInterval(of: .weekOfYear, for: Date()) else { return 0 }
        return loggedDays(in: context).filter { week.contains($0) }.count
    }

    /// Consecutive training days ending today (or yesterday) — the streak.
    static func currentStreak(in context: NSManagedObjectContext) -> Int {
        let calendar = Calendar.current
        let days = loggedDays(in: context)
        guard !days.isEmpty else { return 0 }
        var streak = 0
        var cursor = calendar.startOfDay(for: Date())
        // Allow the streak to still count if today hasn't been trained yet.
        if !days.contains(cursor) { cursor = calendar.date(byAdding: .day, value: -1, to: cursor) ?? cursor }
        while days.contains(cursor) {
            streak += 1
            cursor = calendar.date(byAdding: .day, value: -1, to: cursor) ?? cursor
        }
        return streak
    }
}
