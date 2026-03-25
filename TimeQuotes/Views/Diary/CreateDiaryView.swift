//
//  CreateDiaryView.swift
//  TimeQuotes
//
//  Created by Claude on 2026/3/25.
//

import SwiftUI
import PhotosUI

struct CreateDiaryView: View {
    @ObservedObject var viewModel: DiaryViewModel
    @Environment(\.dismiss) private var dismiss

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

                // MARK: - 预览
                Section(header: Text("预览")) {
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Text(selectedMood.emoji)
                                .font(.title2)
                            Text(selectedMood.rawValue)
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                        }

                        if !title.isEmpty {
                            Text(title)
                                .font(.headline)
                        }

                        Text(content.isEmpty ? "开始写日记..." : content)
                            .font(.body)
                            .foregroundColor(content.isEmpty ? .secondary : .primary)
                            .lineLimit(5)

                        if selectedImage != nil {
                            Label("已添加图片", systemImage: "photo")
                                .font(.caption)
                                .foregroundColor(.blue)
                        }
                    }
                    .padding(.vertical, 8)
                }
            }
            .navigationTitle("写日记")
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
                        saveDiary()
                    }
                    .disabled(!isValid)
                    .fontWeight(.semibold)
                }
            }
        }
    }

    private func saveDiary() {
        var imageData: Data?
        if let selectedImage {
            imageData = selectedImage.jpegData(compressionQuality: 0.8)
        }

        let newDiary = DiaryItem(
            title: title.trimmingCharacters(in: .whitespacesAndNewlines),
            content: content.trimmingCharacters(in: .whitespacesAndNewlines),
            mood: selectedMood,
            weather: weather.trimmingCharacters(in: .whitespacesAndNewlines),
            createdAt: Date(),
            updatedAt: Date(),
            imageData: imageData
        )

        viewModel.addDiary(newDiary)
        dismiss()
    }
}

struct MoodButton: View {
    let mood: MoodType
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 8) {
                Text(mood.emoji)
                    .font(.system(size: 40))

                Text(mood.rawValue)
                    .font(.caption)
                    .foregroundColor(isSelected ? .primary : .secondary)
            }
            .frame(width: 64)
            .padding(.vertical, 12)
            .background(isSelected ? Color(hex: mood.color).opacity(0.2) : Color.clear)
            .cornerRadius(12)
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(isSelected ? Color(hex: mood.color) : Color.clear, lineWidth: 2)
            )
        }
        .buttonStyle(PlainButtonStyle())
    }
}

extension Color {
    init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let a, r, g, b: UInt64
        switch hex.count {
        case 3: // RGB (12-bit)
            (a, r, g, b) = (255, (int >> 8) * 17, (int >> 4 & 0xF) * 17, (int & 0xF) * 17)
        case 6: // RGB (24-bit)
            (a, r, g, b) = (255, int >> 16, int >> 8 & 0xFF, int & 0xFF)
        case 8: // ARGB (32-bit)
            (a, r, g, b) = (int >> 24, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default:
            (a, r, g, b) = (1, 1, 1, 0)
        }

        self.init(
            .sRGB,
            red: Double(r) / 255,
            green: Double(g) / 255,
            blue:  Double(b) / 255,
            opacity: Double(a) / 255
        )
    }
}

#Preview {
    CreateDiaryView(viewModel: DiaryViewModel())
}
