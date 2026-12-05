//
//  PomodoroView.swift
//  hackChallenge
//
//  matches Figma "High fi" > "Pomodoro page (Timer)" and "Pomodoro page (Stopwatch)".
//  GET  /api/users/{id}/dashboard/   today's studied seconds (sets the bear's level)
//  POST /api/users/{id}/sessions/    saves a finished study session (✓ button, or when the timer hits 0)
//
import SwiftUI
import Combine

// MARK: - Backend models

nonisolated struct DashboardResponse: Decodable {
    let studiedSeconds: Int

    enum CodingKeys: String, CodingKey {
        case studiedSeconds = "studied_seconds"
    }
}

nonisolated struct NewSession: Encodable {
    let durationSeconds: Int
    let endedAt: String     // ISO 8601, e.g. "2026-12-04T21:30:00Z"
    let mode: String        // "timer" or "stopwatch"
    let clientId: String    // UUID, so a retry doesn't save the session twice

    enum CodingKeys: String, CodingKey {
        case mode
        case durationSeconds = "duration_seconds"
        case endedAt = "ended_at"
        case clientId = "client_id"
    }
}

// MARK: - Bear levels (from the Figma design system: by today's focus time)

enum BearLevel: Int, CaseIterable {
    case sleepy, awake, coffee, studying, graduate

    var minMinutes: Double { [0, 15, 30, 60, 120][rawValue] }
    var imageName: String { ["sleepybear", "awakebear", "coffeebear", "computerbear", "graduatedbear"][rawValue] }
    var name: String { ["Sleepy", "Awake", "Coffee", "Study mode", "Graduate"][rawValue] }
    var title: String {
        ["Bear is sleepy", "Bear is awake", "Bear is on coffee", "Bear is in study mode", "Bear graduated!"][rawValue]
    }
    var next: BearLevel? { BearLevel(rawValue: rawValue + 1) }

    static func forMinutes(_ minutes: Double) -> BearLevel {
        allCases.last { minutes >= $0.minMinutes } ?? .sleepy
    }
}

// MARK: - Design values from Figma

private enum PomodoroStyle {
    static let red = Color(UIColor.hack.red)                                   // #B31B1B
    static let background = Color(UIColor.hack.background)                    // #F6F1E9
    static let neutral = Color(red: 236/255, green: 230/255, blue: 220/255)    // #ECE6DC
    static let gray = Color(red: 199/255, green: 198/255, blue: 198/255)       // #C7C6C6

    // Inter if its font files are in the project, otherwise the system font.
    static func inter(_ size: CGFloat, _ weight: Font.Weight = .regular) -> Font {
        let name: String
        switch weight {
        case .bold: name = "Inter-Bold"
        case .semibold: name = "Inter-SemiBold"
        case .medium: name = "Inter-Medium"
        default: name = "Inter-Regular"
        }
        return UIFont(name: name, size: size) != nil
            ? .custom(name, size: size)
            : .system(size: size, weight: weight)
    }
}

// MARK: - Pomodoro page

struct PomodoroView: View {

    enum Mode: String {
        case timer, stopwatch
    }

    @Environment(\.dismiss) private var dismiss

    @State private var mode: Mode = .timer
    @State private var setMinutes = 25                // timer length, set by dragging the ring
    @State private var accumulated: TimeInterval = 0  // time counted before the last pause
    @State private var runningSince: Date?            // nil = paused / not started
    @State private var now = Date()
    @State private var todaySeconds: Double = 0       // already studied today (from the backend)
    @State private var showLevels = false
    @Namespace private var toggleSpace

    let userId = 1
    let baseURL = AppConfig.baseURL

    private let maxMinutes = 120                      // a full lap of the ring
    private let ringSize: CGFloat = 295
    private let tick = Timer.publish(every: 0.25, on: .main, in: .common).autoconnect()

    // MARK: Time math

    private var isRunning: Bool { runningSince != nil }
    private var hasStarted: Bool { isRunning || accumulated > 0 }

    private var elapsed: TimeInterval {
        accumulated + (runningSince.map { now.timeIntervalSince($0) } ?? 0)
    }

    private var remaining: TimeInterval { max(0, Double(setMinutes * 60) - elapsed) }

    private var timeText: String {
        let seconds = mode == .timer ? Int(remaining.rounded(.up)) : Int(elapsed)
        return String(format: "%02d:%02d", seconds / 60, seconds % 60)
    }

    // How much of the ring is red
    private var redFraction: Double {
        switch mode {
        case .timer:
            return remaining / Double(maxMinutes * 60)
        case .stopwatch:
            return elapsed > 0 ? elapsed.truncatingRemainder(dividingBy: 60) / 60 : 0
        }
    }

    private var bearMinutes: Double { (todaySeconds + elapsed) / 60 }
    private var level: BearLevel { BearLevel.forMinutes(bearMinutes) }
    private var levelProgress: Double {
        guard let next = level.next else { return 1 }
        return min(1, (bearMinutes - level.minMinutes) / (next.minMinutes - level.minMinutes))
    }

    // MARK: Layout

