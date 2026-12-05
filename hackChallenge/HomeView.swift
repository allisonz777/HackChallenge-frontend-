//
//  HomeView.swift
//  hackChallenge
//
//  Created by Allison Zhu on 12/4/26.
//

import SwiftUI

struct HomeView: View {
    
    @State var goalHr = 0
    @State var goalMin = 0
    @State var hours = 0
    @State var mins = 0
    
    @State private var weekCompleted = Array(repeating: false, count: 7)
    @State private var todayIndex = 0
    @State private var todayProgress = 0.0
    
    @State private var streakDays = 0
    @State private var completedTasks = 0
    @State private var totalTasks = 0
    
    private var progressValue: Double {
        let currentTotal = Double(hours * 60 + mins)
        let goalTotal = Double(goalHr * 60 + goalMin)

        return goalTotal > 0
            ? min(1.0, currentTotal / goalTotal)
            : 0.0
    }
    
    private func loadToday() async {
        do {
            let userId = try await UserSession.ensureUserID()

            let dashboard = try await APIService.shared.fetchDashboard(
                userID: userId
            )

            hours = dashboard.studiedSeconds / 3600
            mins = (dashboard.studiedSeconds % 3600) / 60

            goalHr = dashboard.dailyGoalMinutes / 60
            goalMin = dashboard.dailyGoalMinutes % 60

            // Weekly check bar
            weekCompleted = (0..<7).map {
                $0 < dashboard.week.count
                    ? dashboard.week[$0].studied
                    : false
            }

            todayIndex = dashboard.week.firstIndex {
                $0.date == dashboard.date
            } ?? 0

            let goalSeconds = Double(dashboard.dailyGoalMinutes * 60)
            todayProgress = goalSeconds > 0
                ? min(1, Double(dashboard.studiedSeconds) / goalSeconds)
                : 0
            
            streakDays = dashboard.streakDays

        } catch {
            print("Failed to load dashboard:", error)
        }
    }
    
    private func loadTasks() async {
        guard let userId = try? await UserSession.ensureUserID(),
              let url = URL(string: "\(AppConfig.baseURL)/api/users/\(userId)/tasks/")
        else { return }

        do {
            let (data, _) = try await URLSession.shared.data(from: url)
            let tasks = try JSONDecoder().decode(
                TasksResponse.self, from: data
            ).tasks

            totalTasks = tasks.count
            completedTasks = tasks.filter(\.completed).count

        } catch {
            print("Failed to load tasks:", error)
        }
    }
    
    var body : some View {
        VStack {
            ZStack(alignment: .topLeading) {
                RoundedRectangle(cornerRadius: 45)
                    .frame(maxWidth: .infinity, maxHeight: 450)
                    .foregroundColor(Color(UIColor.hack.red))
                    .ignoresSafeArea(edges: [.top, .horizontal])
                Text(String(format: "%d:%02d", hours, mins))
                    .font(.system(size: 165, weight: .bold, design: .rounded))
                    .foregroundColor(Color(UIColor(red: 190/255, green: 59/255, blue: 59/255, alpha: 1)))
                    .padding(.leading, 20)
                    .padding(.top, 190)
                VStack(alignment: .leading) {
                    Text("StudyBuddy")
                        .foregroundColor(.white)
                        .font(.system(size: 20, weight: .bold, design: .rounded))
                        .padding(.bottom, 30)
                    Text(Date.now, style: .date)
                        .font(.system(size: 15, weight: .bold, design: .rounded))
                        .foregroundColor(Color(UIColor.hack.gray))
                    Text("Time to")
                        .foregroundColor(.white)
                        .font(.system(size: 35, weight: .bold, design: .rounded))
                    Text("LOCK IN")
                        .foregroundColor(.white)
                        .font(.system(size: 55, weight: .bold, design: .rounded))
                        .padding(.bottom, 45)
                    Text("\(hours)H \(mins)m")
                        .foregroundColor(.white)
                        .font(.system(size: 50, weight: .bold, design: .rounded))
                    Text("of your \(goalHr)H \(goalMin)m goal")
                        .foregroundColor(.white)
                        .font(.system(size: 20, weight: .bold, design: .rounded))
                    ProgressView(value: progressValue)
                        .tint(.white)
                }
                .padding(.leading, 40)
                .padding(.trailing, 160)
                Image("computerbear")
                    .resizable()
                    .frame(width: 170, height: 170)
                    .padding(.leading, 250)
                    .padding(.top, 290)
            }
            Text("This week")
                .foregroundColor(.black)
                .font(.system(size: 20, weight: .bold, design: .rounded))
                .padding(.trailing, 245)
            WeekCheckBar(
                completed: weekCompleted,
                todayIndex: todayIndex,
                todayProgress: todayProgress
            )
            .padding(.horizontal, 30)
            .padding(.top, 20)
            HStack {
                HStack(spacing: 8) {
                    Image(systemName: "checkmark.square")
                        .font(.system(size: 20, weight: .medium))

                    Text("\(completedTasks) tasks complete")
                        .font(.system(size: 20, weight: .semibold))
                }
                .foregroundColor(.white)
                .padding(.horizontal, 18)
                .padding(.vertical, 10)
                .background(Color(UIColor.hack.red))
                .clipShape(Capsule())
                .padding(.trailing, 40)
                HStack(spacing: 8) {
                    Image(systemName: "flame")
                        .font(.system(size: 20, weight: .medium))

                    Text("\(streakDays)")
                        .font(.system(size: 20, weight: .semibold))
                }
                .foregroundColor(Color(UIColor.hack.red))
                .padding(.horizontal, 18)
                .padding(.vertical, 10)
                .background(Color.white)
                .clipShape(Capsule())
            }
            .padding(.top, 20)
            Spacer()
        }
        .background(Color(UIColor.hack.background))
        .task {
            await loadToday()
            await loadTasks()
        }
    }
}

#Preview {
    HomeView()
}
