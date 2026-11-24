import Foundation

struct CoachMessage: Codable, Identifiable, Hashable {
    let id: String
    let slot: String
    let topic: Topic
    let body: String
}

private struct MessageFile: Codable {
    let messages: [CoachMessage]
}

/// Loads Resources/messages.json once and answers lookups.
final class MessagePool {
    static let shared = MessagePool()

    let all: [CoachMessage]
    private let byID: [String: CoachMessage]

    private init() {
        var loaded: [CoachMessage] = []
        if let url = Bundle.main.url(forResource: "messages", withExtension: "json"),
           let data = try? Data(contentsOf: url),
           let file = try? JSONDecoder().decode(MessageFile.self, from: data) {
            loaded = file.messages
        }
        all = loaded
        byID = Dictionary(loaded.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
    }

    func message(id: String) -> CoachMessage? { byID[id] }

    func messages(for slotID: String) -> [CoachMessage] {
        all.filter { $0.slot == slotID }
    }

    /// A stable "focus of the day" for the Home screen (same all day, changes daily).
    func focusMessage(on date: Date, topics: Set<String>) -> CoachMessage? {
        let eligible = all.filter { topics.contains($0.topic.rawValue) && $0.slot != "winddown" }
        let source = eligible.isEmpty ? all : eligible
        guard !source.isEmpty else { return nil }
        let day = Calendar.current.ordinality(of: .day, in: .era, for: date) ?? 0
        return source[day % source.count]
    }

    static func fallback(for slotID: String) -> CoachMessage {
        CoachMessage(id: "fallback-\(slotID)", slot: slotID, topic: .lifestyle,
                     body: "You're doing better than you think. One good choice at a time. 💛")
    }
}
