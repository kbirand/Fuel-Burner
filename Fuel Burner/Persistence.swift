import Foundation
import CoreData

final class PersistenceController {
    static let shared = PersistenceController()

    let container: NSPersistentContainer

    init(inMemory: Bool = false) {
        let model = Self.makeModel()
        container = NSPersistentContainer(name: "FuelBurnerModel", managedObjectModel: model)
        if inMemory {
            let description = NSPersistentStoreDescription()
            description.type = NSInMemoryStoreType
            container.persistentStoreDescriptions = [description]
        }
        container.loadPersistentStores { _, error in
            if let error = error as NSError? {
                fatalError("Unresolved error \(error), \(error.userInfo)")
            }
            self.container.viewContext.mergePolicy = NSMergeByPropertyObjectTrumpMergePolicy
            self.container.viewContext.automaticallyMergesChangesFromParent = true
        }
    }

    static func makeModel() -> NSManagedObjectModel {
        let model = NSManagedObjectModel()

        // Entity: FuelEntry
        let entity = NSEntityDescription()
        entity.name = "FuelEntry"
        entity.managedObjectClassName = "FuelEntry"

        let liters = NSAttributeDescription()
        liters.name = "liters"
        liters.attributeType = .doubleAttributeType
        liters.isOptional = false

        let odometerKm = NSAttributeDescription()
        odometerKm.name = "odometerKm"
        odometerKm.attributeType = .doubleAttributeType
        odometerKm.isOptional = false

        let date = NSAttributeDescription()
        date.name = "date"
        date.attributeType = .dateAttributeType
        date.isOptional = false

        entity.properties = [liters, odometerKm, date]
        model.entities = [entity]
        return model
    }
}
