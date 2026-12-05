//
//  ProfileView.swift
//  hackChallenge
//
//  Created by Allison Zhu on 11/28/26.
//
import SwiftUI

// Mark: - Models

struct TrophyItem: Identifiable {
    let id = UUID()
    let title: String
    let systemImage: String?
    let numberText: String?
    let isUnlocked: Bool
    let isHighlighted: Bool
    let progress: Double? // e.g. 0...1, for partial ring like "10+ Friends"
    
}

//Mark: - Profile

struct ProfileView: View {
    @State private var username: String = "Guest"
    @State private var totalHoursFocused: Int = 0
    @State private var streakDays: Int = 0
    @State private var completedQuests: Int = 0
    @State private var dailyGoalHours: Int = 1
    @State private var hoursThisWeek: Double = 0
    @State private var weekCompleted: [Bool] = Array(repeating: false, count: 7) // Mon...Sun
    @State private var isEditingGoal = false
    
    //colors
    private let red = Color(UIColor.hack.red)
    private let grey = Color(UIColor.hack.grey)
    private let border = Color(UIColor.hack.border)
    
    private let trophyColumns = Array(repeating: GridItem(.flexible(), spacing: 16), count: 3)
        
    private let trophies: [TrophyItem] = [
        TrophyItem(title: "Library\nRegular", systemImage: "book", numberText: nil, isUnlocked: true, isHighlighted: false, progress: nil),
        TrophyItem(title: "5-day\nstreak", systemImage: "flame", numberText: nil, isUnlocked: true, isHighlighted: true, progress: nil),
        // replaces the old "10+ Friends" trophy
        TrophyItem(title: "Task\nCrusher", systemImage: "checkmark.circle", numberText: nil, isUnlocked: true, isHighlighted: false, progress: 0.65),
        TrophyItem(title: "2hr focus\ntime", systemImage: nil, numberText: "3", isUnlocked: true, isHighlighted: false, progress: nil),
        TrophyItem(title: "Early\nBird", systemImage: "lock", numberText: nil, isUnlocked: false, isHighlighted: false, progress: nil),
        TrophyItem(title: "Night\nOwl", systemImage: "lock", numberText: nil, isUnlocked: false, isHighlighted: false, progress: nil)
    ]
    
    private var todayIndex: Int {
        (Calendar.current.component(.weekday, from: Date()) + 5) % 7
    }
    
    var body : some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 24) {
                header
                statsBar
                weekSection
                trophySection
                goal
            }
            .padding(.horizontal, 24)
            .padding(.top, 24)
            .padding(.bottom, 100) // clear space for the tab bar in ContentView
        }
        .background(Color(UIColor.hack.background).ignoresSafeArea())
    }
    
    
    //Mark: Header
    
    private var header: some View{
        HStack (spacing: 24) {
            //profile picture
            Image("Ellipse 29")
                .resizable()
                .scaledToFill()
                .frame(width: 112, height: 112)
                .clipShape(Circle())
                .overlay(Circle().stroke(Color.white, lineWidth: 4))
            //name
            Text(username)
                .font(.system(size: 34, weight: .semibold))
                .foregroundStyle(.black)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
            
            Spacer(minLength: 0)
        }
    }
    
    
    //Mark: Stats
    private var statsBar: some View{
        VStack(spacing: 0){
            Divider().background(border)
            HStack(spacing: 0) {
                statCell(value: "\(totalHoursFocused) h", label: "focused")
                Divider().frame(height: 48).background(border)
                statCell(value: "\(streakDays) days", label: "streak")
                Divider().frame(height: 48).background(border)
                statCell(value: "\(completedQuests)", label: "quest")
            }
            Divider().background(border)
        }
    }
    
    private func statCell(value: String, label: String) -> some View {
        VStack(spacing: 2) {
            Text(value)
                .font(.system(size: 20, weight: .semibold))
                .foregroundStyle(.black)
            Text(label)
                .font(.system(size: 13))
                .foregroundStyle(grey)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 10)
    }
    
    
    //Mark: this week
    private var weekSection: some View{
        VStack(alignment: .leading, spacing: 16) {
            HStack{
                Text("This week")
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(red)
                Spacer()
                Text(String(format:"%.1f h", hoursThisWeek))
                    .font(.title3.italic())
                    .foregroundStyle(grey)
            }
            WeekCheckBar(completed: weekCompleted, todayIndex: todayIndex)
            //week checkbar here
        }
    }
    
    
    //Mark: Trophies
    private var trophySection: some View {
        VStack(alignment: .leading, spacing: 16) {
            Label("Trophies", systemImage: "trophy")
                .font(.title3.weight(.semibold))
                .foregroundStyle(red)
            
            LazyVGrid(columns: trophyColumns, spacing: 18) {
                ForEach(trophies) { trophy in
                    TrophyBadgeView(trophy: trophy, red: red, border: border)
                }
            }
        }
    }
    
    //Mark: Goal
    private var goal: some View {
        VStack(spacing: 0) {
            Divider().background(border)
            HStack(spacing: 12) {
                Image(systemName: "target")
                    .frame(width: 32, height: 32)
                Text("Goal")
                    .font(.headline)
                
                Spacer()
                
                if isEditingGoal {
                    // - [ 3 ] + hr/day
                    HStack(spacing: 10) {
                        Button {
                            if dailyGoalHours > 1 { dailyGoalHours -= 1 }
                        } label: {
                            Image(systemName: "minus.circle")
                        }
                        Text("\(dailyGoalHours)")
                            .font(.headline)
                            .frame(minWidth: 24)
                            .padding(.vertical, 4)
                            .padding(.horizontal, 6)
                            .background(Color.white)
                            .clipShape(RoundedRectangle(cornerRadius: 8))
                            .overlay(RoundedRectangle(cornerRadius: 8).stroke(red, lineWidth: 1))
                        Button {
                            if dailyGoalHours < 12 { dailyGoalHours += 1 }
                        } label: {
                            Image(systemName: "plus.circle")
                        }
                        Text("hr/day")
                            .font(.headline)
                    }
                } else {
                    Text("\(dailyGoalHours) hr/day")
                        .font(.headline)
                }
                
                // pencil <-> checkmark toggles edit mode
                Button {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        isEditingGoal.toggle()
                    }
                } label: {
                    Image(systemName: isEditingGoal ? "checkmark" : "pencil.line")
                        .frame(width: 32, height: 32)
                }
            }
            .foregroundStyle(red)
            .padding(.vertical, 12)
        }
    }
}

