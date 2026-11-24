import SwiftUI
import UserNotifications

@main
struct MotivatorApp: App {
    @StateObject private var settings = SettingsStore()
    @StateObject private var scheduler = NotificationScheduler()
    @StateObject private var habits = HabitStore()
    @StateObject private var photos = PhotoStore()

    init() {
        UNUserNotificationCenter.current().delegate = NotificationDelegate.shared
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(settings)
                .environmentObject(scheduler)
                .environmentObject(habits)
                .environmentObject(photos)
        }
    }
}
