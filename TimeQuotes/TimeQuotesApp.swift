//
//  TimeQuotesApp.swift
//  TimeQuotes
//
//  Created by 李阳 on 2026/3/25.
//

import SwiftUI
import CoreData

@main
struct TimeQuotesApp: App {
    let persistenceController = PersistenceController.shared

    var body: some Scene {
        WindowGroup {
            MainTabView()
                .environment(\.managedObjectContext, persistenceController.container.viewContext)
        }
    }
}
