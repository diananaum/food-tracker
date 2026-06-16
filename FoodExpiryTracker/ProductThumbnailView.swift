import SwiftUI

#if os(iOS)
import UIKit
typealias ProductPlatformImage = UIImage
#elseif os(visionOS)
import UIKit
typealias ProductPlatformImage = UIImage
#elseif os(macOS)
import AppKit
typealias ProductPlatformImage = NSImage
#endif

struct ProductThumbnailView: View {
    let imageURLString: String?
    let photoData: Data?
    let category: ProductCategory
    let status: ExpiryStatus
    var size: CGFloat = 44

    var body: some View {
        Group {
            if let photoData,
               let image = ProductPlatformImage(data: photoData) {
                platformImageView(image)
            } else if let imageURLString,
                      let url = URL(string: imageURLString) {
                AsyncImage(url: url) { phase in
                    switch phase {
                    case .empty:
                        ProgressView()
                            .frame(width: size, height: size)
                    case .success(let image):
                        image
                            .resizable()
                            .scaledToFill()
                    case .failure:
                        fallbackIcon
                    @unknown default:
                        fallbackIcon
                    }
                }
            } else {
                fallbackIcon
            }
        }
        .frame(width: size, height: size)
        .clipShape(RoundedRectangle(cornerRadius: 8))
        .overlay {
            RoundedRectangle(cornerRadius: 8)
                .stroke(.quaternary, lineWidth: 1)
        }
    }

    @ViewBuilder
    private func platformImageView(_ image: ProductPlatformImage) -> some View {
#if os(iOS)
        Image(uiImage: image)
            .resizable()
            .scaledToFill()
#elseif os(visionOS)
        Image(uiImage: image)
            .resizable()
            .scaledToFill()
#elseif os(macOS)
        Image(nsImage: image)
            .resizable()
            .scaledToFill()
#endif
    }

    private var fallbackIcon: some View {
        Image(systemName: category.systemImage)
            .font(.title3)
            .foregroundStyle(status.tint)
            .frame(width: size, height: size)
            .background(status.tint.opacity(0.12))
    }
}
