//
//  MemoViewModel.swift
//  TimeQuotes
//
//  Created by Claude on 2026/3/25.
//

import Foundation
import SwiftUI
import Combine
import UserNotifications
import AudioToolbox
import CoreData

// MARK: - 提醒弹窗数据
struct ReminderAlert: Identifiable {
    let id = UUID()
    let item: MemoItem
}

@MainActor
class MemoViewModel: ObservableObject {
    @Published var items: [MemoItem] = []
    @Published var showCreateSheet = false
    @Published var showEditSheet = false
    @Published var editingItem: MemoItem?
    @Published var currentReminder: ReminderAlert?

    private let persistenceController = PersistenceController.shared
    private let context: NSManagedObjectContext
    private var timer: Timer?
    private var checkedItems = Set<UUID>()

    init() {
        self.context = persistenceController.container.viewContext
        fetchMemos()
        requestNotificationPermission()
        setupNotificationDelegate()
        startReminderCheck()
    }

    deinit {
        timer?.invalidate()
    }

    // MARK: - Fetch
    func fetchMemos() {
        let request: NSFetchRequest<MemoEntity> = MemoEntity.fetchRequest()
        request.sortDescriptors = [NSSortDescriptor(keyPath: \MemoEntity.createdAt, ascending: false)]

        do {
            let entities = try context.fetch(request)
            items = entities.map { entity in
                MemoItem(
                    id: entity.id ?? UUID(),
                    title: entity.title ?? "",
                    calendarType: CalendarType(rawValue: entity.calendarType ?? "solar") ?? .solar,
                    date: entity.date ?? Date(),
                    reminderTime: entity.reminderTime ?? Date(),
                    repeatType: RepeatType(rawValue: entity.repeatType ?? "once") ?? .once,
                    isCompleted: entity.isCompleted,
                    createdAt: entity.createdAt ?? Date()
                )
            }
        } catch {
            print("Error fetching memos: \(error)")
        }
    }

    // MARK: - Add
    func addItem(_ item: MemoItem) {
        let entity = MemoEntity(context: context)
        entity.id = item.id
        entity.title = item.title
        entity.calendarType = item.calendarType.rawValue
        entity.date = item.date
        entity.reminderTime = item.reminderTime
        entity.repeatType = item.repeatType.rawValue
        entity.isCompleted = item.isCompleted
        entity.createdAt = item.createdAt

        persistenceController.save()
        fetchMemos()
        scheduleNotification(for: item)
    }

    // MARK: - Update
    func updateItem(_ item: MemoItem) {
        let request: NSFetchRequest<MemoEntity> = MemoEntity.fetchRequest()
        request.predicate = NSPredicate(format: "id == %@", item.id as CVarArg)

        do {
            let results = try context.fetch(request)
            if let entity = results.first {
                entity.title = item.title
                entity.calendarType = item.calendarType.rawValue
                entity.date = item.date
                entity.reminderTime = item.reminderTime
                entity.repeatType = item.repeatType.rawValue
                entity.isCompleted = item.isCompleted

                persistenceController.save()
                fetchMemos()
                cancelNotification(for: item)
                scheduleNotification(for: item)
            }
        } catch {
            print("Error updating memo: \(error)")
        }
    }

    // MARK: - Delete
    func deleteItem(at offsets: IndexSet) {
        let itemsToDelete = offsets.map { items[$0] }

        for item in itemsToDelete {
            let request: NSFetchRequest<MemoEntity> = MemoEntity.fetchRequest()
            request.predicate = NSPredicate(format: "id == %@", item.id as CVarArg)

            do {
                let results = try context.fetch(request)
                if let entity = results.first {
                    context.delete(entity)
                    cancelNotification(for: item)
                }
            } catch {
                print("Error deleting memo: \(error)")
            }
        }

        persistenceController.save()
        fetchMemos()
    }

    func deleteItem(_ item: MemoItem) {
        let request: NSFetchRequest<MemoEntity> = MemoEntity.fetchRequest()
        request.predicate = NSPredicate(format: "id == %@", item.id as CVarArg)

        do {
            let results = try context.fetch(request)
            if let entity = results.first {
                context.delete(entity)
                persistenceController.save()
                fetchMemos()
                cancelNotification(for: item)
            }
        } catch {
            print("Error deleting memo: \(error)")
        }
    }

