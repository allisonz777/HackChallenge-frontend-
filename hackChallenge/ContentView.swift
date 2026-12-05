//
//  ContentView.swift
//  hackChallenge
//
//  Created by Allison Zhu on 11/28/26.
//

import SwiftUI

struct ContentView: View {
    
    @State private var selectedTab: Int = 0
    
    let unselectedColor = UIColor(red: 232/255, green: 116/255, blue: 116/255, alpha: 1) // Must be a UIColor
    let selectedColor = Color(red: 0.8196, green: 0.0667, blue: 0.0667)
    
    init() {
        let appearance = UITabBarAppearance()
        appearance.configureWithOpaqueBackground()
        
        appearance.stackedLayoutAppearance.normal.titleTextAttributes = [
            .foregroundColor: unselectedColor
        ]

        UITabBar.appearance().standardAppearance = appearance
        UITabBar.appearance().scrollEdgeAppearance = appearance
    }
    
    var body: some View {
        TabView (selection: $selectedTab) {
            HomeView()
                .tag(0)
                .tabItem{
                    Image(uiImage: createTabIcon(systemName: "house", isSelected: selectedTab == 0))
                    Text("Home")
                }
            MapView()
                .tag(1)
                .tabItem {
                    Image(uiImage: createTabIcon(systemName: "map", isSelected: selectedTab == 1))
                    Text("Map")
                }
            TasksView()
                .tag(2)
                .tabItem {
                    Image(uiImage: createTabIcon(systemName: "checkmark.square", isSelected: selectedTab == 2))
                    Text("Tasks")
                }
            CalendarView()
                .tag(3)
                .tabItem {
                    Image(uiImage: createTabIcon(systemName: "calendar", isSelected: selectedTab == 3))
                    Text("Calendar")
                }
            ProfileView()
                .tag(4)
                .tabItem{
                    Image(uiImage: createTabIcon(systemName: "person", isSelected: selectedTab == 4))
                    Text("Profile")
                }
        }
        .tint(selectedColor)
    }
    
    private func createTabIcon(systemName: String, isSelected: Bool) -> UIImage {
        if isSelected {
            return UIImage(systemName: systemName)!
            
        } else {
            let unselectedImage = UIImage(systemName: systemName)?
                .withTintColor(unselectedColor, renderingMode: .alwaysOriginal)
            
            return unselectedImage ?? UIImage()
        }
    }
    
}

#Preview {
    ContentView()
}
