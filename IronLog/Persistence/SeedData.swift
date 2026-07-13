import CoreData

/// Seeds baseline data on a fresh install: the user's real equipment inventory
/// and ~90 days of biometric history so the Dashboard trend charts and App Home
/// mini-stats have something to draw immediately.
///
/// NOTE: workout templates / exercises are intentionally NOT seeded here — those
/// come from the mockup's `workoutPlan` data (with real `sourceUrl`s) in Phase 3.
enum SeedData {

    /// Equipment list from CLAUDE.md §3.6. Dumbbells carry the actual 5–50 lb rack.
    private static let equipment: [(name: String, available: Bool, details: String?)] = [
        ("Dumbbells", true, "5–50 lb (5, 8, 10, 12, 15, 20, 25, 30, 35, 40, 45, 50)"),
        ("Adjustable Bench", true, nil),
        ("Barbells & Plates", false, nil),
        ("Cable Machine", false, nil),
        ("Resistance Bands", false, nil),
        ("Pull-Up Bar", false, nil),
        ("Kettlebells", false, nil),
        ("Full Gym Access", false, nil),
    ]

    static func installIfNeeded(in context: NSManagedObjectContext) {
        let request = NSFetchRequest<NSNumber>(entityName: "EquipmentItem")
        request.resultType = .countResultType
        let count = (try? context.count(for: NSFetchRequest<NSFetchRequestResult>(entityName: "EquipmentItem"))) ?? 0
        guard count == 0 else { return }

        seedEquipment(in: context)
        seedBiometricHistory(in: context)

        do {
            try context.save()
        } catch {
            assertionFailure("SeedData save failed: \(error)")
        }
    }

    private static func seedEquipment(in context: NSManagedObjectContext) {
        for (index, item) in equipment.enumerated() {
            let equipment = EquipmentItem(context: context)
            equipment.id = UUID()
            equipment.name = item.name
            equipment.isAvailable = item.available
            equipment.details = item.details
            equipment.orderIndex = Int16(index)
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
}
