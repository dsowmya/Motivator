import Combine
import Foundation
import UserNotifications

struct UpcomingItem: Identifiable, Hashable {
    let id: String
    let title: String
    let body: String
    let date: Date
}

/// Shows banners even while the app is open.
final class NotificationDelegate: NSObject, UNUserNotificationCenterDelegate {
    static let shared = NotificationDelegate()

    func userNotificationCenter(_ center: UNUserNotificationCenter,
                                willPresent notification: UNNotification,
                                withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void) {
        completionHandler([.banner, .list, .sound])
    }
}

/// Schedules a rolling window of local notifications.
///
/// Why rolling instead of "repeats: true"?
/// A repeating notification always shows the same text. To rotate wording we schedule the next
/// `daysAhead` days as individual one-off notifications (8 slots x 7 days = 56, under iOS's 64 pending limit)
/// and top the window up every time the app opens. The chosen message per slot/day is remembered in
/// `planKey`, so the plan is stable between launches and the same wording is never used two days running.
@MainActor
final class NotificationScheduler: ObservableObject {
    @Published private(set) var authorization: UNAuthorizationStatus = .notDetermined
    @Published private(set) var lastScheduled: Date?

    static let idPrefix = "motivator."
    private let planKey = "notificationPlan.v1"      // ["slotID|yyyy-MM-dd": messageID]
    private let daysAhead = 7
    private let center = UNUserNotificationCenter.current()

    private var isScheduling = false
    private var needsRerun = false

    // MARK: - Permission

    func refreshAuthorization() async {
        let s = await center.notificationSettings()
        authorization = s.authorizationStatus
    }

    @discardableResult
    func requestAuthorization() async -> Bool {
        let granted = (try? await center.requestAuthorization(options: [.alert, .sound, .badge])) ?? false
        await refreshAuthorization()
        return granted
    }

    /// First launch: ask for permission, then schedule.
    func bootstrap(settings: SettingsStore) async {
        await refreshAuthorization()
        if authorization == .notDetermined {
            await requestAuthorization()
        }
        await reschedule(settings: settings)
    }

    // MARK: - Scheduling

    func reschedule(settings: SettingsStore) async {
        if isScheduling { needsRerun = true; return }
        isScheduling = true
        defer { isScheduling = false }
        repeat {
            needsRerun = false
            await performSchedule(settings: settings)
        } while needsRerun
    }

    private func performSchedule(settings: SettingsStore) async {
        await refreshAuthorization()
        let pending = await center.pendingNotificationRequests()
        let ours = pending.map(\.identifier).filter { $0.hasPrefix(Self.idPrefix) }
        center.removePendingNotificationRequests(withIdentifiers: ours)

        guard authorization == .authorized || authorization == .provisional || authorization == .ephemeral else {
            lastScheduled = Date()
            return
        }

        let pool = MessagePool.shared
        let cal = Calendar.current
        let now = Date()
        let today = cal.startOfDay(for: now)
        var plan = loadPlan()

        for offset in 0..<daysAhead {
            guard let day = cal.date(byAdding: .day, value: offset, to: today) else { continue }
            let dayKey = DayKey.string(for: day)

            for slot in Schedule.slots where settings.enabledSlots.contains(slot.id) {
                guard let fire = cal.date(bySettingHour: slot.hour, minute: slot.minute, second: 0, of: day),
                      fire > now.addingTimeInterval(5) else { continue }

                let key = "\(slot.id)|\(dayKey)"
                let message: CoachMessage
                if let existingID = plan[key],
                   let existing = pool.message(id: existingID),
                   isStillValid(existing, topics: settings.enabledTopics, slot: slot, pool: pool) {
                    message = existing
                } else {
                    message = pick(for: slot, on: day, plan: plan, topics: settings.enabledTopics,
                                   pool: pool, calendar: cal)
                    plan[key] = message.id
                }

                let content = UNMutableNotificationContent()
                content.title = slot.title
                content.body = message.body
                content.sound = .default

                let comps = cal.dateComponents([.year, .month, .day, .hour, .minute], from: fire)
                let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: false)
                let request = UNNotificationRequest(identifier: "\(Self.idPrefix)\(slot.id).\(dayKey)",
                                                    content: content, trigger: trigger)
                try? await center.add(request)
            }
        }

