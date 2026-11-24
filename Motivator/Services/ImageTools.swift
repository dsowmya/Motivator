import UIKit
import ImageIO

enum ImageTools {
    /// Memory-friendly downsampled load that respects EXIF orientation.
    static func thumbnail(url: URL, maxPixel: CGFloat) -> UIImage? {
        guard let src = CGImageSourceCreateWithURL(url as CFURL, nil) else { return nil }
        return thumbnail(from: src, maxPixel: maxPixel)
    }

    /// Re-encodes picked photo data as a reasonably sized JPEG.
    static func downscaledJPEG(from data: Data, maxPixel: CGFloat = 1600, quality: CGFloat = 0.85) -> Data? {
        guard let src = CGImageSourceCreateWithData(data as CFData, nil),
              let image = thumbnail(from: src, maxPixel: maxPixel) else { return nil }
        return image.jpegData(compressionQuality: quality)
    }

    private static func thumbnail(from src: CGImageSource, maxPixel: CGFloat) -> UIImage? {
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceShouldCacheImmediately: true,
            kCGImageSourceThumbnailMaxPixelSize: maxPixel
        ]
        guard let cg = CGImageSourceCreateThumbnailAtIndex(src, 0, options as CFDictionary) else { return nil }
        return UIImage(cgImage: cg)
    }
}
