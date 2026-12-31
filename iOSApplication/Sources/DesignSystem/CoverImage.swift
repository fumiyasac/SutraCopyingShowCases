#if canImport(UIKit)
import SwiftUI
import Domain

/// Fills to the given aspect and clips. Falls back to the paper placeholder
/// when the asset is missing. Decorative by default; pass `alt` to make the
/// image announce its content to VoiceOver.
public struct KWCoverImage: View {
    let photo: Photo?
    let aspect: CGFloat

    public init(photo: Photo?, aspect: CGFloat = KWAspect.place) {
        self.photo = photo
        self.aspect = aspect
    }

    public var body: some View {
        Color.clear
            .aspectRatio(aspect, contentMode: .fit)
            .overlay {
                if let photo, KWImage.exists(photo.assetKey) {
                    KWImage.named(photo.assetKey)
                        .resizable()
                        .scaledToFill()
                } else {
                    KWPhotoPlaceholder(aspect: aspect)
                }
            }
            .clipped()
            .accessibilityLabel(photo?.alt ?? "")
            .accessibilityHidden(photo == nil)
    }
}
#endif
