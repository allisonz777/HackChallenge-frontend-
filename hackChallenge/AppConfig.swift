//
//  AppConfig.swift
//  hackChallenge
//
//  Created by Ashley Lin on 12/5/26.
//


import Foundation

enum AppConfig {
    // Deployed server. For local dev in the simulator: "http://127.0.0.1:8000"
    static let baseURL = "http://136.65.170.155:8000"
}

@MainActor
enum UserSession {
    private static let key = "studybuddy.userID"
    private static var creating: Task<Int, Error>?

    /// The user ID saved on this phone, if we've created one already.
    static var storedUserID: Int? {
        let id = UserDefaults.standard.integer(forKey: key)   // 0 if missing
        return id > 0 ? id : nil
    }

    static func clear() {
        UserDefaults.standard.removeObject(forKey: key)
    }

    /// Returns the saved user ID, or creates a user on the server the first time.
    /// Safe to call from several screens at once: only one user gets created.
    static func ensureUserID() async throws -> Int {
        if let id = storedUserID { return id }
        if let creating { return try await creating.value }

        let task = Task { () -> Int in
            // TODO: ask for the real name (onboarding) instead of "Guest"
            let profile = try await APIService.shared.createUser(name: "Guest")
            UserDefaults.standard.set(profile.id, forKey: key)
            return profile.id
        }
        creating = task
        defer { creating = nil }
        return try await task.value
    }
}
