//
//  TasksView.swift
//  hackChallenge
//
//  Created by Allison Zhu on 11/28/26.
//
import SwiftUI

nonisolated struct TaskItem: Codable, Identifiable {
    let id: Int
    var title: String
    var dueAt: String?
    var completed: Bool

    enum CodingKeys: String, CodingKey {
        case id, title, completed
        case dueAt = "due_at"
    }

    var dueDate: Date? {
        guard let dueAt else { return nil }
        return (try? Date(dueAt, strategy: .iso8601))
            ?? (try? Date(dueAt, strategy: Date.ISO8601FormatStyle(includingFractionalSeconds: true)))
    }
}

nonisolated struct TasksResponse: Codable {
    let tasks: [TaskItem]
}

nonisolated struct NewTask: Codable {
    let title: String
    let dueAt: String

    enum CodingKeys: String, CodingKey {
        case title
        case dueAt = "due_at"
    }
}

// MARK: FIgma design values

private enum TaskStyle {
    static let red = Color(UIColor.hack.red)                          // Cornell Red #B31B1B
    static let background = Color(UIColor.hack.background)            // #F5F1EA
    static let card = Color(red: 252/255, green: 248/255, blue: 241/255)   // #FCF8F1
    static let gray = Color(red: 199/255, green: 199/255, blue: 199/255)   // unchecked circle + line

    // inter font
    static func inter(_ size: CGFloat, _ weight: Font.Weight) -> Font {
        let name: String
        switch weight {
        case .bold: name = "Inter-Bold"
        case .semibold: name = "Inter-SemiBold"
        default: name = "Inter-Regular"
        }
        return UIFont(name: name, size: size) != nil
            ? .custom(name, size: size)
            : .system(size: size, weight: weight)
    }

    static func serif(_ size: CGFloat) -> Font {
        UIFont(name: "InstrumentSerif-Regular", size: size) != nil
            ? .custom("InstrumentSerif-Regular", size: size)
            : .system(size: size, design: .serif)
    }
}

// MARK: tasks page

struct TasksView: View {

    @State private var tasks: [TaskItem] = []
    @State private var showingNewTask = false

    let baseURL = AppConfig.baseURL

    private var progress: Double {
        tasks.isEmpty ? 0 : Double(tasks.filter(\.completed).count) / Double(tasks.count)
    }

