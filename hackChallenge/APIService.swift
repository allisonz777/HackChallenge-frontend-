//
//  APIService.swift
//  hackChallenge
//
//  Created by Ashley Lin on 12/5/26.
//


import Foundation

enum APIError: LocalizedError {
    case invalidURL
    case server(status: Int, message: String)

    var errorDescription: String? {
        switch self {
        case .invalidURL: return "Bad URL."
        case .server(_, let message): return message
        }
    }
}

private struct ErrorBody: Decodable { let error: String }

final class APIService {
    static let shared = APIService()

    // Deployed server. For local dev in the simulator use "http://127.0.0.1:8000"
    // (a real phone can't reach 127.0.0.1 -- that would be the phone itself).
    private let baseURL = "http://136.65.170.155:8000"

    private let decoder: JSONDecoder = {
        let d = JSONDecoder()
        d.keyDecodingStrategy = .convertFromSnakeCase
        return d
    }()

    // MARK: Core request helper

    /// Sends a request and decodes the JSON response into T.
    /// `path` must keep the trailing slash, e.g. "/api/users/1/".
    private func request<T: Decodable>(_ method: String,
                                       _ path: String,
                                       body: [String: Any]? = nil) async throws -> T {
        guard let url = URL(string: baseURL + path) else { throw APIError.invalidURL }

        var req = URLRequest(url: url)
        req.httpMethod = method
        if let body {
            req.setValue("application/json", forHTTPHeaderField: "Content-Type")
            req.httpBody = try JSONSerialization.data(withJSONObject: body)
        }

        let (data, response) = try await URLSession.shared.data(for: req)
        guard let http = response as? HTTPURLResponse else { throw URLError(.badServerResponse) }

        // The server labels responses text/html, so just check the status code and decode.
        guard (200..<300).contains(http.statusCode) else {
            let message = (try? JSONDecoder().decode(ErrorBody.self, from: data))?.error ?? "Unexpected error"
            throw APIError.server(status: http.statusCode, message: message)
        }
        return try decoder.decode(T.self, from: data)
    }

    // MARK: Endpoints

    func createUser(name: String,
                    timezone: String = TimeZone.current.identifier,
                    dailyGoalMinutes: Int = 120) async throws -> Profile {
        try await request("POST", "/api/users/",
                          body: ["name": name,
                                 "timezone": timezone,
                                 "daily_goal_minutes": dailyGoalMinutes])
    }

    func fetchProfile(userID: Int) async throws -> Profile {
        try await request("GET", "/api/users/\(userID)/")
    }

    func updateGoal(userID: Int, minutes: Int) async throws -> Profile {
        try await request("POST", "/api/users/\(userID)/goal/",
                          body: ["daily_goal_minutes": minutes])
    }

    func fetchDashboard(userID: Int) async throws -> Dashboard {
        try await request("GET", "/api/users/\(userID)/dashboard/")
    }
}
