import SwiftUI

struct GalleryItem: Identifiable, Hashable {
    let id: String
    let fileURL: URL?        // nil → built-in placeholder card
    let caption: String
    let symbol: String
    let gradientIndex: Int
}

enum GalleryLibrary {
    private static let imageExtensions: Set<String> = ["jpg", "jpeg", "png", "heic", "webp"]

    private static let affirmations = [
        "Strong looks like showing up.",
        "Move because you can.",
        "Every step counts.",
        "Stretch, breathe, begin.",
        "Progress, not perfection.",
        "Your body is your teammate.",
        "Small steps, big shifts.",
        "Calm, strong, capable."
    ]

    private static let placeholderSymbols = [
        "figure.run", "figure.strengthtraining.traditional", "figure.yoga", "figure.walk",
        "figure.flexibility", "figure.cooldown", "figure.highintensity.intervaltraining", "figure.mind.and.body"
    ]

    static func load() -> [GalleryItem] {
        let urls = Bundle.main.urls(forResourcesWithExtension: nil, subdirectory: "Gallery") ?? []
        let images = urls
            .filter { imageExtensions.contains($0.pathExtension.lowercased()) }
            .sorted { $0.lastPathComponent < $1.lastPathComponent }

        guard !images.isEmpty else {
            return placeholderSymbols.enumerated().map { i, symbol in
                GalleryItem(id: "placeholder-\(i)", fileURL: nil,
                            caption: affirmations[i % affirmations.count], symbol: symbol, gradientIndex: i)
            }
        }

        let captions = loadCaptions()
        return images.enumerated().map { i, url in
            GalleryItem(id: url.lastPathComponent, fileURL: url,
                        caption: captions[url.lastPathComponent] ?? affirmations[i % affirmations.count],
                        symbol: "figure.run", gradientIndex: i)
        }
    }

    private static func loadCaptions() -> [String: String] {
        guard let url = Bundle.main.url(forResource: "captions", withExtension: "json", subdirectory: "Gallery"),
              let data = try? Data(contentsOf: url),
              let dict = try? JSONDecoder().decode([String: String].self, from: data) else { return [:] }
        return dict
    }

    static var gradients: [[Color]] {
        [
            [.orange, .pink], [.teal, .blue], [.purple, .indigo], [.green, .mint],
            [.pink, .purple], [.blue, .cyan], [.yellow, .orange], [.indigo, .teal]
        ]
    }
}

struct GalleryView: View {
    @State private var items: [GalleryItem] = []
    @State private var selected: GalleryItem?

    private let columns = [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)]

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVGrid(columns: columns, spacing: 12) {
                    ForEach(items) { item in
                        Button { selected = item } label: {
                            GalleryCard(item: item)
                                .frame(height: 220)
                                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding()

                if items.allSatisfy({ $0.fileURL == nil }) {
                    Text("These are placeholders. Add your own royalty-free images (Pexels, Unsplash) to the Gallery folder in Xcode and they'll appear here.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .padding(.horizontal)
                        .padding(.bottom)
                }
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Motivation")
            .navigationBarTitleDisplayMode(.inline)
            .onAppear { if items.isEmpty { items = GalleryLibrary.load() } }
            .fullScreenCover(item: $selected) { item in
                GalleryViewer(items: items, start: item)
            }
        }
    }
}

struct GalleryCard: View {
    let item: GalleryItem

    var body: some View {
        ZStack(alignment: .bottomLeading) {
            if let url = item.fileURL {
                GeometryReader { geo in
                    FileImage(url: url, maxPixel: 900)
                        .frame(width: geo.size.width, height: geo.size.height)
                        .clipped()
                }
            } else {
                let colors = GalleryLibrary.gradients[item.gradientIndex % GalleryLibrary.gradients.count]
                LinearGradient(colors: colors, startPoint: .topLeading, endPoint: .bottomTrailing)
                Image(systemName: item.symbol)
                    .font(.system(size: 64, weight: .regular))
                    .foregroundColor(.white.opacity(0.9))
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }

            LinearGradient(colors: [.clear, .black.opacity(0.55)], startPoint: .center, endPoint: .bottom)
            Text(item.caption)
                .font(.footnote.weight(.semibold))
                .foregroundColor(.white)
                .padding(10)
        }
    }
}

struct GalleryViewer: View {
    let items: [GalleryItem]
    @State var current: String
    @Environment(\.dismiss) private var dismiss

    init(items: [GalleryItem], start: GalleryItem) {
        self.items = items
        _current = State(initialValue: start.id)
    }

    var body: some View {
        ZStack(alignment: .topTrailing) {
            Color.black.ignoresSafeArea()
            TabView(selection: $current) {
                ForEach(items) { item in
                    GalleryCard(item: item)
                        .ignoresSafeArea()
                        .tag(item.id)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .never))

            Button { dismiss() } label: {
                Image(systemName: "xmark.circle.fill")
                    .font(.title)
                    .foregroundColor(.white.opacity(0.9))
                    .padding()
            }
        }
    }
}
