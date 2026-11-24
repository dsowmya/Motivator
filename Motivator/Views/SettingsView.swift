import SwiftUI
import UserNotifications

struct SettingsView: View {
    @EnvironmentObject private var settings: SettingsStore
    @EnvironmentObject private var scheduler: NotificationScheduler

    var body: some View {
        NavigationStack {
            Form {
                Section("Notifications") {
                    permissionRow
                }

                Section {
                    ForEach(Schedule.slots) { slot in
                        Toggle(isOn: settings.slotBinding(slot.id)) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("\(slot.timeLabel) · \(slot.detail)")
                                Text(slot.title).font(.caption).foregroundStyle(.secondary)
                            }
                        }
                    }
                } header: {
                    Text("Daily schedule")
                } footer: {
                    Text("Wording rotates so you never see the same message two days running. Open the app at least once a week to keep the reminders topped up.")
                }

                Section {
                    ForEach(Topic.allCases) { topic in
                        Toggle(isOn: settings.topicBinding(topic.rawValue)) {
                            Label(topic.title, systemImage: topic.symbol)
                        }
                    }
                } header: {
                    Text("Message topics")
                } footer: {
                    Text("Turn off any theme you don't want to see. If a time slot runs out of messages, it falls back to its full set.")
                }

                Section("Tools") {
                    Button("Send a test notification (in 5 seconds)") {
                        Task { await scheduler.sendTest() }
                    }
                    Button("Refresh schedule now") {
                        Task { await scheduler.reschedule(settings: settings) }
                    }
                }

                Section("Privacy") {
                    Label("No account, no backend, no analytics. Everything stays on this device.",
                          systemImage: "lock.shield")
                        .font(.footnote)
                }

                Section("A note on health") {
                    Text("Motivator is encouragement, not medical advice. Real hunger is always a signal to eat. If food ever starts to feel stressful or you're eating much less than you need, please talk with a doctor or registered dietitian.")
                        .font(.footnote)
                }
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .task { await scheduler.refreshAuthorization() }
        }
    }

    @ViewBuilder
    private var permissionRow: some View {
        switch scheduler.authorization {
        case .authorized, .provisional, .ephemeral:
            Label("Notifications are on", systemImage: "checkmark.circle.fill")
                .foregroundColor(.green)
        case .denied:
            VStack(alignment: .leading, spacing: 6) {
                Label("Notifications are off", systemImage: "bell.slash")
                Button("Open iOS Settings") {
                    if let url = URL(string: UIApplication.openSettingsURLString) {
                        UIApplication.shared.open(url)
                    }
                }
            }
        case .notDetermined:
            Button("Allow notifications") {
                Task {
                    await scheduler.requestAuthorization()
                    await scheduler.reschedule(settings: settings)
                }
            }
        @unknown default:
            Text("Unknown notification status")
        }
    }
}
