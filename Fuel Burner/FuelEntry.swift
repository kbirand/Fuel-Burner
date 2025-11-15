import Foundation
import CoreData

@objc(FuelEntry)
public class FuelEntry: NSManagedObject {}

extension FuelEntry {
    @nonobjc public class func fetchRequest() -> NSFetchRequest<FuelEntry> {
        return NSFetchRequest<FuelEntry>(entityName: "FuelEntry")
    }

    @NSManaged public var liters: Double
    @NSManaged public var odometerKm: Double
    @NSManaged public var date: Date
}

extension FuelEntry: Identifiable {}