    var body: some View {
        ZStack(alignment: .bottom) {
            TaskStyle.background.ignoresSafeArea()

            VStack(alignment: .leading, spacing: 0) {
                header
                    .padding(.horizontal, 28)
                    .padding(.top, 16)

                progressBar
                    .padding(.horizontal, 32)
                    .padding(.top, 10)

                // Scrollable list
                ScrollView {
                    VStack(alignment: .leading, spacing: 0) {
                        if tasks.isEmpty {
                            Text("No tasks yet. Tap + to add one.")
                                .font(TaskStyle.serif(18))
                                .foregroundStyle(TaskStyle.red)
                                .padding(.top, 8)
                        }
                        ForEach($tasks) { $task in
                            TaskRow(task: $task) { done in
                                Task { await updateCompleted(id: task.id, completed: done) }
                            }
                            .contextMenu {
                                Button(role: .destructive) {
                                    let id = task.id
                                    Task { await deleteTask(id: id) }
                                } label: {
                                    Label("Delete task", systemImage: "trash")
                                }
                            }
                        }
                    }
                    .padding(.horizontal, 35)
                    .padding(.top, 40)
                    .padding(.bottom, 24)
                }
                .refreshable { await getTasks() }
            }

            // "New task" card
            if showingNewTask {
                Color.black.opacity(0.21)
                    .ignoresSafeArea()
                    .onTapGesture { showingNewTask = false }

                NewTaskCard(
                    onClose: { showingNewTask = false },
                    onAdd: { title, due in
                        Task {
                            if await addTask(title: title, due: due) { showingNewTask = false }
                        }
                    }
                )
                .padding(.horizontal, 19)
                .padding(.bottom, 16)
                .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .animation(.easeOut(duration: 0.2), value: showingNewTask)
        .task { await getTasks() }
    }
    // POST /api/users/{u}/tasks/{t}/   {"completed": true}
    func updateCompleted(id: Int, completed: Bool) async {
        guard let userId = try? await UserSession.ensureUserID(),
              let url = URL(string: "\(baseURL)/api/users/\(userId)/tasks/\(id)/") else { return }
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        do {
            request.httpBody = try JSONSerialization.data(withJSONObject: ["completed": completed])
            let (_, response) = try await URLSession.shared.data(for: request)
            guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
                print("Task update failed:", response)
                await getTasks()      // put the checkmark back to what the server has
                return
            }
        } catch {
            print("Task update failed:", error)
            await getTasks()
        }
    }

    // "Today's", "To-Do-List", button on the right
    private var header: some View {
        HStack(alignment: .center) {
            ZStack(alignment: .topLeading) {
                Text("Today’s")
                    .font(TaskStyle.inter(35, .semibold))
                    .foregroundStyle(.black)
                Text("To-Do-List")
                    .font(TaskStyle.serif(25))
                    .foregroundStyle(TaskStyle.red)
                    .padding(.top, 42)
                    .padding(.leading, 3)
            }
            Spacer()
            Button {
                showingNewTask = true
            } label: {
                Image(systemName: "plus")
                    .font(.system(size: 26, weight: .light))
                    .foregroundStyle(.white)
                    .frame(width: 53, height: 53)
                    .background(Circle().fill(TaskStyle.red))
            }
            .accessibilityLabel("Add task")
        }
    }

    // red fill
    private var progressBar: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(.white)
                Capsule().fill(TaskStyle.red)
                    .frame(width: geo.size.width * progress)
            }
        }
        .frame(height: 5)
        .animation(.easeInOut, value: progress)
    }

    // GET /api/users/1/tasks/
    func getTasks() async {
        guard let userId = try? await UserSession.ensureUserID(),
              let url = URL(string: "\(baseURL)/api/users/\(userId)/tasks/") else { return }
        do {
            let (data, _) = try await URLSession.shared.data(from: url)
            tasks = try JSONDecoder().decode(TasksResponse.self, from: data).tasks
        } catch {
            print("GET failed:", error)
        }
    }

    // POST /api/users/1/tasks/
    func addTask(title: String, due: Date) async -> Bool {
        guard let userId = try? await UserSession.ensureUserID(),
              let url = URL(string: "\(baseURL)/api/users/\(userId)/tasks/") else { return false }
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        do {
            request.httpBody = try JSONEncoder().encode(NewTask(title: title, dueAt: due.formatted(.iso8601)))
            let (data, response) = try await URLSession.shared.data(for: request)
            guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
                print("POST failed:", String(data: data, encoding: .utf8) ?? "")   // shows the server's error message
                return false
            }
            await getTasks()
            return true
        } catch {
            print("POST failed:", error)
            return false
        }
    }
    
    func deleteTask(id: Int) async {
        guard let userId = try? await UserSession.ensureUserID(),
              let url = URL(string: "\(baseURL)/api/users/\(userId)/tasks/\(id)/")
        else { return }

        var request = URLRequest(url: url)
        request.httpMethod = "DELETE"

        do {
            let (_, response) = try await URLSession.shared.data(for: request)

            guard let http = response as? HTTPURLResponse,
                  (200..<300).contains(http.statusCode) else {
                print("DELETE failed:", response)
                return
            }

            await getTasks()
        } catch {
            print("DELETE failed:", error)
        }
    }
}

// MARK: - One task: circle + line on the left, title and due text on the right

struct TaskRow: View {
    @Binding var task: TaskItem
    var onToggle: (Bool) -> Void = { _ in }

