import SwiftUI
import UIKit

/// Rounded grouped card used across the Home screen.
struct Card<Content: View>: View {
    let title: String?
    let symbol: String?
    let content: Content

    init(_ title: String? = nil, symbol: String? = nil, @ViewBuilder content: () -> Content) {
        self.title = title
        self.symbol = symbol
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            if let title {
                HStack(spacing: 6) {
                    if let symbol { Image(systemName: symbol).foregroundColor(.accentColor) }
                    Text(title).font(.headline)
                }
            }
            content
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}

/// Loads a downsampled local image off the main thread.
struct FileImage: View {
    let url: URL
    var maxPixel: CGFloat = 800
    var contentMode: ContentMode = .fill

    @State private var image: UIImage?

    var body: some View {
        ZStack {
            if let image {
                Image(uiImage: image)
                    .resizable()
                    .aspectRatio(contentMode: contentMode)
            } else {
                Color.gray.opacity(0.15)
            }
        }
        .task(id: url) {
            let target = url
            let size = maxPixel
            image = await Task.detached(priority: .utility) {
                ImageTools.thumbnail(url: target, maxPixel: size)
            }.value
        }
    }
}