    // MARK: - Toggle Complete
    func toggleComplete(_ item: MemoItem) {
        let request: NSFetchRequest<MemoEntity> = MemoEntity.fetchRequest()
        request.predicate = NSPredicate(format: "id == %@", item.id as CVarArg)

        do {
            let results = try context.fetch(request)
            if let entity = results.first {
                entity.isCompleted = !entity.isCompleted
                persistenceController.save()
                fetchMemos()
            }
        } catch {
            print("Error toggling memo: \(error)")
        }
    }

    func startEditing(_ item: MemoItem) {
        editingItem = item
        showEditSheet = true
    }

    func upcomingItems() -> [MemoItem] {
        items.filter { !$0.isCompleted }.sorted { $0.date < $1.date }
    }

    func completedItems() -> [MemoItem] {
        items.filter { $0.isCompleted }.sorted { $0.date > $1.date }
    }

    // MARK: - 开始定时检查提醒
    private func startReminderCheck() {
        timer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            Task { @MainActor in
                self?.checkDueReminders()
            }
        }
    }

    // MARK: - 检查到期提醒
    private func checkDueReminders() {
        let now = Date()
        let calendar = Calendar.current

        for item in items where !item.isCompleted {
            if isReminderDue(item: item, now: now, calendar: calendar) {
                if !checkedItems.contains(item.id) {
                    checkedItems.insert(item.id)
                    triggerForegroundReminder(for: item)

                    if item.repeatType == .once {
                        DispatchQueue.main.asyncAfter(deadline: .now() + 60) { [weak self] in
                            self?.checkedItems.remove(item.id)
                        }
                    }
                }
            }
        }

        if calendar.component(.second, from: now) == 0 {
            cleanupCheckedItems()
        }
    }

    // MARK: - 判断提醒是否到期
    private func isReminderDue(item: MemoItem, now: Date, calendar: Calendar) -> Bool {
        let reminderComponents = calendar.dateComponents([.hour, .minute], from: item.reminderTime)
        let nowComponents = calendar.dateComponents([.hour, .minute], from: now)

        guard reminderComponents.hour == nowComponents.hour,
              reminderComponents.minute == nowComponents.minute else {
            return false
        }

        switch item.calendarType {
        case .solar:
            return isSolarReminderDue(item: item, now: now, calendar: calendar)
        case .lunar:
            return isLunarReminderDue(item: item, now: now)
        }
    }

    // MARK: - 阳历提醒判断
    private func isSolarReminderDue(item: MemoItem, now: Date, calendar: Calendar) -> Bool {
        switch item.repeatType {
        case .once:
            let dateComponents = calendar.dateComponents([.year, .month, .day], from: item.date)
            let nowDateComponents = calendar.dateComponents([.year, .month, .day], from: now)
            return dateComponents.year == nowDateComponents.year &&
                   dateComponents.month == nowDateComponents.month &&
                   dateComponents.day == nowDateComponents.day

        case .weekly:
            let weekday = calendar.component(.weekday, from: item.date)
            let nowWeekday = calendar.component(.weekday, from: now)
            return weekday == nowWeekday

        case .yearly:
            let dateComponents = calendar.dateComponents([.month, .day], from: item.date)
            let nowDateComponents = calendar.dateComponents([.month, .day], from: now)
            return dateComponents.month == nowDateComponents.month &&
                   dateComponents.day == nowDateComponents.day
        }
    }

    // MARK: - 农历提醒判断
    private func isLunarReminderDue(item: MemoItem, now: Date) -> Bool {
        let lunarCalendar = Calendar(identifier: .chinese)
        let solarCalendar = Calendar.current

        let nowLunarComponents = lunarCalendar.dateComponents([.year, .month, .day], from: now)
        let itemLunarComponents = lunarCalendar.dateComponents([.year, .month, .day], from: item.date)

        guard let nowLunarMonth = nowLunarComponents.month,
              let nowLunarDay = nowLunarComponents.day,
              let itemLunarMonth = itemLunarComponents.month,
              let itemLunarDay = itemLunarComponents.day else {
            return false
        }

        switch item.repeatType {
        case .once:
            guard let nowLunarYear = nowLunarComponents.year,
                  let itemLunarYear = itemLunarComponents.year else {
                return false
            }
            return nowLunarYear == itemLunarYear &&
                   nowLunarMonth == itemLunarMonth &&
                   nowLunarDay == itemLunarDay

        case .weekly:
            let weekday = solarCalendar.component(.weekday, from: item.date)
            let nowWeekday = solarCalendar.component(.weekday, from: now)
            return weekday == nowWeekday

        case .yearly:
            return nowLunarMonth == itemLunarMonth && nowLunarDay == itemLunarDay
        }
    }

    // MARK: - 清理检查记录
    private func cleanupCheckedItems() {
        let now = Date()
        let calendar = Calendar.current
        let currentMinute = calendar.component(.minute, from: now)

        let itemsToRemove = checkedItems.filter { itemId in
            if let item = items.first(where: { $0.id == itemId }) {
                let reminderMinute = calendar.component(.minute, from: item.reminderTime)
                return reminderMinute != currentMinute
            }
            return true
        }
        checkedItems.subtract(itemsToRemove)
    }

    // MARK: - 触发前台提醒
    private func triggerForegroundReminder(for item: MemoItem) {
        AudioServicesPlaySystemSound(kSystemSoundID_Vibrate)

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) { [weak self] in
            self?.currentReminder = ReminderAlert(item: item)
        }
    }

    // MARK: - 标记提醒已处理
    func dismissReminder(completed: Bool) {
        if completed, let reminder = currentReminder {
            toggleComplete(reminder.item)
        }
        currentReminder = nil
    }

    // MARK: - Notifications

    private func requestNotificationPermission() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { granted, _ in
            print("Notification permission: \(granted)")
        }
    }

    private func setupNotificationDelegate() {
        UNUserNotificationCenter.current().delegate = NotificationDelegate.shared
    }

    private func scheduleNotification(for item: MemoItem) {
        cancelNotification(for: item)

        switch item.calendarType {
        case .solar:
            scheduleSolarNotification(for: item)
        case .lunar:
            scheduleLunarNotification(for: item)
        }
    }

    private func scheduleSolarNotification(for item: MemoItem) {
        let content = UNMutableNotificationContent()
        content.title = "时光备忘录"
        content.body = item.title
        content.sound = .default
        content.userInfo = ["itemId": item.id.uuidString]

        var dateComponents: DateComponents
        let calendar = Calendar.current

        switch item.repeatType {
        case .once:
            dateComponents = calendar.dateComponents([.year, .month, .day, .hour, .minute], from: item.reminderTime)

        case .weekly:
            dateComponents = calendar.dateComponents([.weekday, .hour, .minute], from: item.reminderTime)

        case .yearly:
            dateComponents = calendar.dateComponents([.month, .day, .hour, .minute], from: item.reminderTime)
        }

        let trigger = UNCalendarNotificationTrigger(dateMatching: dateComponents, repeats: item.repeatType != .once)
        let request = UNNotificationRequest(identifier: item.id.uuidString, content: content, trigger: trigger)

        UNUserNotificationCenter.current().add(request) { error in
            if let error = error {
                print("Error scheduling solar notification: \(error)")
            }
        }
    }

    private func scheduleLunarNotification(for item: MemoItem) {
        let content = UNMutableNotificationContent()
        content.title = "时光备忘录"
        content.body = "\(item.displayDate): \(item.title)"
        content.sound = .default
        content.userInfo = ["itemId": item.id.uuidString]

        let lunarCalendar = Calendar(identifier: .chinese)
        let solarCalendar = Calendar.current

        let timeComponents = solarCalendar.dateComponents([.hour, .minute], from: item.reminderTime)

        var notificationDates: [Date] = []

        switch item.repeatType {
        case .once:
            if let date = combineLunarDateWithTime(lunarDate: item.date, hour: timeComponents.hour ?? 9, minute: timeComponents.minute ?? 0) {
                notificationDates.append(date)
            }

        case .weekly:
            let weekday = solarCalendar.component(.weekday, from: item.date)
            for weekOffset in 0..<4 {
                if let date = solarCalendar.date(byAdding: .weekOfYear, value: weekOffset, to: Date()),
                   let nextDate = nextWeekday(weekday: weekday, from: date, hour: timeComponents.hour ?? 9, minute: timeComponents.minute ?? 0) {
                    notificationDates.append(nextDate)
                }
            }

        case .yearly:
            let lunarComponents = lunarCalendar.dateComponents([.month, .day], from: item.date)
            if let lunarMonth = lunarComponents.month, let lunarDay = lunarComponents.day {
                for yearOffset in 0..<3 {
                    if let targetYearDate = solarCalendar.date(byAdding: .year, value: yearOffset, to: Date()),
                       let lunarDate = getLunarDateInYear(year: targetYearDate, lunarMonth: lunarMonth, lunarDay: lunarDay, hour: timeComponents.hour ?? 9, minute: timeComponents.minute ?? 0) {
                        notificationDates.append(lunarDate)
                    }
                }
            }
        }

        for (index, date) in notificationDates.enumerated() {
            let identifier = "\(item.id.uuidString)_\(index)"
            let trigger = UNTimeIntervalNotificationTrigger(timeInterval: date.timeIntervalSinceNow, repeats: false)
            let request = UNNotificationRequest(identifier: identifier, content: content, trigger: trigger)

            UNUserNotificationCenter.current().add(request) { error in
                if let error = error {
                    print("Error scheduling lunar notification: \(error)")
                }
            }
        }
    }

    private func combineLunarDateWithTime(lunarDate: Date, hour: Int, minute: Int) -> Date? {
        let lunarCalendar = Calendar(identifier: .chinese)
        let lunarComponents = lunarCalendar.dateComponents([.year, .month, .day], from: lunarDate)

        guard let lunarYear = lunarComponents.year,
              let lunarMonth = lunarComponents.month,
              let lunarDay = lunarComponents.day else {
            return nil
        }

        var components = DateComponents()
        components.calendar = lunarCalendar
        components.year = lunarYear
        components.month = lunarMonth
        components.day = lunarDay
        components.hour = hour
        components.minute = minute

        return components.date
    }

    private func getLunarDateInYear(year: Date, lunarMonth: Int, lunarDay: Int, hour: Int, minute: Int) -> Date? {
        let solarCalendar = Calendar.current
        let lunarCalendar = Calendar(identifier: .chinese)

        let yearComponents = solarCalendar.dateComponents([.year], from: year)
        guard let targetYear = yearComponents.year else { return nil }

        var lunarComponents = DateComponents()
        lunarComponents.calendar = lunarCalendar
        lunarComponents.year = targetYear
        lunarComponents.month = lunarMonth
        lunarComponents.day = lunarDay
        lunarComponents.hour = hour
        lunarComponents.minute = minute

        return lunarComponents.date
    }

    private func nextWeekday(weekday: Int, from date: Date, hour: Int, minute: Int) -> Date? {
        let calendar = Calendar.current
        var components = calendar.dateComponents([.yearForWeekOfYear, .weekOfYear], from: date)
        components.weekday = weekday
        components.hour = hour
        components.minute = minute

        guard let result = calendar.date(from: components) else { return nil }

        if result < date {
            return calendar.date(byAdding: .weekOfYear, value: 1, to: result)
        }
        return result
    }

    private func cancelNotification(for item: MemoItem) {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [item.id.uuidString])
        for index in 0..<10 {
            UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: ["\(item.id.uuidString)_\(index)"])
        }
    }
}

// MARK: - 通知代理
class NotificationDelegate: NSObject, UNUserNotificationCenterDelegate {
    static let shared = NotificationDelegate()

    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        completionHandler([.banner, .sound, .badge])
    }

    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse,
        withCompletionHandler completionHandler: @escaping () -> Void
    ) {
        completionHandler()
    }
}
