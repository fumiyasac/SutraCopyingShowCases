#if canImport(UIKit)
import ComposableArchitecture
import DesignSystem
import Domain
import GalleryFeature
import SwiftUI

@ViewAction(for: PlaceFeature.self)
public struct PlaceView: View {
    @Bindable public var store: StoreOf<PlaceFeature>

    public init(store: StoreOf<PlaceFeature>) {
        self.store = store
    }

    public var body: some View {
        ZStack {
            KWColor.paper.ignoresSafeArea()

            Group {
                switch store.status {
                case .idle, .loading:
                    PlaceSkeleton()
                case .loaded:
                    if let place = store.place {
                        PlaceContent(
                            place: place,
                            showsRelatedStories: store.showsRelatedStories,
                            onPhotoTap: { send(.photoTapped(index: $0)) }
                        )
                    }
                case .notFound:
                    FullMessage(text: "This item is no longer available.")
                case .failed:
                    FullMessage(text: "We couldn’t load this page.", retry: { send(.tryAgainTapped) })
                }
            }

            if let g = store.scope(\.gallery, action: \.gallery) {
                GalleryView(store: g)
                    .transition(
                        .asymmetric(
                            insertion: .scale(scale: 0.92).combined(with: .opacity),
                            removal: .scale(scale: 0.92).combined(with: .opacity)
                        )
                    )
                    .zIndex(10)
            }
        }
        .animation(.spring(response: 0.35, dampingFraction: 0.85), value: store.gallery != nil)
        .task { send(.task) }
        .navigationTitle(store.place?.title ?? "")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(.visible, for: .navigationBar)
    }
}

// MARK: - Content

private struct PlaceContent: View {
    let place: Place
    let showsRelatedStories: Bool
    let onPhotoTap: (Int) -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: KWSpacing.l) {
                KWCoverImage(photo: place.cover, aspect: KWAspect.hero)

                VStack(alignment: .leading, spacing: KWSpacing.s) {
                    Text(place.title)
                        .font(.title2.weight(.semibold))
                        .foregroundStyle(KWColor.ink)
                    Text(place.area)
                        .font(.footnote)
                        .foregroundStyle(KWColor.inkSecondary)
                    if place.isSample {
                        Text("Sample listing")
                            .font(.caption.weight(.semibold))
                            .padding(.horizontal, KWSpacing.xs)
                            .padding(.vertical, 2)
                            .background(KWColor.tile(for: place.category))
                            .clipShape(Capsule())
                            .foregroundStyle(KWColor.ink)
                    }
                    if place.isEvent, let start = place.startsAt, let end = place.endsAt {
                        Text(Self.eventRange(start: start, end: end))
                            .font(.footnote)
                            .foregroundStyle(KWColor.moss)
                    }
                }

                Text(place.summary)
                    .font(.body)
                    .foregroundStyle(KWColor.ink)
                    .lineSpacing(4)

                if place.photos.count > 1 {
                    PhotoStrip(photos: place.photos, onTap: onPhotoTap)
                }

                if let notes = place.notes, !notes.isEmpty {
                    SectionHeading("Visit notes")
                    Text(notes)
                        .font(.body)
                        .foregroundStyle(KWColor.ink)
                        .lineSpacing(4)
                }

                if showsRelatedStories, !place.relatedStoryIDs.isEmpty {
                    SectionHeading("Related stories")
                    // Rendering of relatedStories is minimal here; a richer
                    // E03 card arrives alongside S02 implementation.
                    ForEach(place.relatedStoryIDs, id: \.rawValue) { id in
                        Text(id.rawValue)
                            .font(.footnote)
                            .foregroundStyle(KWColor.moss)
                    }
                }

                Text("Images are illustrative.")
                    .font(.caption)
                    .foregroundStyle(KWColor.inkSecondary)
            }
            .padding(.horizontal, KWSpacing.pageMargin)
            .padding(.bottom, KWSpacing.xl)
        }
    }

    private static func eventRange(start: Date, end: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone(identifier: "Asia/Tokyo")
        formatter.setLocalizedDateFormatFromTemplate("MMM d")
        let s = formatter.string(from: start)
        let e = formatter.string(from: end)
        let yearFormatter = DateFormatter()
        yearFormatter.locale = Locale(identifier: "en_US_POSIX")
        yearFormatter.timeZone = TimeZone(identifier: "Asia/Tokyo")
        yearFormatter.dateFormat = "yyyy"
        let year = yearFormatter.string(from: end)
        return "\(s) – \(e), \(year) · Kanazawa time"
    }
}

private struct PhotoStrip: View {
    let photos: [Photo]
    let onTap: (Int) -> Void

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: KWSpacing.s) {
                ForEach(Array(photos.enumerated()), id: \.offset) { index, photo in
                    Button {
                        onTap(index)
                    } label: {
                        KWCoverImage(photo: photo, aspect: KWAspect.place)
                            .frame(width: 220, height: 220 / KWAspect.place)
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(photo.alt)
                }
            }
            .padding(.horizontal, KWSpacing.pageMargin)
        }
        .padding(.horizontal, -KWSpacing.pageMargin)
    }
}

private struct SectionHeading: View {
    let text: String
    init(_ text: String) { self.text = text }
    var body: some View {
        Text(text)
            .font(.title3.weight(.semibold))
            .foregroundStyle(KWColor.ink)
    }
}

private struct PlaceSkeleton: View {
    var body: some View {
        VStack(spacing: KWSpacing.l) {
            Rectangle()
                .fill(KWColor.surface)
                .aspectRatio(KWAspect.hero, contentMode: .fill)
                .frame(maxWidth: .infinity)
                .clipped()
            VStack(alignment: .leading, spacing: KWSpacing.s) {
                Rectangle().fill(KWColor.surface).frame(height: 24)
                Rectangle().fill(KWColor.surface).frame(height: 14).frame(maxWidth: 160, alignment: .leading)
            }
            .padding(.horizontal, KWSpacing.pageMargin)
            Spacer()
        }
    }
}

private struct FullMessage: View {
    let text: String
    var retry: (() -> Void)?

    var body: some View {
        VStack(spacing: KWSpacing.m) {
            Text(text)
                .font(.body)
                .foregroundStyle(KWColor.ink)
                .multilineTextAlignment(.center)
            if let retry {
                Button("Try again", action: retry)
                    .buttonStyle(.borderedProminent)
                    .tint(KWColor.vermilion)
            }
        }
        .padding(KWSpacing.pageMargin)
    }
}
#endif