    var body: some View {
        ZStack(alignment: .top) {
            VStack(spacing: 40) {
                ZStack {
                    HStack {
                        backButton
                        Spacer()
                    }
                    .padding(.horizontal, 14)

                    modeToggle
                        .padding(.top, 15)
                }

                ring
                    .frame(width: 250, height: 250)

                controls

                Spacer(minLength: 0)
            }
            .padding(.top, -8)
            
            VStack(alignment: .leading) {
                Spacer()
                bearSection
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.bottom, 35)
        }
        .background(PomodoroStyle.background.ignoresSafeArea())
        .navigationBarBackButtonHidden(true)
        .toolbar(.hidden, for: .navigationBar)
        .onReceive(tick) { date in
            now = date
            if mode == .timer, isRunning, remaining <= 0 { finish() }
        }
        .task { await loadToday() }
        .alert("How your bear levels up", isPresented: $showLevels) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("Based on today's focus time. Resets at midnight.\n\nSleepy: 0–14 min\nAwake: 15 min\nCoffee: 30 min\nStudy mode: 1 hr\nGraduate: 2 hrs")
        }
    }

    private var backButton: some View {
        Button {
            dismiss()
        } label: {
            Image(systemName: "chevron.left")
                .font(.system(size: 18, weight: .medium))
                .foregroundStyle(PomodoroStyle.red)
                .frame(width: 39, height: 39)
                .background(Circle().fill(.white))
        }
        .accessibilityLabel("Back")
    }

    // Timer | Stopwatch pill
    private var modeToggle: some View {
        HStack(spacing: 0) {
            toggleOption(.timer, title: "Timer", width: 84)
            toggleOption(.stopwatch, title: "Stopwatch", width: 112)
        }
        .background(Capsule().fill(PomodoroStyle.neutral))
        .shadow(color: Color(red: 96/255, green: 96/255, blue: 96/255).opacity(0.25), radius: 2.3, y: 1)
        .disabled(isRunning)
    }

    private func toggleOption(_ option: Mode, title: String, width: CGFloat) -> some View {
        Text(title)
            .font(PomodoroStyle.inter(16, .semibold))
            .tracking(-0.8)
            .foregroundStyle(mode == option ? .white : .black)
            .frame(width: width, height: 41)
            .background {
                if mode == option {
                    Capsule().fill(.black)
                        .matchedGeometryEffect(id: "selected", in: toggleSpace)
                }
            }
            .contentShape(Capsule())
            .onTapGesture {
                guard mode != option else { return }
                withAnimation(.snappy) {
                    mode = option
                    reset()
                }
            }
    }

    // Dashed ring, red progress, drag knob, time in the middle
    private var ring: some View {
        let period = .pi * ringSize / 76        // 76 dashes around the ring
        let dashes = StrokeStyle(lineWidth: 9, dash: [period * 0.45, period * 0.55])
        let angle = CGFloat(redFraction) * 2 * .pi
        let radius = ringSize / 2

        return ZStack {
            Circle()
                .stroke(PomodoroStyle.gray, style: dashes)
            Circle()
                .trim(from: 0, to: redFraction)
                .stroke(PomodoroStyle.red, style: dashes)
                .rotationEffect(.degrees(-90))

            if mode == .timer {
                Circle()
                    .fill(PomodoroStyle.gray)
                    .overlay(Circle().stroke(PomodoroStyle.red, lineWidth: 2))
                    .frame(width: 27, height: 27)
                    .offset(x: radius * sin(angle), y: -radius * cos(angle))
            }

            VStack(spacing: 2) {
                if mode == .timer {
                    HStack(spacing: 4) {
                        Image(systemName: "bell")
                        Text("\(setMinutes) min")
                    }
                    .font(PomodoroStyle.inter(20))
                    .tracking(-1)
                    .foregroundStyle(PomodoroStyle.red.opacity(0.59))
                }
                Text(timeText)
                    .font(PomodoroStyle.inter(68).monospacedDigit())
                    .tracking(-3.4)
                    .foregroundStyle(PomodoroStyle.red)
                Text(mode == .timer ? (hasStarted ? "stay locked in." : "drag to set time")
                                    : "no limit. stop whenever.")
                    .font(PomodoroStyle.inter(16))
                    .tracking(-0.8)
                    .foregroundStyle(PomodoroStyle.red.opacity(0.59))
            }
        }
        .frame(width: ringSize, height: ringSize)
        .contentShape(Circle())
        .gesture(
            DragGesture(minimumDistance: 0)
                .onChanged { value in setTime(from: value.location) }
        )
        .animation(.linear(duration: 0.25), value: redFraction)
    }

    // Reset | Play/Pause | Done
    private var controls: some View {
        HStack(spacing: 38) {
            smallButton(systemName: "arrow.clockwise", label: "Reset") {
                withAnimation { reset() }
            }

            Button(action: playPause) {
                Image(systemName: isRunning ? "pause.fill" : "play.fill")
                    .font(.system(size: 40))
                    .foregroundStyle(.white)
                    .frame(width: 97, height: 97)
                    .background(Circle().fill(PomodoroStyle.red))
            }
            .accessibilityLabel(isRunning ? "Pause" : "Start")

            smallButton(systemName: "checkmark", label: "Finish and save") {
                finish()
            }
        }
    }

    private func smallButton(systemName: String, label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: 22, weight: .medium))
                .foregroundStyle(PomodoroStyle.red)
                .frame(width: 72, height: 72)
                .background(Circle().fill(.white))
        }
        .accessibilityLabel(label)
    }

    // White card + bear peeking in from the bottom right
    private var bearSection: some View {
        ZStack(alignment: .topLeading) {
            Image(level.imageName)
                .resizable()
                .scaledToFit()
                .frame(width: 213, height: 200)
                .offset(x: 175, y: 25)

            VStack(alignment: .leading, spacing: 0) {
                Text(level.title)
                    .font(PomodoroStyle.inter(16, .semibold))
                    .tracking(-0.8)
                    .foregroundStyle(.black)
                    .padding(.top, 29)

                ZStack(alignment: .leading) {
                    Capsule().fill(PomodoroStyle.red.opacity(0.3))
                    Capsule().fill(PomodoroStyle.red)
                        .frame(width: 163 * levelProgress)
                }
                .frame(width: 163, height: 5)
                .padding(.top, 13)

                HStack(alignment: .bottom) {
                    Text(level.next.map { "Next level: \($0.name)" } ?? "Max level reached")
                        .font(PomodoroStyle.inter(12, .medium))
                        .tracking(-0.6)
                        .foregroundStyle(.black)
                    Spacer(minLength: 0)
                    Button {
                        showLevels = true
                    } label: {
                        Image(systemName: "info.circle")
                            .font(.system(size: 20))
                            .foregroundStyle(PomodoroStyle.red)
                    }
                    .accessibilityLabel("Bear levels")
                }
                .padding(.top, 8)
            }
            .padding(.leading, 15)
            .padding(.trailing, 4)
            .frame(width: 194, height: 113, alignment: .topLeading)
            .background(
                UnevenRoundedRectangle(topLeadingRadius: 28, bottomLeadingRadius: 28, bottomTrailingRadius: 0, topTrailingRadius: 28)
                    .fill(.white)
            )
        }
        .padding(.leading, 14)
        .animation(.easeInOut, value: level)
    }

    // MARK: Actions

    private func playPause() {
        if let start = runningSince {
            accumulated += Date().timeIntervalSince(start)
            runningSince = nil
        } else {
            guard mode == .stopwatch || remaining > 0 else { return }
            now = Date()
            runningSince = now
        }
    }

    private func reset() {
        runningSince = nil
        accumulated = 0
    }

    /// Stops, resets, and saves whatever was studied.
    private func finish() {
        now = Date()
        
        let studied = mode == .timer ? min(elapsed, Double(setMinutes * 60)) : elapsed
        let seconds = Int(studied)
        let sessionMode = mode
        reset()
        guard seconds >= 1 else { return }
        todaySeconds += Double(seconds)       // bear keeps its level right away
        Task {
            if !(await saveSession(seconds: seconds, mode: sessionMode)) {
                todaySeconds -= Double(seconds)
            }
        }
    }

    // Drag around the ring to pick 1–120 minutes (only before starting)
    private func setTime(from point: CGPoint) {
        guard mode == .timer, !hasStarted else { return }
        let dx = point.x - ringSize / 2
        let dy = point.y - ringSize / 2
        guard sqrt(dx * dx + dy * dy) > ringSize / 2 - 50 else { return }   // only near the ring
        var angle = atan2(dx, -dy)                                         // 0 at the top, clockwise
        if angle < 0 { angle += 2 * .pi }
        let minutes = Int((Double(angle) / (2 * .pi) * Double(maxMinutes)).rounded())
        setMinutes = min(maxMinutes, max(1, minutes))
    }

    // MARK: Networking

    // GET /api/users/1/dashboard/
    func loadToday() async {
        guard let userId = try? await UserSession.ensureUserID(),
              let url = URL(string: "\(baseURL)/api/users/\(userId)/dashboard/") else { return }
        do {
            let (data, _) = try await URLSession.shared.data(from: url)
            todaySeconds = Double(try JSONDecoder().decode(DashboardResponse.self, from: data).studiedSeconds)
        } catch {
            print("Dashboard GET failed:", error)
        }
    }

    // POST /api/users/1/sessions/
    func saveSession(seconds: Int, mode: Mode) async -> Bool {
        guard let userId = try? await UserSession.ensureUserID(),
              let url = URL(string: "\(baseURL)/api/users/\(userId)/sessions/") else { return false }
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        do {
            request.httpBody = try JSONEncoder().encode(NewSession(
                durationSeconds: seconds,
                endedAt: Date().formatted(.iso8601),
                mode: mode.rawValue,
                clientId: UUID().uuidString
            ))
            let (_, response) = try await URLSession.shared.data(for: request)
            guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
                print("Session POST failed:", response)
                return false
            }
            return true
        } catch {
            print("Session POST failed:", error)
            return false
        }
    }
}

#Preview {
    PomodoroView()
}


