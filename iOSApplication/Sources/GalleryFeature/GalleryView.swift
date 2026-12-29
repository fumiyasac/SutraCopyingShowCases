#if canImport(UIKit)
import ComposableArchitecture
import DesignSystem
import Domain
import SwiftUI

@ViewAction(for: GalleryFeature.self)
public struct GalleryView: View {
    @Bindable public var store: StoreOf<GalleryFeature>

    public init(store: StoreOf<GalleryFeature>) {
        self.store = store
    }

    public var body: some View {
        ZStack {
            Color.black.opacity(0.96).ignoresSafeArea()

            VStack(spacing: KWSpacing.m) {
                TabView(selection: $store.currentIndex.sending(\.view.indexChanged)) {
                    ForEach(Array(store.photos.enumerated()), id: \.offset) { index, photo in
                        KWImage.named(photo.assetKey)
                            .resizable()
                            .scaledToFit()
                            .accessibilityLabel(photo.alt)
                            .tag(index)
                            .padding(.horizontal, KWSpacing.m)
                    }
                }
                .tabViewStyle(.page(indexDisplayMode: store.showsPaging ? .automatic : .never))

                if let caption = store.currentPhoto?.caption, !caption.isEmpty {
                    Text(caption)
                        .font(.footnote)
                        .foregroundStyle(.white.opacity(0.85))
                        .padding(.horizontal, KWSpacing.pageMargin)
                        .multilineTextAlignment(.center)
                }

                if store.showsPaging {
                    Text(store.positionText)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.white.opacity(0.75))
                        .accessibilityIdentifier("gallery.position")
                }
            }

            VStack {
                HStack {
                    Spacer()
                    Button {
                        send(.closeButtonTapped)
                    } label: {
                        Image(systemName: "xmark")
                            .font(.title3.weight(.semibold))
                            .foregroundStyle(.white)
                            .padding(KWSpacing.s)
                            .background(.ultraThinMaterial, in: Circle())
                    }
                    .accessibilityLabel("Close")
                    .accessibilityIdentifier("gallery.close")
                    .padding(KWSpacing.m)
                }
                Spacer()
            }
        }
        .statusBar(hidden: true)
    }
}
#endif
