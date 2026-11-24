import SwiftUI

/// User preferences: which notification times and which topics are on. Stored in UserDefaults (on-device).
final class SettingsStore: ObservableObject {
    private enum Keys {
        static let slots = "settings.enabledSlots.v1"
        static let topics = "settings.enabledTopics.v1"
    }

    private let defaults = UserDefaults.standard

    @Published var enabledSlots: Set<String> {
        didSet { defaults.set(Array(enabledSlots), forKey: Keys.slots) }
    }

    @Published var enabledTopics: Set<String> {
        didSet { defaults.set(Array(enabledTopics), forKey: Keys.topics) }
    }

    init() {
        let storedSlots = UserDefaults.standard.stringArray(forKey: Keys.slots)
        let storedTopics = UserDefaults.standard.stringArray(forKey: Keys.topics)
        enabledSlots = storedSlots.map { Set($0) } ?? Set(Schedule.slots.map(\.id))
        enabledTopics = storedTopics.map { Set($0) } ?? Set(Topic.allCases.map(\.rawValue))
    }

    func slotBinding(_ id: String) -> Binding<Bool> {
        Binding(
            get: { self.enabledSlots.contains(id) },
            set: { on in
                if on { self.enabledSlots.insert(id) } else { self.enabledSlots.remove(id) }
            }
        )
    }

    func topicBinding(_ id: String) -> Binding<Bool> {
        Binding(
            get: { self.enabledTopics.contains(id) },
            set: { on in
                if on { self.enabledTopics.insert(id) } else { self.enabledTopics.remove(id) }
            }
        )
    }
}
