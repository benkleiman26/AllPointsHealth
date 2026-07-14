import CoreData

/// Seeds baseline data on a fresh install: equipment inventory, ~90 days of
/// biometric history, the active training cycle, and the workout templates from
/// the mockup's `workoutPlan` (only Chest & Triceps is fully built).
enum SeedData {

    /// Equipment from the mockup's `equipmentToggles` (CLAUDE.md §3.6), in order.
    private static let equipment: [(name: String, available: Bool, details: String)] = [
        ("Dumbbells", true, "5–50 lb, 5/8/10/12/15/20/25/30/35/40/45/50"),
        ("Barbells & Plates", false, "Not available"),
        ("Cable Machine", false, "Not available"),
        ("Resistance Bands", true, "Light / medium / heavy"),
        ("Full Gym Access", false, "Not available"),
        ("Pull-Up Bar", false, "Not available"),
        ("Adjustable Bench", true, "Flat only"),
        ("Kettlebells", false, "Not available"),
    ]

    static func installIfNeeded(in context: NSManagedObjectContext) {
        let existing = (try? context.count(for: NSFetchRequest<NSFetchRequestResult>(entityName: "EquipmentItem"))) ?? 0
        guard existing == 0 else { return }

        seedEquipment(in: context)
        seedLimitations(in: context)
        seedBiometricHistory(in: context)
        seedCycleAndWorkouts(in: context)

        do {
            try context.save()
        } catch {
            assertionFailure("SeedData save failed: \(error)")
        }
    }

    private static func seedEquipment(in context: NSManagedObjectContext) {
        for (index, item) in equipment.enumerated() {
            let e = EquipmentItem(context: context)
            e.id = UUID()
            e.name = item.name
            e.isAvailable = item.available
            e.details = item.details
            e.orderIndex = Int16(index)
        }
    }

    /// Limitations from the mockup (CLAUDE.md §3.6). Shoulder replacement pending.
    private static let limitations: [(name: String, detail: String, active: Bool)] = [
        ("Right Shoulder — Overhead Press", "Capped at 20 lb", true),
        ("Incline Bench Press", "Excluded from programming", true),
        ("Dips", "Excluded from programming", true),
        ("Left Knee — Deep Lunges", "Cleared", false),
    ]

    private static func seedLimitations(in context: NSManagedObjectContext) {
        for item in limitations {
            let l = UserLimitation(context: context)
            l.id = UUID()
            l.name = item.name
            l.limitationDescription = item.detail
            l.isActive = item.active
            if !item.active { l.dateCleared = Date() }
        }
    }

    private static func seedBiometricHistory(in context: NSManagedObjectContext) {
        let metrics = MetricType.biometricOrder + [.estimatedOneRepMax]
        for metric in metrics {
            for point in MockBiometricDataSource.seededHistory(for: metric) {
                let entry = BiometricEntry(context: context)
                entry.id = UUID()
                entry.metricType = metric.rawValue
                entry.value = point.value
                entry.date = point.date
            }
        }
    }

    private static func seedCycleAndWorkouts(in context: NSManagedObjectContext) {
        let cycle = TrainingCycle(context: context)
        cycle.id = UUID()
        cycle.trainingProgram = WorkoutSeed.cycleProgram.rawValue
        cycle.isActive = true
        cycle.startDate = Calendar.current.date(byAdding: .weekOfYear, value: -(WorkoutSeed.cycleWeek - 1), to: Date())
        cycle.endDate = cycle.startDate.map {
            Calendar.current.date(byAdding: .weekOfYear, value: WorkoutSeed.cycleTotalWeeks, to: $0)
        } ?? nil

        // Cache Exercise objects by name so the same movement isn't duplicated.
        var exerciseCache: [String: Exercise] = [:]
        func exercise(for seed: WorkoutSeed.SeedExercise) -> Exercise {
            if let cached = exerciseCache[seed.name] { return cached }
            let e = Exercise(context: context)
            e.id = UUID()
            e.name = seed.name
            e.muscleGroup = seed.muscleGroup
            e.equipmentRequired = seed.targetWeight > 0 ? "Dumbbells" : "Bodyweight"
            e.sourceUrl = seed.sourceUrl
            e.sourceSite = seed.sourceSite
            e.formCue = seed.formCue
            exerciseCache[seed.name] = e
            return e
        }

        func makeTemplate(_ day: WorkoutSeed.SeedDay) {
            let template = WorkoutTemplate(context: context)
            template.id = UUID()
            template.dayLabel = day.dayLabel
            template.splitFocus = day.splitFocus
            template.dayOfWeek = Int16(day.weekday)
            template.weekNumber = Int16(day.weekNumber)
            template.totalWeeks = Int16(day.totalWeeks)

            for (index, seed) in day.exercises.enumerated() {
                let rx = ExercisePrescription(context: context)
                rx.id = UUID()
                rx.exercise = exercise(for: seed)
                rx.template = template
                rx.targetWeight = seed.targetWeight
                rx.targetSets = Int16(seed.sets)
                rx.targetReps = Int16(seed.targetReps)
                rx.repDisplay = seed.repDisplay
                rx.orderIndex = Int16(index)
                rx.isFinisher = seed.isFinisher
            }
        }

        makeTemplate(WorkoutSeed.chestTriceps)
        WorkoutSeed.upcomingDays.forEach(makeTemplate)
    }
}
