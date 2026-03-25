//
//  MemoItem.swift
//  TimeQuotes
//
//  Created by Claude on 2026/3/25.
//

import Foundation

enum CalendarType: String, CaseIterable, Identifiable, Codable {
    case solar = "阳历"
    case lunar = "农历"

    var id: String { rawValue }
}

enum RepeatType: String, CaseIterable, Identifiable, Codable {
    case once = "提醒一次"
    case weekly = "每周提醒"
    case yearly = "每年提醒"

    var id: String { rawValue }
}

struct MemoItem: Identifiable, Codable {
    var id = UUID()
    var title: String
    var calendarType: CalendarType
    var date: Date
    var reminderTime: Date
    var repeatType: RepeatType
    var isCompleted: Bool = false
    var createdAt: Date = Date()

    var displayDate: String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_CN")

        switch calendarType {
        case .solar:
            formatter.dateFormat = "yyyy年MM月dd日"
            return formatter.string(from: date)
        case .lunar:
            return LunarCalendarConverter.solarToLunarString(date: date)
        }
    }

    var displayShortDate: String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_CN")

        switch calendarType {
        case .solar:
            formatter.dateFormat = "M/d"
            return formatter.string(from: date)
        case .lunar:
            let lunarString = LunarCalendarConverter.solarToLunarString(date: date)
            // 简化为 "二月廿六" -> "2/26" 格式
            return lunarString.replacingOccurrences(of: "农历", with: "")
                .replacingOccurrences(of: "月", with: "/")
                .replacingOccurrences(of: "正", with: "1")
                .replacingOccurrences(of: "二", with: "2")
                .replacingOccurrences(of: "三", with: "3")
                .replacingOccurrences(of: "四", with: "4")
                .replacingOccurrences(of: "五", with: "5")
                .replacingOccurrences(of: "六", with: "6")
                .replacingOccurrences(of: "七", with: "7")
                .replacingOccurrences(of: "八", with: "8")
                .replacingOccurrences(of: "九", with: "9")
                .replacingOccurrences(of: "十", with: "10")
                .replacingOccurrences(of: "冬", with: "11")
                .replacingOccurrences(of: "腊", with: "12")
        }
    }

    var repeatTypeShort: String {
        switch repeatType {
        case .once:
            return "一次"
        case .weekly:
            return "每周"
        case .yearly:
            return "每年"
        }
    }

    var displayReminderTime: String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.dateFormat = "HH:mm"
        return formatter.string(from: reminderTime)
    }

    var displayRepeatType: String {
        repeatType.rawValue
    }
}

// MARK: - 农历转换器
class LunarCalendarConverter {
    static let shared = LunarCalendarConverter()

    private static let lunarMonths = ["正", "二", "三", "四", "五", "六", "七", "八", "九", "十", "冬", "腊"]
    private static let lunarDays = [
        "初一", "初二", "初三", "初四", "初五", "初六", "初七", "初八", "初九", "初十",
        "十一", "十二", "十三", "十四", "十五", "十六", "十七", "十八", "十九", "二十",
        "廿一", "廿二", "廿三", "廿四", "廿五", "廿六", "廿七", "廿八", "廿九", "三十"
    ]
    private static let heavenlyStems = ["甲", "乙", "丙", "丁", "戊", "己", "庚", "辛", "壬", "癸"]
    private static let earthlyBranches = ["子", "丑", "寅", "卯", "辰", "巳", "午", "未", "申", "酉", "戌", "亥"]
    private static let zodiacAnimals = ["鼠", "牛", "虎", "兔", "龙", "蛇", "马", "羊", "猴", "鸡", "狗", "猪"]

    static func solarToLunarString(date: Date) -> String {
        let calendar = Calendar(identifier: .chinese)
        let components = calendar.dateComponents([.year, .month, .day], from: date)

        guard let month = components.month, let day = components.day else {
            return "农历日期"
        }

        let monthIndex = max(0, min(month - 1, lunarMonths.count - 1))
        let dayIndex = max(0, min(day - 1, lunarDays.count - 1))

        return "农历\(lunarMonths[monthIndex])月\(lunarDays[dayIndex])"
    }

    static func getLunarYear(date: Date) -> String {
        let calendar = Calendar(identifier: .chinese)
        let components = calendar.dateComponents([.year], from: date)

        guard let year = components.year else {
            return ""
        }

        let stemIndex = (year - 1) % 10
        let branchIndex = (year - 1) % 12

        return "\(heavenlyStems[stemIndex])\(earthlyBranches[branchIndex])年 (\(zodiacAnimals[branchIndex]))"
    }

    static func lunarToSolar(year: Int, month: Int, day: Int) -> Date? {
        var components = DateComponents()
        components.year = year
        components.month = month
        components.day = day
        components.calendar = Calendar(identifier: .chinese)

        return components.date
    }
}
