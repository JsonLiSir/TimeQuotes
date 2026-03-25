//
//  HomeView.swift
//  TimeQuotes
//
//  Created by Claude on 2026/3/25.
//

import SwiftUI
import Combine

struct HomeView: View {
    @StateObject private var viewModel = MemoViewModel()
    @State private var selectedTab = 0
    @State private var currentTime = Date()

    private let timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                // 紧凑的日期时间展示区域
                CompactDateTimeHeader(currentTime: currentTime)
                    .padding(.horizontal)
                    .padding(.bottom, 8)

                // 自定义分段控制器
                Picker("", selection: $selectedTab) {
                    Text("待办事项").tag(0)
                    Text("已完成").tag(1)
                }
                .pickerStyle(SegmentedPickerStyle())
                .padding()

                // 任务列表
                List {
                    if selectedTab == 0 {
                        upcomingSection
                    } else {
                        completedSection
                    }
                }
                .listStyle(PlainListStyle())
            }
            .navigationTitle("时光备忘录")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(action: {
                        viewModel.showCreateSheet = true
                    }) {
                        Image(systemName: "plus.circle.fill")
                            .font(.title2)
                            .foregroundColor(.blue)
                    }
                }
            }
            .sheet(isPresented: $viewModel.showCreateSheet) {
                CreateMemoView(viewModel: viewModel)
            }
            .sheet(isPresented: $viewModel.showEditSheet) {
                if let item = viewModel.editingItem {
                    EditMemoView(viewModel: viewModel, item: item)
                }
            }
            // 提醒弹窗
            .alert(item: $viewModel.currentReminder) { reminder in
                Alert(
                    title: Text("⏰ 提醒时间到"),
                    message: Text(reminder.item.title),
                    primaryButton: .default(Text("标记完成")) {
                        viewModel.dismissReminder(completed: true)
                        withAnimation {
                            selectedTab = 1
                        }
                    },
                    secondaryButton: .cancel(Text("稍后再说")) {
                        viewModel.dismissReminder(completed: false)
                    }
                )
            }
            .onReceive(timer) { input in
                currentTime = input
            }
        }
    }

    // MARK: - 待办事项区域
    private var upcomingSection: some View {
        Section {
            let items = viewModel.upcomingItems()
            if items.isEmpty {
                emptyStateView(
                    icon: "calendar.badge.clock",
                    title: "暂无待办事项",
                    subtitle: "点击右上角 + 按钮添加新提醒"
                )
            } else {
                ForEach(items) { item in
                    MemoCard(item: item, viewModel: viewModel, onComplete: {
                        withAnimation {
                            selectedTab = 1
                        }
                    })
                        .swipeActions(edge: .trailing) {
                            // 编辑按钮
                            Button {
                                viewModel.startEditing(item)
                            } label: {
                                Label("编辑", systemImage: "pencil")
                            }
                            .tint(.blue)

                            // 删除按钮
                            Button(role: .destructive) {
                                if let index = viewModel.items.firstIndex(where: { $0.id == item.id }) {
                                    viewModel.deleteItem(at: IndexSet([index]))
                                }
                            } label: {
                                Label("删除", systemImage: "trash")
                            }
                        }
                }
            }
        }
    }

    // MARK: - 已完成区域
    private var completedSection: some View {
        Section {
            let items = viewModel.completedItems()
            if items.isEmpty {
                emptyStateView(
                    icon: "checkmark.circle",
                    title: "还没有已完成的提醒",
                    subtitle: "完成的事项会显示在这里"
                )
            } else {
                ForEach(items) { item in
                    MemoCard(item: item, viewModel: viewModel, onComplete: nil)
                        .swipeActions(edge: .trailing) {
                            // 编辑按钮
                            Button {
                                viewModel.startEditing(item)
                            } label: {
                                Label("编辑", systemImage: "pencil")
                            }
                            .tint(.blue)

                            // 删除按钮
                            Button(role: .destructive) {
                                if let index = viewModel.items.firstIndex(where: { $0.id == item.id }) {
                                    viewModel.deleteItem(at: IndexSet([index]))
                                }
                            } label: {
                                Label("删除", systemImage: "trash")
                            }
                        }
                }
            }
        }
    }

    // MARK: - 空状态视图
    private func emptyStateView(icon: String, title: String, subtitle: String) -> some View {
        VStack(spacing: 16) {
            Image(systemName: icon)
                .font(.system(size: 60))
                .foregroundColor(.gray.opacity(0.5))

            Text(title)
                .font(.title3)
                .fontWeight(.semibold)
                .foregroundColor(.primary)

            Text(subtitle)
                .font(.subheadline)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity, minHeight: 300)
        .listRowBackground(Color.clear)
    }
}

