#if canImport(UIKit)
import ComposableArchitecture
import DesignSystem
import Domain
import SwiftUI

@ViewAction(for: GalleryFeature.self)
public struct GalleryView: View {
    @Bindable public var store: StoreOf<GalleryFeature>
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    public init(store: StoreOf<GalleryFeature>) {
        self.store = store
    }

    public var body: some View {
        ZStack {
            Color.black.opacity(0.96).ignoresSafeArea()

            VStack(spacing: KWSpacing.m) {
                if reduceMotion {
                    // Reduce Motion: cross-fade between photos instead of the
                    // sliding page indicator (spec §07 "Reduce Motion: どちらも
                    // クロスフェードに替える。操作の結果は同じにする").
                    reduceMotionPager
                } else {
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
                }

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

    // MARK: - Reduce Motion pager

    @ViewBuilder
    private var reduceMotionPager: some View {
        if let photo = store.currentPhoto {
            ZStack {
                KWImage.named(photo.assetKey)
                    .resizable()
                    .scaledToFit()
                    .padding(.horizontal, KWSpacing.m)
                    .accessibilityLabel(photo.alt)
                    .id(photo.id)                         // trigger transition
                    .transition(.opacity)                 // cross-fade
            }
            .animation(.easeInOut(duration: 0.2), value: store.currentIndex)

            if store.showsPaging {
                HStack(spacing: KWSpacing.l) {
                    Button {
                        send(.indexChanged(max(0, store.currentIndex - 1)))
                    } label: {
                        Image(systemName: "chevron.left")
                            .foregroundStyle(.white)
                            .padding(KWSpacing.m)
                            .background(.ultraThinMaterial, in: Circle())
                    }
                    .disabled(store.currentIndex == 0)
                    .accessibilityLabel("Previous photo")

                    Button {
                        send(.indexChanged(min(store.photos.count - 1, store.currentIndex + 1)))
                    } label: {
                        Image(systemName: "chevron.right")
                            .foregroundStyle(.white)
                            .padding(KWSpacing.m)
                            .background(.ultraThinMaterial, in: Circle())
                    }
                    .disabled(store.currentIndex == store.photos.count - 1)
                    .accessibilityLabel("Next photo")
                }
            }
        }
    }
}
#endif