    var body: some View {
        HStack(alignment: .top, spacing: 26) {
            VStack(spacing: 4) {
                Button {
                    task.completed.toggle()
                    onToggle(task.completed)
                } label: {
                    ZStack {
                        if task.completed {
                            Circle().fill(TaskStyle.red)
                            Image(systemName: "checkmark")
                                .font(.system(size: 16, weight: .medium))
                                .foregroundStyle(.white)
                        } else {
                            Circle().strokeBorder(TaskStyle.gray, lineWidth: 2)
                        }
                    }
                    .frame(width: 37, height: 37)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(task.completed ? "Mark not done" : "Mark done")

                Rectangle()
                    .fill(task.completed ? TaskStyle.red : TaskStyle.gray)
                    .frame(width: 2, height: 30)
            }
            .padding(.bottom, 9)

            VStack(alignment: .leading, spacing: 1) {
                Text(task.title)
                    .font(TaskStyle.inter(16, .semibold))
                    .tracking(-0.8)
                    .foregroundStyle(.black)
                    .lineLimit(1)
                if let due = task.dueDate {
                    Text(dueText(due))
                        .font(TaskStyle.serif(14))
                        .foregroundStyle(TaskStyle.red)
                }
            }
            .frame(minHeight: 37)

            Spacer(minLength: 0)
        }
    }

    // "5h left" today, weekday name this week, otherwise "Dec 12"
    private func dueText(_ date: Date) -> String {
        let hours = date.timeIntervalSinceNow / 3600
        if hours < 0 { return "Overdue" }
        if hours < 24 { return "\(max(1, Int(hours)))h left" }
        if hours < 24 * 7 { return date.formatted(.dateTime.weekday(.wide)) }
        return date.formatted(.dateTime.month(.abbreviated).day())
    }
}

// MARK: - "New task" card

struct NewTaskCard: View {
    let onClose: () -> Void
    let onAdd: (String, Date) -> Void

    @State private var title = ""
    @State private var due = Calendar.current.date(bySettingHour: 23, minute: 59, second: 0, of: Date()) ?? Date()

    private var trimmedTitle: String { title.trimmingCharacters(in: .whitespacesAndNewlines) }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text("New task")
                    .font(TaskStyle.inter(22, .bold))
                    .foregroundStyle(.black)
                Spacer()
                Button(action: onClose) {
                    Image(systemName: "xmark")
                        .font(.system(size: 15, weight: .medium))
                        .foregroundStyle(.black)
                        .frame(width: 30, height: 30)
                        .background(Circle().fill(.white))
                }
                .accessibilityLabel("Close")
            }

            label("What is the task?").padding(.top, 26)
            TextField("", text: $title)
                .font(TaskStyle.inter(16, .regular))
                .padding(.horizontal, 12)
                .frame(height: 39)
                .background(RoundedRectangle(cornerRadius: 12).fill(.white))
                .padding(.top, 4)
                .submitLabel(.done)

            label("Due").padding(.top, 14)
            HStack(spacing: 6) {
                Image(systemName: "calendar")
                    .font(.system(size: 18))
                    .foregroundStyle(TaskStyle.red)
                DatePicker("Due", selection: $due, displayedComponents: [.date, .hourAndMinute])
                    .labelsHidden()
                    .tint(TaskStyle.red)
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 7)
            .frame(height: 39)
            .background(RoundedRectangle(cornerRadius: 12).fill(.white))
            .padding(.top, 4)

            Button {
                onAdd(String(trimmedTitle.prefix(200)), due)
            } label: {
                Text("Add task")
                    .font(TaskStyle.inter(16, .semibold))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .frame(height: 39)
                    .background(Capsule().fill(TaskStyle.red))
            }
            .disabled(trimmedTitle.isEmpty)
            .opacity(trimmedTitle.isEmpty ? 0.5 : 1)
            .padding(.top, 24)
        }
        .padding(.horizontal, 32)
        .padding(.top, 28)
        .padding(.bottom, 32)
        .background(RoundedRectangle(cornerRadius: 51).fill(TaskStyle.card))
    }

    private func label(_ text: String) -> some View {
        Text(text)
            .font(TaskStyle.inter(14, .regular))
            .foregroundStyle(TaskStyle.red)
    }
}

#Preview {
    ContentView()
}

