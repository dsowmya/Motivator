import SwiftUI

struct HomeView: View {
    @EnvironmentObject private var settings: SettingsStore
    @EnvironmentObject private var scheduler: NotificationScheduler
    @EnvironmentObject private var habits: HabitStore

    @State private var upcoming: [UpcomingItem] = []
    @State private var showCheckIn = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    header
                    if scheduler.authorization == .denied { permissionBanner }
                    focusCard
                    windowCard
                    habitsCard
                    if habits.needsBalanceNudge { balanceCard }
                    upNextCard
                    Button {
                        showCheckIn = true
                    } label: {
                        Label("Eating check-in", systemImage: "heart.text.square")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.large)
                }
                .padding()
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Today")
            .navigationBarTitleDisplayMode(.inline)
            .task(id: scheduler.lastScheduled) {
                upcoming = await scheduler.upcoming(limit: 3)
            }
            .sheet(isPresented: $showCheckIn) { CheckInSheet() }
        }
    }

    // MARK: - Sections

    private var header: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(greeting).font(.largeTitle.bold())
            Text("One steady day at a time. 💛")
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var greeting: String {
        let hour = Calendar.current.component(.hour, from: Date())
        switch hour {
        case 0..<12:  return "Good morning"
        case 12..<17: return "Good afternoon"
        default:      return "Good evening"
        }
    }

    private var permissionBanner: some View {
        Card("Notifications are off", symbol: "bell.slash") {
            Text("Turn them on in iOS Settings so Motivator can nudge you through the day.")
                .font(.subheadline)
            Button("Open iOS Settings") {
                if let url = URL(string: UIApplication.openSettingsURLString) {
                    UIApplication.shared.open(url)
                }
            }
        }
    }

    private var focusCard: some View {
        Card("Today's focus", symbol: "sparkles") {
            if let m = MessagePool.shared.focusMessage(on: Date(), topics: settings.enabledTopics) {
                Text(m.body).font(.body)
            } else {
                Text("You're doing better than you think. One good choice at a time. 💛")
            }
        }
    }

    private var windowCard: some View {
        TimelineView(.periodic(from: .now, by: 60)) { context in
            let status = EatingWindow.status(at: context.date)
            Card("Eating window · 10 AM – 8 PM", symbol: status.isOpen ? "fork.knife.circle.fill" : "moon.zzz") {
                Text(status.headline).font(.title3.weight(.semibold))
                Text(status.detail).font(.subheadline).foregroundStyle(.secondary)
            }
        }
    }

    private var habitsCard: some View {
        Card("Today's wins", symbol: "checkmark.seal") {
            ForEach(Habit.allCases) { habit in
                Button {
                    habits.toggle(habit)
                } label: {
                    HStack(spacing: 12) {
                        Image(systemName: habits.isDone(habit) ? "checkmark.circle.fill" : "circle")
                            .font(.title3)
                            .foregroundColor(habits.isDone(habit) ? .accentColor : .secondary)
                        Label(habit.title, systemImage: habit.symbol)
                            .foregroundColor(.primary)
                        Spacer()
                    }
                }
                .buttonStyle(.plain)
            }
            Divider()
            Text("Showed up \(habits.daysShowedUp()) of the last 7 days · \(habits.totalCheckIns) wins so far")
                .font(.footnote)
                .foregroundStyle(.secondary)
            Text("Effort counts, not perfection.")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }

    private var balanceCard: some View {
        Card("A gentle note", symbol: "heart") {
            Text("Some days lately felt tougher around food. Thanks for being honest. Your body needs enough fuel to feel good, so please eat when you're hungry, even outside the window. Talking it through with a doctor or a registered dietitian can really help.")
                .font(.subheadline)
        }
    }

    private var upNextCard: some View {
        Card("Up next", symbol: "bell") {
            if upcoming.isEmpty {
                Text("No reminders scheduled. Check Settings.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            } else {
                ForEach(upcoming) { item in
                    VStack(alignment: .leading, spacing: 2) {
                        Text(item.date.formatted(date: .omitted, time: .shortened) + " · " + item.title)
                            .font(.subheadline.weight(.semibold))
                        Text(item.body)
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                            .lineLimit(2)
                    }
                }
            }
        }
    }
}

// MARK: - Eating check-in

struct CheckInSheet: View {
    @EnvironmentObject private var habits: HabitStore
    @Environment(\.dismiss) private var dismiss
    @State private var chosen: EatingFeeling?

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 16) {
                Text("How did eating feel today?")
                    .font(.title2.bold())
                Text("No right answer. This is just for you.")
                    .foregroundStyle(.secondary)

                ForEach(EatingFeeling.allCases) { feeling in
                    Button {
                        chosen = feeling
                        habits.setFeeling(feeling)
                    } label: {
                        HStack {
                            Text(feeling.title)
                            Spacer()
                            if chosen == feeling { Image(systemName: "checkmark") }
                        }
                        .padding()
                        .background(Color(.secondarySystemGroupedBackground))
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    }
                    .buttonStyle(.plain)
                }

                if let chosen {
                    Text(response(for: chosen))
                        .font(.subheadline)
                        .padding()
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Color.accentColor.opacity(0.12))
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                }
                Spacer()
            }
            .padding()
            .background(Color(.systemGroupedBackground))
            .toolbar {
                ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } }
            }
        }
        .presentationDetents([.medium, .large])
    }

    private func response(for feeling: EatingFeeling) -> String {
        switch feeling {
        case .nourished:
            return "Wonderful. Feeling nourished is the goal. 💛"
        case .ateLess:
            return "Thanks for telling me. Real hunger is a signal to eat, any time, so please feed yourself something nourishing. The window is a guide, not a rule. If this keeps happening, a doctor or dietitian can help."
        case .anxious:
            return "That's a heavy feeling, and you're not alone in it. Food isn't something to earn or feel guilty about. If it keeps coming up, talking with a doctor or registered dietitian is a kind, worthwhile step."
        }
    }
}
