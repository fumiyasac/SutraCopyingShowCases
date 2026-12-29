#if canImport(UIKit)
import ComposableArchitecture
import DesignSystem
import Domain
import SwiftUI

@ViewAction(for: StoryFeature.self)
public struct StoryView: View {
    @Bindable public var store: StoreOf<StoryFeature>

    public init(store: StoreOf<StoryFeature>) {
        self.store = store
    }

    public var body: some View {
        ZStack {
            KWColor.paper.ignoresSafeArea()
            switch store.status {
            case .idle, .loading:
                ProgressView().tint(KWColor.inkSecondary)
            case .failed:
                VStack(spacing: KWSpacing.m) {
                    Text("We couldn’t load this page.").foregroundStyle(KWColor.ink)
                    Button("Try again") { send(.tryAgainTapped) }
                        .buttonStyle(.borderedProminent)
                        .tint(KWColor.vermilion)
                }
            case .notFound:
                Text("This item is no longer available.")
                    .foregroundStyle(KWColor.ink)
            case .loaded:
                if let story = store.story {
                    body(for: story)
                }
            }
        }
        .task { send(.task) }
        .navigationTitle(store.story?.title ?? "")
        .navigationBarTitleDisplayMode(.inline)
    }

    @ViewBuilder
    private func body(for story: Story) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: KWSpacing.l) {
                KWCoverImage(photo: story.cover, aspect: KWAspect.story)
                VStack(alignment: .leading, spacing: 4) {
                    Text(story.title)
                        .font(.title2.weight(.semibold))
                        .foregroundStyle(KWColor.ink)
                    HStack {
                        Text(Self.format(date: story.publishedAt))
                        Text("· \(story.minutes) min read")
                    }
                    .font(.footnote)
                    .foregroundStyle(KWColor.inkSecondary)
                }

                saveButton

                ForEach(story.body, id: \.position) { paragraph in
                    VStack(alignment: .leading, spacing: KWSpacing.s) {
                        Text(paragraph.text)
                            .font(.body)
                            .foregroundStyle(KWColor.ink)
                            .lineSpacing(5)
                        if let photo = paragraph.photo {
                            KWCoverImage(photo: photo, aspect: KWAspect.story)
                                .clipShape(RoundedRectangle(cornerRadius: 12))
                        }
                    }
                }
            }
            .padding(.horizontal, KWSpacing.pageMargin)
            .padding(.vertical, KWSpacing.m)
        }
    }

    @ViewBuilder
    private var saveButton: some View {
        Button {
            send(.saveButtonTapped)
        } label: {
            HStack {
                Image(systemName: store.isSaved ? "bookmark.fill" : "bookmark")
                Text(store.isSaved
                     ? "Remove \(store.story?.title ?? "") from saved"
                     : "Save \(store.story?.title ?? "")")
                    .lineLimit(1)
                    .truncationMode(.tail)
            }
            .foregroundStyle(store.isSaved ? KWColor.vermilion : KWColor.ink)
            .padding(.vertical, KWSpacing.s)
            .padding(.horizontal, KWSpacing.m)
            .background(KWColor.surface)
            .clipShape(Capsule())
        }
        .disabled(store.saveButtonState != .enabled)
        .accessibilityIdentifier("story.\(store.storyID.rawValue).save")
    }

    private static func format(date: Date) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.timeZone = TimeZone(identifier: "Asia/Tokyo")
        f.setLocalizedDateFormatFromTemplate("MMM d, yyyy")
        return f.string(from: date)
    }
}
#endif
