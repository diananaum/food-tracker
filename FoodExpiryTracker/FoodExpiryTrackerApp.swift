//
//  FoodExpiryTrackerApp.swift
//  FoodExpiryTracker
//
//  Created by Diana on 10.06.2026.
//

import SwiftUI
import SwiftData

@main
struct FoodExpiryTrackerApp: App {
    var sharedModelContainer: ModelContainer = {
        let schema = Schema([
            ProductItem.self,
        ])
        let modelConfiguration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)

        do {
            return try ModelContainer(for: schema, configurations: [modelConfiguration])
        } catch {
            fatalError("Could not create ModelContainer: \(error)")
        }
    }()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .task {
                    await NotificationScheduler.shared.requestPermissionIfNeeded()
                }
        }
        .modelContainer(sharedModelContainer)
    }
}