//Mark: - Week check bar
struct WeekCheckBar: View {
    let completed: [Bool]        // 7 entries, Mon...Sun
    let todayIndex: Int
    var todayProgress: Double = 0.5   // TODO: hours today / goal
    
    private let red = Color(UIColor.hack.red)
    private let grey = Color(UIColor.hack.grey)
    private let labels = ["M", "T", "W", "T", "F", "S", "S"]
    private let dot: CGFloat = 28
    
    var body: some View {
        VStack(spacing: 8) {
            // day letters
            HStack(spacing: 0) {
                ForEach(0..<7, id: \.self) { i in
                    Text(labels[i])
                        .font(.system(size: 13))
                        .foregroundStyle(grey)
                        .frame(width: dot)
                    if i < 6 { Spacer(minLength: 0) }
                }
            }
            // dots + connecting lines
            HStack(spacing: 0) {
                ForEach(0..<7, id: \.self) { i in
                    dayDot(i)
                    if i < 6 {
                        Rectangle()
                            .fill(red.opacity(i < todayIndex ? 1 : 0.2))
                            .frame(height: 2)
                            .frame(maxWidth: .infinity)
                    }
                }
            }
        }
    }
    
    @ViewBuilder
    private func dayDot(_ i: Int) -> some View {
        if i == todayIndex && !completed[i] {
            // today, in progress
            ZStack {
                Circle().fill(red.opacity(0.12))
                Circle()
                    .trim(from: 0, to: todayProgress)
                    .stroke(red, style: StrokeStyle(lineWidth: 2.5, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                Circle().fill(red).frame(width: 5, height: 5)
            }
            .frame(width: dot, height: dot)
        } else if completed[i] {
            Circle()
                .fill(red)
                .frame(width: dot, height: dot)
                .overlay(
                    Image(systemName: "checkmark")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(.white)
                )
        } else {
            Circle()
                .strokeBorder(red.opacity(0.25), style: StrokeStyle(lineWidth: 1.5, dash: [3, 3]))
                .frame(width: dot, height: dot)
        }
    }
}

//Mark: - Trophy Badge
struct TrophyBadgeView: View {
    let trophy: TrophyItem
    let red: Color
    let border: Color

    private var contentColor: Color {
        if !trophy.isUnlocked { return border }
        return trophy.isHighlighted ? .white : red
    }

    var body: some View {
        ZStack {
            // background
            Circle()
                .fill(trophy.isHighlighted ? red : (trophy.isUnlocked ? Color.white : .clear))
                .shadow(color: .black.opacity(trophy.isUnlocked ? 0.12 : 0), radius: 6, y: 3)

            // locked: dashed ring
            if !trophy.isUnlocked {
                Circle()
                    .strokeBorder(border, style: StrokeStyle(lineWidth: 6, dash: [3, 4]))
            }

            // partial progress ring
            if let progress = trophy.progress {
                Circle()
                    .trim(from: 0, to: progress)
                    .stroke(red, style: StrokeStyle(lineWidth: 4, lineCap: .butt))
                    .rotationEffect(.degrees(-90))
                    .padding(2)
            }

            VStack(spacing: 4) {
                if let number = trophy.numberText {
                    Text(number)
                        .font(.system(size: 34, weight: .bold))
                } else if let icon = trophy.systemImage {
                    Image(systemName: icon)
                        .font(.system(size: 26, weight: .light))
                }
                Text(trophy.title)
                    .font(.system(size: 12, weight: .medium))
                    .multilineTextAlignment(.center)
            }
            .foregroundStyle(contentColor)
        }
        .aspectRatio(1, contentMode: .fit)
        .frame(maxWidth: 96)
    }
}


#Preview {
    ContentView()
}

