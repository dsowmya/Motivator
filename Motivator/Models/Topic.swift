import Foundation

/// The nine message themes you can switch on/off in Settings.
enum Topic: String, Codable, CaseIterable, Identifiable {
    case nutrition, calories, exercise, progress, junkfood, cravings, lifestyle, tre, doomscroll

    var id: String { rawValue }

    var title: String {
        switch self {
        case .nutrition:  return "Diet & nutrition facts"
        case .calories:   return "Energy in vs. out (gentle)"
        case .exercise:   return "Exercise benefits"
        case .progress:   return "Progress-photo motivation"
        case .junkfood:   return "Sugar & junk food: organs, digestion, skin"
        case .cravings:   return "Craving vs. real hunger"
        case .lifestyle:  return "Hydration, sleep & mindset"
        case .tre:        return "Time-restricted eating & sugar-free perks"
        case .doomscroll: return "Doomscrolling & sleep"
        }
    }

    var symbol: String {
        switch self {
        case .nutrition:  return "leaf"
        case .calories:   return "scalemass"
        case .exercise:   return "figure.run"
        case .progress:   return "camera"
        case .junkfood:   return "heart.text.square"
        case .cravings:   return "waveform.path.ecg"
        case .lifestyle:  return "drop"
        case .tre:        return "clock"
        case .doomscroll: return "iphone.slash"
        }
    }
}
