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
