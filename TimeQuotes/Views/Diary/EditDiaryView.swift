//
//  EditDiaryView.swift
//  TimeQuotes
//
//  Created by Claude on 2026/3/25.
//

import SwiftUI
import PhotosUI

struct EditDiaryView: View {
    @ObservedObject var viewModel: DiaryViewModel
    @Environment(\.dismiss) private var dismiss

    let diary: DiaryItem

    @State private var title = ""
    @State private var content = ""
    @State private var selectedMood: MoodType = .neutral
    @State private var weather = ""
    @State private var selectedImage: UIImage?
    @State private var selectedItem: PhotosPickerItem?
    @FocusState private var isTitleFocused: Bool
    @FocusState private var isContentFocused: Bool

    private var isValid: Bool {
        !content.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    init(viewModel: DiaryViewModel, diary: DiaryItem) {
        self.viewModel = viewModel
        self.diary = diary
        _title = State(initialValue: diary.title)
        _content = State(initialValue: diary.content)
        _selectedMood = State(initialValue: diary.mood)
        _weather = State(initialValue: diary.weather)
        if let imageData = diary.imageData, let uiImage = UIImage(data: imageData) {
            _selectedImage = State(initialValue: uiImage)
        }
    }

    var body: some View {
        NavigationView {
            Form {
                // MARK: - 心情选择
                Section(header: Text("今天的心情")) {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 16) {
                            ForEach(MoodType.allCases) { mood in
                                MoodButton(
                                    mood: mood,
                                    isSelected: selectedMood == mood,
                                    action: { selectedMood = mood }
                                )
                            }
                        }
                        .padding(.vertical, 8)
                    }
                }

                // MARK: - 天气
                Section(header: Text("天气")) {
                    TextField("例如：晴天 24°C", text: $weather)
                        .focused($isTitleFocused)
                }

                // MARK: - 标题
                Section(header: Text("标题（可选）")) {
                    TextField("给今天起个标题", text: $title)
                        .focused($isTitleFocused)
                }

                // MARK: - 图片
                Section(header: Text("添加图片")) {
                    if let selectedImage {
                        ZStack(alignment: .topTrailing) {
                            Image(uiImage: selectedImage)
                                .resizable()
                                .scaledToFill()
                                .frame(maxWidth: .infinity)
                                .frame(height: 200)
                                .clipShape(RoundedRectangle(cornerRadius: 12))

                            Button {
                                self.selectedImage = nil
                                self.selectedItem = nil
                            } label: {
                                Image(systemName: "xmark.circle.fill")
                                    .font(.title2)
                                    .foregroundColor(.white)
                                    .shadow(radius: 2)
                            }
                            .padding(8)
                        }
                    } else {
                        PhotosPicker(selection: $selectedItem, matching: .images) {
                            HStack {
                                Image(systemName: "photo")
                                    .font(.title2)
                                Text("选择图片")
                            }
                            .foregroundColor(.blue)
                            .frame(maxWidth: .infinity, minHeight: 100)
                            .background(Color.blue.opacity(0.1))
                            .cornerRadius(12)
                        }
                        .onChange(of: selectedItem) { _, newItem in
                            Task {
                                if let data = try? await newItem?.loadTransferable(type: Data.self) {
                                    if let uiImage = UIImage(data: data) {
                                        selectedImage = uiImage
                                    }
                                }
                            }
                        }
                    }
                }

                // MARK: - 内容
                Section(header: Text("日记内容")) {
                    TextEditor(text: $content)
                        .frame(minHeight: 200)
                        .focused($isContentFocused)
                }
            }
            .navigationTitle("编辑日记")
            .navigationBarTitleDisplayMode(.inline)
            // 点击空白区域收起键盘
            .onTapGesture {
                isTitleFocused = false
                isContentFocused = false
            }
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("取消") {
                        dismiss()
                    }
                }

                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("保存") {
                        updateDiary()
                    }
                    .disabled(!isValid)
                    .fontWeight(.semibold)
                }
            }
        }
    }

    private func updateDiary() {
        var imageData: Data?
        if let selectedImage {
            imageData = selectedImage.jpegData(compressionQuality: 0.8)
        }

        let updatedDiary = DiaryItem(
            id: diary.id,
            title: title.trimmingCharacters(in: .whitespacesAndNewlines),
            content: content.trimmingCharacters(in: .whitespacesAndNewlines),
            mood: selectedMood,
            weather: weather.trimmingCharacters(in: .whitespacesAndNewlines),
            createdAt: diary.createdAt,
            updatedAt: Date(),
            imageData: imageData
        )

        viewModel.updateDiary(updatedDiary)
        dismiss()
    }
}

#Preview {
    EditDiaryView(
        viewModel: DiaryViewModel(),
        diary: DiaryItem(
            title: "测试日记",
            content: "这是日记内容",
            mood: .happy,
            weather: "晴天",
            createdAt: Date(),
            updatedAt: Date()
        )
    )
}