        savePlan(prune(plan, today: today, calendar: cal))
        lastScheduled = Date()
    }

    // MARK: - Message rotation

    private func isStillValid(_ m: CoachMessage, topics: Set<String>, slot: Slot, pool: MessagePool) -> Bool {
        if topics.contains(m.topic.rawValue) { return true }
        // If the user disabled so many topics that this slot has nothing left, any message is acceptable.
        return !pool.messages(for: slot.id).contains { topics.contains($0.topic.rawValue) }
    }

    /// Least-recently-used message among enabled topics, never equal to yesterday's or tomorrow's.
    private func pick(for slot: Slot, on day: Date, plan: [String: String], topics: Set<String>,
                      pool: MessagePool, calendar cal: Calendar) -> CoachMessage {
        let all = pool.messages(for: slot.id)
        var candidates = all.filter { topics.contains($0.topic.rawValue) }
        if candidates.isEmpty { candidates = all }
        guard !candidates.isEmpty else { return MessagePool.fallback(for: slot.id) }

        let dayKey = DayKey.string(for: day)
        var forbidden = Set<String>()
        for delta in [-1, 1] {
            if let d = cal.date(byAdding: .day, value: delta, to: day),
               let id = plan["\(slot.id)|\(DayKey.string(for: d))"] {
                forbidden.insert(id)
            }
        }
        var options = candidates.filter { !forbidden.contains($0.id) }
        if options.isEmpty { options = candidates }

        // When was each message last used for this slot (before this day)? Never used sorts first.
        var lastUsed: [String: String] = [:]
        let prefix = slot.id + "|"
        for (k, id) in plan where k.hasPrefix(prefix) {
            let d = String(k.dropFirst(prefix.count))
            if d < dayKey, (lastUsed[id] ?? "") < d { lastUsed[id] = d }
        }
        let oldest = options.map { lastUsed[$0.id] ?? "" }.min() ?? ""
        let tied = options.filter { (lastUsed[$0.id] ?? "") == oldest }
        return tied.randomElement() ?? options[0]
    }

    private func loadPlan() -> [String: String] {
        UserDefaults.standard.dictionary(forKey: planKey) as? [String: String] ?? [:]
    }

    private func savePlan(_ plan: [String: String]) {
        UserDefaults.standard.set(plan, forKey: planKey)
    }

    /// Keep ~2 weeks of history so rotation can look back; drop the rest.
    private func prune(_ plan: [String: String], today: Date, calendar cal: Calendar) -> [String: String] {
        guard let cutoffDate = cal.date(byAdding: .day, value: -14, to: today) else { return plan }
        let cutoff = DayKey.string(for: cutoffDate)
        return plan.filter { key, _ in
            guard let d = key.split(separator: "|").last else { return false }
            return String(d) >= cutoff
        }
    }

    // MARK: - Home screen helpers

    func upcoming(limit: Int) async -> [UpcomingItem] {
        let pending = await center.pendingNotificationRequests()
        let items = pending.compactMap { req -> UpcomingItem? in
            guard req.identifier.hasPrefix(Self.idPrefix),
                  let trigger = req.trigger as? UNCalendarNotificationTrigger,
                  let date = trigger.nextTriggerDate() else { return nil }
            return UpcomingItem(id: req.identifier, title: req.content.title, body: req.content.body, date: date)
        }
        return Array(items.sorted { $0.date < $1.date }.prefix(limit))
    }

    /// Fires in 5 seconds so you can preview the look and sound.
    func sendTest() async {
        let sample = MessagePool.shared.all.randomElement() ?? MessagePool.fallback(for: "test")
        let content = UNMutableNotificationContent()
        content.title = "Test · Motivator"
        content.body = sample.body
        content.sound = .default
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 5, repeats: false)
        try? await center.add(UNNotificationRequest(identifier: "motivator-test", content: content, trigger: trigger))
    }
}