// MARK: - 紧凑日期时间头部
struct CompactDateTimeHeader: View {
    let currentTime: Date

    private var timeFormatter: DateFormatter {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.dateFormat = "HH:mm"
        return formatter
    }

    private var dateFormatter: DateFormatter {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.dateFormat = "M月d日"
        return formatter
    }

    var body: some View {
        HStack(spacing: 16) {
            // 左侧：时间
            HStack(spacing: 4) {
                Text(timeFormatter.string(from: currentTime))
                    .font(.system(size: 28, weight: .medium, design: .rounded))
                    .foregroundColor(.primary)
            }

            Divider()
                .frame(height: 24)

            // 中间：日期和星期
            VStack(alignment: .leading, spacing: 2) {
                Text(dateFormatter.string(from: currentTime))
                    .font(.subheadline)
                    .fontWeight(.medium)
                    .foregroundColor(.primary)

                Text(LunarCalendarConverter.solarToLunarString(date: currentTime))
                    .font(.caption2)
                    .foregroundColor(.orange)
            }

            Spacer()

            // 右侧：农历年份
            Text(LunarCalendarConverter.getLunarYear(date: currentTime))
                .font(.caption)
                .foregroundColor(.secondary)
                .lineLimit(1)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color(.secondarySystemBackground))
        )
    }
}

// MARK: - 任务卡片
struct MemoCard: View {
    let item: MemoItem
    @ObservedObject var viewModel: MemoViewModel
    var onComplete: (() -> Void)?

    var body: some View {
        HStack(spacing: 12) {
            // 内容区域（点击整行切换完成状态）
            VStack(alignment: .leading, spacing: 6) {
                Text(item.title)
                    .font(.body)
                    .fontWeight(.medium)
                    .foregroundColor(item.isCompleted ? .secondary : .primary)
                    .strikethrough(item.isCompleted)
                    .lineLimit(1)

                // 紧凑的时间信息行
                HStack(spacing: 8) {
                    // 日期
                    HStack(spacing: 2) {
                        Image(systemName: item.calendarType == .solar ? "sun.max" : "moon")
                            .font(.system(size: 8))
                        Text(item.displayShortDate)
                            .font(.caption2)
                    }
                    .foregroundColor(.blue)

                    Text("·")
                        .font(.caption2)
                        .foregroundColor(.secondary)

                    // 时间
                    HStack(spacing: 2) {
                        Image(systemName: "clock")
                            .font(.system(size: 8))
                        Text(item.displayReminderTime)
                            .font(.caption2)
                    }
                    .foregroundColor(.orange)

                    Text("·")
                        .font(.caption2)
                        .foregroundColor(.secondary)

                    // 重复类型
                    HStack(spacing: 2) {
                        Image(systemName: repeatIcon)
                            .font(.system(size: 8))
                        Text(item.repeatTypeShort)
                            .font(.caption2)
                    }
                    .foregroundColor(.purple)
                }
            }

            Spacer()

            // 完成状态指示器
            Image(systemName: item.isCompleted ? "checkmark.circle.fill" : "circle")
                .font(.title3)
                .foregroundColor(item.isCompleted ? .green : .gray.opacity(0.3))
        }
        .padding(.vertical, 10)
        .padding(.horizontal, 4)
        .background(Color(.systemBackground))
        .cornerRadius(8)
        .contentShape(Rectangle())
        .onTapGesture {
            withAnimation(.spring()) {
                viewModel.toggleComplete(item)
                if !item.isCompleted {
                    // 标记为完成后自动切换到已完成标签
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                        onComplete?()
                    }
                }
            }
        }
    }

    private var repeatIcon: String {
        switch item.repeatType {
        case .once:
            return "bell"
        case .weekly:
            return "arrow.2.circlepath"
        case .yearly:
            return "calendar.badge.arrow.right"
        }
    }
}

#Preview {
    HomeView()
}
