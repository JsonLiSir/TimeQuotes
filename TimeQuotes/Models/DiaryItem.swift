//
//  DiaryItem.swift
//  TimeQuotes
//
//  Created by Claude on 2026/3/25.
//

import Foundation
import SwiftUI

enum MoodType: String, CaseIterable, Identifiable, Codable {
    case happy = "开心"
    case calm = "平静"
    case tired = "疲惫"
    case sad = "难过"
    case angry = "生气"
    case excited = "兴奋"
    case neutral = "一般"

    var id: String { rawValue }

    var emoji: String {
        switch self {
        case .happy: return "😊"
        case .calm: return "😌"
        case .tired: return "😴"
        case .sad: return "😢"
        case .angry: return "😠"
        case .excited: return "🤩"
        case .neutral: return "😐"
        }
    }

    var color: String {
        switch self {
        case .happy: return "#FFD93D"
        case .calm: return "#6BCB77"
        case .tired: return "#9C9C9C"
        case .sad: return "#4D96FF"
        case .angry: return "#FF6B6B"
        case .excited: return "#FF9F45"
        case .neutral: return "#B4B4B4"
        }
    }
}

struct DiaryItem: Identifiable, Codable {
    var id = UUID()
    var title: String
    var content: String
    var mood: MoodType
    var weather: String
    var createdAt: Date
    var updatedAt: Date
    var imageData: Data?

    var displayDate: String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.dateFormat = "yyyy年MM月dd日"
        return formatter.string(from: createdAt)
    }

    var displayTime: String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.dateFormat = "HH:mm"
        return formatter.string(from: createdAt)
    }

    var displayWeekday: String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.dateFormat = "EEEE"
        return formatter.string(from: createdAt)
    }

    var previewContent: String {
        if content.count > 100 {
            return String(content.prefix(100)) + "..."
        }
        return content
    }

    var diaryImage: Image? {
        if let data = imageData, let uiImage = UIImage(data: data) {
            return Image(uiImage: uiImage)
        }
        return nil
    }
}
