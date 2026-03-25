//
//  EditMemoView.swift
//  TimeQuotes
//
//  Created by Claude on 2026/3/25.
//

import SwiftUI

struct EditMemoView: View {
    @ObservedObject var viewModel: MemoViewModel
    @Environment(\.dismiss) private var dismiss

    let item: MemoItem

    @State private var title = ""
    @State private var calendarType: CalendarType = .solar
    @State private var selectedDate = Date()
    @State private var reminderTime = Date()
    @State private var repeatType: RepeatType = .once
    @FocusState private var isTitleFocused: Bool

    private var isValid: Bool {
        !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    init(viewModel: MemoViewModel, item: MemoItem) {
        self.viewModel = viewModel
        self.item = item
        _title = State(initialValue: item.title)
        _calendarType = State(initialValue: item.calendarType)
        _selectedDate = State(initialValue: item.date)
        _reminderTime = State(initialValue: item.reminderTime)
        _repeatType = State(initialValue: item.repeatType)
    }

    var body: some View {
        NavigationView {
            Form {
                // MARK: - 事项标题
                Section(header: Text("事项内容")) {
                    TextField("请输入提醒事项", text: $title)
                        .font(.body)
                        .focused($isTitleFocused)
                }

                // MARK: - 日期和时间（紧凑布局）
                Section(header: Text("提醒设置")) {
                    // 日历类型选择
                    Picker("日历类型", selection: $calendarType) {
                        ForEach(CalendarType.allCases) { type in
                            Text(type.rawValue).tag(type)
                        }
                    }
                    .pickerStyle(SegmentedPickerStyle())

                    // 日期和时间选择器（紧凑行内显示）
                    HStack(spacing: 16) {
                        // 日期选择
                        HStack(spacing: 6) {
                            Image(systemName: calendarType == .solar ? "sun.max" : "moon")
                                .foregroundColor(.blue)
                                .font(.caption)
                            DatePicker(
                                "",
                                selection: $selectedDate,
                                displayedComponents: .date
                            )
                            .datePickerStyle(CompactDatePickerStyle())
                            .environment(\.locale, Locale(identifier: "zh_CN"))
                            .labelsHidden()
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)

                        Divider()
                            .frame(height: 24)

                        // 时间选择
                        HStack(spacing: 6) {
                            Image(systemName: "clock")
                                .foregroundColor(.orange)
                                .font(.caption)
                            DatePicker(
                                "",
                                selection: $reminderTime,
                                displayedComponents: .hourAndMinute
                            )
                            .datePickerStyle(CompactDatePickerStyle())
                            .environment(\.locale, Locale(identifier: "zh_CN"))
                            .labelsHidden()
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .padding(.vertical, 4)

                    // 农历日期显示（紧凑）
                    if calendarType == .lunar {
                        HStack(spacing: 12) {
                            Label(
                                LunarCalendarConverter.solarToLunarString(date: selectedDate),
                                systemImage: "moon.fill"
                            )
                            .font(.caption)
                            .foregroundColor(.orange)

                            Text("·")
                                .foregroundColor(.secondary)

                            Text(LunarCalendarConverter.getLunarYear(date: selectedDate))
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                        .padding(.top, 4)
                    }

                    // 重复类型选择（水平紧凑布局）
                    HStack(spacing: 8) {
                        ForEach(RepeatType.allCases) { type in
                            CompactRepeatButton(
                                type: type,
                                isSelected: repeatType == type,
                                action: { repeatType = type }
                            )
                        }
                    }
                    .padding(.top, 8)
                }

                // MARK: - 预览
                Section(header: Text("预览")) {
                    VStack(alignment: .leading, spacing: 10) {
                        HStack(spacing: 8) {
                            Image(systemName: "text.alignleft")
                                .foregroundColor(.blue)
                                .font(.caption)
                            Text(title.isEmpty ? "未填写事项" : title)
                                .font(.subheadline)
                                .foregroundColor(title.isEmpty ? .secondary : .primary)
                        }

                        Divider()

                        HStack(spacing: 16) {
                            HStack(spacing: 4) {
                                Image(systemName: calendarType == .solar ? "sun.max" : "moon")
                                    .foregroundColor(.green)
                                    .font(.caption)
                                Text(formattedDate)
                                    .font(.caption)
                            }

                            HStack(spacing: 4) {
                                Image(systemName: "clock")
                                    .foregroundColor(.orange)
                                    .font(.caption)
                                Text(formattedTime)
                                    .font(.caption)
                            }

                            HStack(spacing: 4) {
                                Image(systemName: repeatIcon)
                                    .foregroundColor(.purple)
                                    .font(.caption)
                                Text(repeatType.rawValue)
                                    .font(.caption)
                            }
                        }
                        .foregroundColor(.secondary)
                    }
                    .padding(.vertical, 4)
                }
            }
            .navigationTitle("编辑提醒")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("取消") {
                        dismiss()
                    }
                }

                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("保存") {
                        updateMemo()
                    }
                    .disabled(!isValid)
                    .fontWeight(.semibold)
                }
            }
            // 点击空白区域收起键盘
            .onTapGesture {
                isTitleFocused = false
            }
        }
    }

    // MARK: - 格式化日期
    private var formattedDate: String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_CN")

        if calendarType == .solar {
            formatter.dateFormat = "MM/dd"
            return formatter.string(from: selectedDate)
        } else {
            return LunarCalendarConverter.solarToLunarString(date: selectedDate)
                .replacingOccurrences(of: "农历", with: "")
        }
    }

    // MARK: - 格式化时间
    private var formattedTime: String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.dateFormat = "HH:mm"
        return formatter.string(from: reminderTime)
    }

    // MARK: - 重复类型图标
    private var repeatIcon: String {
        switch repeatType {
        case .once:
            return "bell"
        case .weekly:
            return "arrow.2.circlepath"
        case .yearly:
            return "calendar.badge.arrow.right"
        }
    }

    // MARK: - 更新备忘录
    private func updateMemo() {
        let calendar = Calendar.current

        // 合并日期和时间
        var dateComponents = calendar.dateComponents([.year, .month, .day], from: selectedDate)
        let timeComponents = calendar.dateComponents([.hour, .minute], from: reminderTime)

        dateComponents.hour = timeComponents.hour
        dateComponents.minute = timeComponents.minute

        let finalReminderTime = calendar.date(from: dateComponents) ?? selectedDate

        let updatedItem = MemoItem(
            id: item.id,
            title: title.trimmingCharacters(in: .whitespacesAndNewlines),
            calendarType: calendarType,
            date: selectedDate,
            reminderTime: finalReminderTime,
            repeatType: repeatType,
            isCompleted: item.isCompleted,
            createdAt: item.createdAt
        )

        viewModel.updateItem(updatedItem)
        dismiss()
    }
}

#Preview {
    EditMemoView(
        viewModel: MemoViewModel(),
        item: MemoItem(
            title: "测试任务",
            calendarType: .solar,
            date: Date(),
            reminderTime: Date(),
            repeatType: .once
        )
    )
}
