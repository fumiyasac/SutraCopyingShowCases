#if canImport(UIKit)
import SwiftUI
import Domain

public enum KWImage {
    /// Returns a bundle-local Image for an asset key, or a paper-colored
    /// placeholder when the asset is missing (spec §04 missing-image rule).
    public static func named(_ assetKey: String) -> Image {
        if UIImage(named: assetKey, in: .module, with: nil) != nil {
            return Image(assetKey, bundle: .module)
        }
        return Image(systemName: "photo")
    }

    public static func exists(_ assetKey: String) -> Bool {
        UIImage(named: assetKey, in: .module, with: nil) != nil
    }

    public static func cover(for photo: Photo) -> Image { named(photo.assetKey) }
}

/// Paper-colored placeholder matching the feature image's aspect, used when
/// the asset catalog has no matching key.
public struct KWPhotoPlaceholder: View {
    let aspect: CGFloat

    public init(aspect: CGFloat = KWAspect.place) {
        self.aspect = aspect
    }

    public var body: some View {
        ZStack {
            KWColor.paper
            Image(systemName: "photo")
                .foregroundStyle(KWColor.inkSecondary)
                .font(.title2)
        }
        .aspectRatio(aspect, contentMode: .fit)
        .accessibilityHidden(true)
    }
}
#endif
