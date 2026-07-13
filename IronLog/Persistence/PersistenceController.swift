import CoreData

/// Owns the Core Data stack for Iron Log.
///
/// Today this uses a plain `NSPersistentContainer` (works under a free Apple ID).
/// The model is already CloudKit-compatible (all attributes optional/defaulted,
/// no ordered relationships, no unique constraints), so enabling cross-device
/// sync in the final phase is a matter of switching to
/// `NSPersistentCloudKitContainer` and adding the iCloud entitlement — no model
/// migration required. See `enableCloudKit` below.
struct PersistenceController {
    static let shared = PersistenceController()

    /// In-memory stack for SwiftUI previews and unit tests.
    static let preview: PersistenceController = {
        let controller = PersistenceController(inMemory: true)
        SeedData.installIfNeeded(in: controller.container.viewContext)
        return controller
    }()

    /// Flip to `true` in the final phase (requires a paid developer account +
    /// the CloudKit entitlement) to sync across the user's own devices.
    static let enableCloudKit = false

    let container: NSPersistentContainer

    init(inMemory: Bool = false) {
        if Self.enableCloudKit {
            container = NSPersistentCloudKitContainer(name: "IronLog")
        } else {
            container = NSPersistentContainer(name: "IronLog")
        }

        if inMemory {
            container.persistentStoreDescriptions.first?.url = URL(fileURLWithPath: "/dev/null")
        }

        // Keep local + (future) cloud state reconciling cleanly.
        let description = container.persistentStoreDescriptions.first
        description?.setOption(true as NSNumber, forKey: NSPersistentHistoryTrackingKey)
        description?.setOption(true as NSNumber, forKey: NSPersistentStoreRemoteChangeNotificationPostOptionKey)

        container.loadPersistentStores { _, error in
            if let error = error as NSError? {
                // In a single-user local app a store-load failure is unrecoverable;
                // surface it loudly in development.
                assertionFailure("Unresolved Core Data error \(error), \(error.userInfo)")
            }
        }

        container.viewContext.automaticallyMergesChangesFromParent = true
        container.viewContext.mergePolicy = NSMergeByPropertyObjectTrumpMergePolicy
    }

    /// Save the view context if it has pending changes. Safe to call frequently
    /// (used by the Active Workout autosave path).
    func save() {
        let context = container.viewContext
        guard context.hasChanges else { return }
        do {
            try context.save()
        } catch {
            let nsError = error as NSError
            assertionFailure("Core Data save error \(nsError), \(nsError.userInfo)")
        }
    }
}
