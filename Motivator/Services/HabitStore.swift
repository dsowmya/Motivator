import Combine
import Foundation

enum Habit: String, Codable, CaseIterable, Identifiable {
    case wake, walk, noSugar, window

    var id: String { rawValue }

    var title: String {
        switch self {
        case .wake:    return "Up at 5 AM"
        case .walk:    return "20-minute morning walk"
        case .noSugar: return "No added sugar"
        case .window:  return "Ate within my 10–8 window"
        }
    }

    var symbol: String {
        switch self {
        case .wake:    return "sunrise.fill"
        case .walk:    return "figure.walk"
        case .noSugar: return "leaf.fill"
        case .window:  return "clock.fill"
        }
    }
}

enum EatingFeeling: String, Codable, CaseIterable, Identifiable {
    case nourished, ateLess, anxious

    var id: String { rawValue }

    var title: String {
        switch self {
        case .nourished: return "Nourished and satisfied"
        case .ateLess:   return "I ate less than I needed"
        case .anxious:   return "I felt anxious or guilty about food"
        }
    }

    var needsGentleCare: Bool { self != .nourished }
}

struct DayLog: Codable {
    var habits: Set<Habit> = []
    var feeling: EatingFeeling?
}

/// Daily check-ins, stored on-device in UserDefaults.
final class HabitStore: ObservableObject {
    private let key = "habitLogs.v1"

    @Published private(set) var logs: [String: DayLog] {
        didSet { save() }
    }

    init() {
        if let data = UserDefaults.standard.data(forKey: key),
           let decoded = try? JSONDecoder().decode([String: DayLog].self, from: data) {
            logs = decoded
        } else {
            logs = [:]
        }
    }

    func log(for date: Date = Date()) -> DayLog {
        logs[DayKey.string(for: date)] ?? DayLog()
    }

    func isDone(_ habit: Habit, on date: Date = Date()) -> Bool {
        log(for: date).habits.contains(habit)
    }

    func toggle(_ habit: Habit, on date: Date = Date()) {
        let k = DayKey.string(for: date)
        var entry = logs[k] ?? DayLog()
        if entry.habits.contains(habit) { entry.habits.remove(habit) } else { entry.habits.insert(habit) }
        logs[k] = entry
    }

    func setFeeling(_ feeling: EatingFeeling, on date: Date = Date()) {
        let k = DayKey.string(for: date)
        var entry = logs[k] ?? DayLog()
        entry.feeling = feeling
        logs[k] = entry
    }

    // MARK: - Effort-focused stats

    /// Days in the last `days` days where you did at least one thing. Effort counts, not perfection.
    func daysShowedUp(inLast days: Int = 7) -> Int {
        recentDates(days).filter { !log(for: $0).habits.isEmpty }.count
    }

    var totalCheckIns: Int {
        logs.values.reduce(0) { $0 + $1.habits.count }
    }

    /// Three or more "ate less / anxious" days in the last week → gently suggest balance and professional support.
    var needsBalanceNudge: Bool {
        let hard = recentDates(7).filter { log(for: $0).feeling?.needsGentleCare == true }.count
        return hard >= 3
    }

    private func recentDates(_ days: Int) -> [Date] {
        let cal = Calendar.current
        let today = cal.startOfDay(for: Date())
        return (0..<days).compactMap { cal.date(byAdding: .day, value: -$0, to: today) }
    }

    private func save() {
        if let data = try? JSONEncoder().encode(logs) {
            UserDefaults.standard.set(data, forKey: key)
        }
    }
}
