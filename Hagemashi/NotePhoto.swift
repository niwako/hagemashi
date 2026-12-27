import ImageIO
import SwiftUI
import UIKit

/// A photo saved with an accomplishment.
struct NotePhoto: View {
    let data: Data

    var body: some View {
        if let image = UIImage(data: data) {
            Image(uiImage: image)
                .resizable()
                .scaledToFit()
                .clipShape(.rect(cornerRadius: 16))
                .accessibilityLabel("Your photo")
        }
    }
}

enum PhotoProcessor {
    /// Shrinks a photo to a sensible size for the app. Redrawing it also drops hidden details
    /// such as where it was taken. Returns nil if the data isn't an image.
    @concurrent
    nonisolated static func prepare(_ data: Data) async -> Data? {
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: 1600,
        ]
        guard
            let source = CGImageSourceCreateWithData(data as CFData, nil),
            let image = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary)
        else { return nil }
        return UIImage(cgImage: image).jpegData(compressionQuality: 0.8)
    }
}
