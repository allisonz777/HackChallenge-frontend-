//
//  ProfileViewModel.swift
//  hackChallenge
//
//  Created by Ashley Lin on 12/5/26.
//
import SwiftUI
import Combine

@MainActor
final class ProfileViewModel: ObservableObject {
    // Everything the view displays
    @Published var username = "Guest"
    @Published var totalHoursFocused = 0
    @Published var streakDays = 0
    @Published var dailyGoalMinutes = 60
    @Published var hoursThisWeek = 0.0
    @Published var weekCompleted: [Bool] = Array(repeating: false, count: 7) // Mon...Sun
    @Published var todayIndex = 0
    @Published var todayProgress = 0.0          // 0...1, studied today / daily goal
    @Published var errorMessage: String?

    private var savedGoalMinutes = 60
    private let api = APIService.shared
    private let userIDKey = "studybuddy.userID"

    // The server gives us an ID when we create a user; we save it on the phone
    // so we reuse the same user every launch.
    private var storedUserID: Int? {
        let id = UserDefaults.standard.integer(forKey: userIDKey)   // 0 if missing
        return id > 0 ? id : nil
    }

    // MARK: Loading

    func load(retryIfUserMissing: Bool = true) async {
        do {
            let userID = try await ensureUser()

            // run both requests in parallel
            async let profile = api.fetchProfile(userID: userID)
            async let dashboard = api.fetchDashboard(userID: userID)
            apply(profile: try await profile,
                  dashboard: try await dashboard)
        } catch APIError.server(let status, _) where status == 404 && retryIfUserMissing {
            // saved user no longer exists on the server (e.g. DB was reset): make a new one
            UserDefaults.standard.removeObject(forKey: userIDKey)
            await load(retryIfUserMissing: false)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func ensureUser() async throws -> Int {
        if let id = storedUserID { return id }
        // TODO: ask for the real name (onboarding) instead of "Guest"
        let profile = try await api.createUser(name: "Guest")
        UserDefaults.standard.set(profile.id, forKey: userIDKey)
        return profile.id
    }

    private func apply(profile: Profile, dashboard: Dashboard) {
        username = profile.name
        dailyGoalMinutes = profile.dailyGoalMinutes
        savedGoalMinutes = profile.dailyGoalMinutes

        let sessions = profile.sessions ?? []
        totalHoursFocused = sessions.reduce(0) { $0 + $1.durationSeconds } / 3600

        streakDays = dashboard.streakDays

        // `studied` = any study time that day. Use `goalMet` instead if you only
        // want a check when the daily goal was reached.
        weekCompleted = (0..<7).map { $0 < dashboard.week.count ? dashboard.week[$0].studied : false }
        hoursThisWeek = Double(dashboard.week.reduce(0) { $0 + $1.studiedSeconds }) / 3600
        todayIndex = dashboard.week.firstIndex { $0.date == dashboard.date } ?? 0

        let goalSeconds = Double(dashboard.dailyGoalMinutes * 60)
        todayProgress = goalSeconds > 0 ? min(1, Double(dashboard.studiedSeconds) / goalSeconds) : 0
    }

    // MARK: Goal

    /// "3" for 180 minutes, "1.5" for 90 minutes
    var goalLabel: String {
        let hours = Double(dailyGoalMinutes) / 60
        return hours.truncatingRemainder(dividingBy: 1) == 0
            ? String(Int(hours))
            : String(format: "%.1f", hours)
    }

    func incrementGoal() { dailyGoalMinutes = min(720, dailyGoalMinutes + 30) }
    func decrementGoal() { dailyGoalMinutes = max(30, dailyGoalMinutes - 30) }

    /// Called when the user taps the checkmark after editing.
    func saveGoal() async {
        guard let userID = storedUserID, dailyGoalMinutes != savedGoalMinutes else { return }
        do {
            let updated = try await api.updateGoal(userID: userID, minutes: dailyGoalMinutes)
            savedGoalMinutes = updated.dailyGoalMinutes
            await load()   // goal changes affect dashboard comparisons, so refresh
        } catch {
            dailyGoalMinutes = savedGoalMinutes   // put the old value back
            errorMessage = error.localizedDescription
        }
    }
}
