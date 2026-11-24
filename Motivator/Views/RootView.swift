import SwiftUI

struct RootView: View {
    @Environment(\.scenePhase) private var scenePhase
    @EnvironmentObject private var settings: SettingsStore
    @EnvironmentObject private var scheduler: NotificationScheduler

    var body: some View {
        TabView {
            HomeView()
                .tabItem { Label("Today", systemImage: "sun.max") }
            GalleryView()
                .tabItem { Label("Gallery", systemImage: "figure.run") }
            ProgressAlbumView()
                .tabItem { Label("Progress", systemImage: "camera") }
            SettingsView()
                .tabItem { Label("Settings", systemImage: "gearshape") }
        }
        // First launch: asks for notification permission, then schedules the next 7 days.
        .task { await scheduler.bootstrap(settings: settings) }
        // Every time the app comes forward, top the 7-day window back up.
        .onChange(of: scenePhase) { phase in
            if phase == .active {
                Task { await scheduler.reschedule(settings: settings) }
            }
        }
        .onChange(of: settings.enabledSlots) { _ in
            Task { await scheduler.reschedule(settings: settings) }
        }
        .onChange(of: settings.enabledTopics) { _ in
            Task { await scheduler.reschedule(settings: settings) }
        }
    }
}
