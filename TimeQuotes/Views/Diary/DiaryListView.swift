//
//  DiaryListView.swift
//  TimeQuotes
//
//  Created by Claude on 2026/3/25.
//

import SwiftUI

struct DiaryListView: View {
    @StateObject private var viewModel = DiaryViewModel()

    var body: some View {
        NavigationView {
            List {
                if viewModel.diaries.isEmpty {
                    emptyStateView
                } else {
                    ForEach(viewModel.diaries) { diary in
                        NavigationLink(destination: DiaryDetailView(diary: diary, viewModel: viewModel)) {
                            DiaryCard(diary: diary)
                        }
                        .swipeActions(edge: .trailing) {
                            Button(role: .destructive) {
                                viewModel.deleteDiary(diary)
                            } label: {
                                Label("删除", systemImage: "trash")
                            }
                        }
                    }
                }
            }
            .listStyle(PlainListStyle())
            .navigationTitle("日记")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(action: {
                        viewModel.showCreateSheet = true
                    }) {
                        Image(systemName: "square.and.pencil")
                            .font(.title2)
                            .foregroundColor(.blue)
                    }
                }
            }
            .sheet(isPresented: $viewModel.showCreateSheet) {
                CreateDiaryView(viewModel: viewModel)
            }
            .sheet(isPresented: $viewModel.showEditSheet) {
                if let diary = viewModel.editingDiary {
                    EditDiaryView(viewModel: viewModel, diary: diary)
                }
            }
        }
    }

    private var emptyStateView: some View {
        VStack(spacing: 16) {
            Image(systemName: "book.closed")
                .font(.system(size: 60))
                .foregroundColor(.gray.opacity(0.5))

            Text("还没有日记")
                .font(.title3)
                .fontWeight(.semibold)
                .foregroundColor(.primary)

            Text("点击右上角按钮开始记录生活")
                .font(.subheadline)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity, minHeight: 400)
        .listRowBackground(Color.clear)
    }
}

struct DiaryCard: View {
    let diary: DiaryItem

    var body: some View {
        HStack(spacing: 12) {
            // 左侧：日期
            VStack(spacing: 2) {
                Text(dayString)
                    .font(.title2)
                    .fontWeight(.bold)
                    .foregroundColor(.primary)

                Text(monthString)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            .frame(width: 50)

            Divider()
                .frame(height: 40)

            // 中间：内容
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    if !diary.title.isEmpty {
                        Text(diary.title)
                            .font(.headline)
                            .lineLimit(1)
                    } else {
                        Text("无标题")
                            .font(.headline)
                            .foregroundColor(.secondary)
                            .lineLimit(1)
                    }

                    Spacer()

                    Text(diary.mood.emoji)
                        .font(.title3)
                }

                Text(diary.previewContent)
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                    .lineLimit(2)

                HStack(spacing: 8) {
                    if !diary.weather.isEmpty {
                        Label(diary.weather, systemImage: "cloud.sun")
                            .font(.caption2)
                            .foregroundColor(.gray)
                    }

                    if diary.imageData != nil {
                        Image(systemName: "photo")
                            .font(.caption2)
                            .foregroundColor(.blue)
                    }
                }
            }
        }
        .padding(.vertical, 8)
    }

    private var dayString: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "d"
        return formatter.string(from: diary.createdAt)
    }

    private var monthString: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "M月"
        return formatter.string(from: diary.createdAt)
    }
}

#Preview {
    DiaryListView()
}
