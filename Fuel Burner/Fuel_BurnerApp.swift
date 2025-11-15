//
//  Fuel_BurnerApp.swift
//  Fuel Burner
//
//  Created by Koray Birand on 15/11/2025.
//

import SwiftUI
import CoreData

@main
struct Fuel_BurnerApp: App {
    private let persistenceController = PersistenceController.shared
    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(\.managedObjectContext, persistenceController.container.viewContext)
        }
    }
}
