//
//  DiaryViewModel.swift
//  TimeQuotes
//
//  Created by Claude on 2026/3/25.
//

import Foundation
import CoreData
import SwiftUI
import Combine

@MainActor
class DiaryViewModel: ObservableObject {
    @Published var diaries: [DiaryItem] = []
    @Published var showCreateSheet = false
    @Published var showEditSheet = false
    @Published var editingDiary: DiaryItem?

    private let persistenceController = PersistenceController.shared
    private let context: NSManagedObjectContext

    init() {
        self.context = persistenceController.container.viewContext
        fetchDiaries()
    }

    // MARK: - Fetch
    func fetchDiaries() {
        let request: NSFetchRequest<DiaryEntity> = DiaryEntity.fetchRequest()
        request.sortDescriptors = [NSSortDescriptor(keyPath: \DiaryEntity.createdAt, ascending: false)]

        do {
            let entities = try context.fetch(request)
            diaries = entities.map { entity in
                DiaryItem(
                    id: entity.id ?? UUID(),
                    title: entity.title ?? "",
                    content: entity.content ?? "",
                    mood: MoodType(rawValue: entity.mood ?? "neutral") ?? .neutral,
                    weather: entity.weather ?? "",
                    createdAt: entity.createdAt ?? Date(),
                    updatedAt: entity.updatedAt ?? Date(),
                    imageData: entity.imageData
                )
            }
        } catch {
            print("Error fetching diaries: \(error)")
        }
    }

    // MARK: - Add
    func addDiary(_ diary: DiaryItem) {
        let entity = DiaryEntity(context: context)
        entity.id = diary.id
        entity.title = diary.title
        entity.content = diary.content
        entity.mood = diary.mood.rawValue
        entity.weather = diary.weather
        entity.createdAt = diary.createdAt
        entity.updatedAt = diary.updatedAt
        entity.imageData = diary.imageData

        persistenceController.save()
        fetchDiaries()
    }

    // MARK: - Update
    func updateDiary(_ diary: DiaryItem) {
        let request: NSFetchRequest<DiaryEntity> = DiaryEntity.fetchRequest()
        request.predicate = NSPredicate(format: "id == %@", diary.id as CVarArg)

        do {
            let results = try context.fetch(request)
            if let entity = results.first {
                entity.title = diary.title
                entity.content = diary.content
                entity.mood = diary.mood.rawValue
                entity.weather = diary.weather
                entity.updatedAt = Date()
                entity.imageData = diary.imageData

                persistenceController.save()
                fetchDiaries()
            }
        } catch {
            print("Error updating diary: \(error)")
        }
    }

    // MARK: - Delete
    func deleteDiary(_ diary: DiaryItem) {
        let request: NSFetchRequest<DiaryEntity> = DiaryEntity.fetchRequest()
        request.predicate = NSPredicate(format: "id == %@", diary.id as CVarArg)

        do {
            let results = try context.fetch(request)
            if let entity = results.first {
                context.delete(entity)
                persistenceController.save()
                fetchDiaries()
            }
        } catch {
            print("Error deleting diary: \(error)")
        }
    }

    // MARK: - Edit
    func startEditing(_ diary: DiaryItem) {
        editingDiary = diary
        showEditSheet = true
    }
}
