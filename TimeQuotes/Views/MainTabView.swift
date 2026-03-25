//
//  MainTabView.swift
//  TimeQuotes
//
//  Created by Claude on 2026/3/25.
//

import SwiftUI

struct MainTabView: View {
    @State private var selectedTab = 0

    var body: some View {
        TabView(selection: $selectedTab) {
            HomeView()
                .tabItem {
                    Label("备忘录", systemImage: "checklist")
                }
                .tag(0)

            DiaryListView()
                .tabItem {
                    Label("日记", systemImage: "book.closed")
                }
                .tag(1)
        }
        .accentColor(.blue)
    }
}

#Preview {
    MainTabView()
}
