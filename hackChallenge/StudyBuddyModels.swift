//
//  StudyBuddyModels.swift
//  hackChallenge
//
//  Created by Ashley Lin on 12/5/26.
//


import Foundation
 
struct Profile: Codable {
    let id: Int
    let name: String
    let timezone: String
    let dailyGoalMinutes: Int
    let sessions: [StudySession]?   // only present on GET /api/users/{u}/
}
 
struct StudySession: Codable, Identifiable {
    let id: Int
    let userId: Int
    let endedAt: String
    let durationSeconds: Int
    let studyDate: String
    let mode: String
}
 
struct DayStatus: Codable {
    let date: String
    let studiedSeconds: Int
    let studied: Bool
    let goalMet: Bool
}
 
struct Bear: Codable {
    let state: String
    let levelStartDays: Int
    let nextState: String?
    let nextLevelDays: Int?
}
 
struct Dashboard: Codable {
    let date: String
    let studiedSeconds: Int
    let dailyGoalMinutes: Int
    let streakDays: Int
    let bear: Bear
    let week: [DayStatus]          // Monday ... Sunday
}
 
