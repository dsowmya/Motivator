import Foundation

/// One notification time slot in the day.
struct Slot: Identifiable, Hashable {
    let id: String
    let hour: Int
    let minute: Int
    let title: String      // notification title
    let detail: String     // shown in Settings
    let symbol: String

    var timeLabel: String {
        let h12 = hour % 12 == 0 ? 12 : hour % 12
        let suffix = hour < 12 ? "AM" : "PM"
        let mm = minute < 10 ? "0\(minute)" : "\(minute)"
        return "\(h12):\(mm) \(suffix)"
    }
}

enum Schedule {
    static let slots: [Slot] = [
        Slot(id: "wake",     hour: 5,  minute: 0,  title: "Good morning 🌅",          detail: "Wake-up greeting",                  symbol: "sunrise"),
        Slot(id: "walk",     hour: 6,  minute: 0,  title: "Morning walk 👟",           detail: "20-minute walk nudge",              symbol: "figure.walk"),
        Slot(id: "meal1",    hour: 10, minute: 0,  title: "Meal 1 · Window open",      detail: "Eating window opens",               symbol: "fork.knife"),
        Slot(id: "meal2",    hour: 14, minute: 0,  title: "Meal 2",                    detail: "Midday meal",                       symbol: "fork.knife"),
        Slot(id: "craving1", hour: 15, minute: 45, title: "Afternoon dip support 💛",  detail: "Ahead of the 4–6 PM sugar dip",     symbol: "waveform.path.ecg"),
        Slot(id: "meal3",    hour: 19, minute: 30, title: "Meal 3 · Window closes at 8", detail: "Last meal of the window",         symbol: "fork.knife"),
        Slot(id: "craving2", hour: 20, minute: 15, title: "Evening craving support 🍵", detail: "Post-window urge support",          symbol: "cup.and.saucer"),
        Slot(id: "winddown", hour: 21, minute: 30, title: "Wind-down 🌙",              detail: "Phone down, protect your sleep",    symbol: "moon.stars")
    ]

    static func slot(id: String) -> Slot? { slots.first { $0.id == id } }
}

/// The 10 AM – 8 PM eating window.
enum EatingWindow {
    static let openMinute = 10 * 60
    static let closeMinute = 20 * 60

    struct Status {
        let isOpen: Bool
        let headline: String
        let detail: String
    }

    static func status(at date: Date, calendar: Calendar = .current) -> Status {
        let c = calendar.dateComponents([.hour, .minute], from: date)
        let m = (c.hour ?? 0) * 60 + (c.minute ?? 0)
        if m < openMinute {
            return Status(isOpen: false,
                          headline: "Window opens at 10:00 AM",
                          detail: "Water, a walk, and a calm morning first. Meal 1 is on its way.")
        } else if m < closeMinute {
            return Status(isOpen: true,
                          headline: "Eating window is open",
                          detail: "Closes at 8:00 PM. Hungry? Eat something nourishing, that's what this time is for.")
        } else {
            return Status(isOpen: false,
                          headline: "Window closed for today",
                          detail: "See you at 10 AM. If you're truly hungry, a small nourishing bite is okay.")
        }
    }
}
