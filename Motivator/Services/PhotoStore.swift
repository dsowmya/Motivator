import Combine
import Foundation

enum PhotoKind: String, Codable, CaseIterable, Identifiable {
    case before, current
    var id: String { rawValue }
    var title: String { self == .before ? "Before" : "Current" }
}

struct ProgressPhoto: Codable, Identifiable, Hashable {
    let id: UUID
    let date: Date
    let kind: PhotoKind
}

struct Milestone {
    let days: Int
    let title: String
    let message: String
}

/// Private, on-device progress album.
/// Photos live in Application Support/ProgressPhotos with complete file protection (encrypted while the
/// phone is locked) and are excluded from iCloud/iTunes backups. Nothing is ever uploaded.
final class PhotoStore: ObservableObject {
    @Published private(set) var photos: [ProgressPhoto] = []

    private let folder: URL
    private var indexURL: URL { folder.appendingPathComponent("index.json") }

    static let milestones: [Milestone] = [
        Milestone(days: 7,   title: "One week in",   message: "Seven days of showing up. The habit is taking root."),
        Milestone(days: 14,  title: "Two weeks",     message: "Two weeks of effort. Routines like this get easier from here."),
        Milestone(days: 30,  title: "One month",     message: "A whole month of choosing yourself. Look at what you've built."),
        Milestone(days: 60,  title: "Two months",    message: "Two months of consistency. This is who you are now."),
        Milestone(days: 90,  title: "Three months",  message: "Ninety days. That's a lifestyle, not a phase."),
        Milestone(days: 180, title: "Six months",    message: "Half a year of showing up. Be proud of that."),
        Milestone(days: 365, title: "One year",      message: "A full year. Look how far you've come.")
    ]

    init() {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        folder = base.appendingPathComponent("ProgressPhotos", isDirectory: true)
        try? FileManager.default.createDirectory(
            at: folder, withIntermediateDirectories: true,
            attributes: [.protectionKey: FileProtectionType.complete])
        var dir = folder
        var values = URLResourceValues()
        values.isExcludedFromBackup = true
        try? dir.setResourceValues(values)
        load()
    }

    // MARK: - Access

    func url(for photo: ProgressPhoto) -> URL {
        folder.appendingPathComponent("\(photo.id.uuidString).jpg")
    }

    /// First "Before" photo, else the earliest photo.
    var baseline: ProgressPhoto? { photos.first { $0.kind == .before } ?? photos.first }

    /// Latest "Current" photo, else the newest photo.
    var latest: ProgressPhoto? { photos.last { $0.kind == .current } ?? photos.last }

    var daysSinceStart: Int? {
        guard let start = baseline?.date else { return nil }
        let cal = Calendar.current
        return cal.dateComponents([.day], from: cal.startOfDay(for: start), to: cal.startOfDay(for: Date())).day
    }

    var reachedMilestone: Milestone? {
        guard let d = daysSinceStart else { return nil }
        return Self.milestones.last { d >= $0.days }
    }

    var nextMilestone: Milestone? {
        guard let d = daysSinceStart else { return Self.milestones.first }
        return Self.milestones.first { $0.days > d }
    }

    // MARK: - Mutations

    @discardableResult
    func add(imageData: Data, kind: PhotoKind, date: Date = Date()) -> Bool {
        guard let jpeg = ImageTools.downscaledJPEG(from: imageData) else { return false }
        let photo = ProgressPhoto(id: UUID(), date: date, kind: kind)
        do {
            try jpeg.write(to: url(for: photo), options: [.atomic, .completeFileProtection])
        } catch {
            return false
        }
        photos.append(photo)
        photos.sort { $0.date < $1.date }
        saveIndex()
        return true
    }

    func delete(_ photo: ProgressPhoto) {
        try? FileManager.default.removeItem(at: url(for: photo))
        photos.removeAll { $0.id == photo.id }
        saveIndex()
    }

    // MARK: - Persistence

    private func load() {
        guard let data = try? Data(contentsOf: indexURL),
              let decoded = try? JSONDecoder().decode([ProgressPhoto].self, from: data) else { return }
        photos = decoded.sorted { $0.date < $1.date }
    }

    private func saveIndex() {
        if let data = try? JSONEncoder().encode(photos) {
            try? data.write(to: indexURL, options: [.atomic, .completeFileProtection])
        }
    }
}
