//
//  DiaryDetailView.swift
//  TimeQuotes
//
//  Created by Claude on 2026/3/25.
//

import SwiftUI

struct DiaryDetailView: View {
    let diary: DiaryItem
    @ObservedObject var viewModel: DiaryViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var showEditSheet = false
    @State private var showDeleteAlert = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                // 头部信息
                headerView

                Divider()

                // 图片
                if let diaryImage = diary.diaryImage {
                    diaryImage
                        .resizable()
                        .scaledToFill()
                        .frame(maxWidth: .infinity)
                        .frame(height: 250)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                }

                // 日记内容
                Text(diary.content)
                    .font(.body)
                    .lineSpacing(6)
                    .foregroundColor(.primary)

                Spacer(minLength: 40)
            }
            .padding()
        }
        .navigationTitle("日记详情")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Menu {
                    Button {
                        showEditSheet = true
                    } label: {
                        Label("编辑", systemImage: "pencil")
                    }

                    Button(role: .destructive) {
                        showDeleteAlert = true
                    } label: {
                        Label("删除", systemImage: "trash")
                    }
                } label: {
                    Image(systemName: "ellipsis.circle")
                        .font(.title3)
                }
            }
        }
        .sheet(isPresented: $showEditSheet) {
            EditDiaryView(viewModel: viewModel, diary: diary)
        }
        .alert("确认删除", isPresented: $showDeleteAlert) {
            Button("取消", role: .cancel) { }
            Button("删除", role: .destructive) {
                viewModel.deleteDiary(diary)
                dismiss()
            }
        } message: {
            Text("确定要删除这篇日记吗？此操作无法撤销。")
        }
    }

    private var headerView: some View {
        VStack(alignment: .leading, spacing: 12) {
            // 日期和心情
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(diary.displayDate)
                        .font(.title2)
                        .fontWeight(.bold)

                    Text(diary.displayWeekday)
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }

                Spacer()

                // 心情表情
                VStack(spacing: 4) {
                    Text(diary.mood.emoji)
                        .font(.system(size: 48))

                    Text(diary.mood.rawValue)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }

            // 时间和天气
            HStack(spacing: 16) {
                Label(diary.displayTime, systemImage: "clock")
                    .font(.caption)
                    .foregroundColor(.gray)

                if !diary.weather.isEmpty {
                    Label(diary.weather, systemImage: "cloud.sun")
                        .font(.caption)
                        .foregroundColor(.gray)
                }

                Spacer()
            }

            // 标题
            if !diary.title.isEmpty {
                Text(diary.title)
                    .font(.title3)
                    .fontWeight(.semibold)
                    .padding(.top, 8)
            }
        }
    }
}

#Preview {
    NavigationView {
        DiaryDetailView(
            diary: DiaryItem(
                title: "美好的一天",
                content: "今天天气真好，去公园散步看到了很多花。心情非常愉快！",
                mood: .happy,
                weather: "晴天 24°C",
                createdAt: Date(),
                updatedAt: Date()
            ),
            viewModel: DiaryViewModel()
        )
    }
}
