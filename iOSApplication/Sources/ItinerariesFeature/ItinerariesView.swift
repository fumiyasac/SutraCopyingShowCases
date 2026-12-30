#if canImport(UIKit)
import ComposableArchitecture
import DesignSystem
import Domain
import PlaceFeature
import SwiftUI

@ViewAction(for: ItinerariesFeature.self)
public struct ItinerariesView: View {
    @Bindable public var store: StoreOf<ItinerariesFeature>

    public init(store: StoreOf<ItinerariesFeature>) {
        self.store = store
    }

    public var body: some View {
        NavigationStack(path: $store.scope(state: \.path, action: \.path)) {
            Group {
                if case .failed = store.status {
                    failure
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
                        .padding(.horizontal, KWSpacing.pageMargin)
                } else {
                    ScrollView {
                        VStack(alignment: .leading, spacing: KWSpacing.m) {
                            switch store.status {
                            case .idle, .loading:
                                skeleton
                            case .failed:
                                EmptyView()
                            case .loaded:
                                list
                            }
                        }
                        .padding(.horizontal, KWSpacing.pageMargin)
                        .padding(.vertical, KWSpacing.m)
                    }
                }
            }
            .background(KWColor.paper.ignoresSafeArea())
            .navigationTitle("Itineraries")
            .navigationBarTitleDisplayMode(.inline)
        } destination: { store in
            switch store.case {
            case .itinerary(let s): ItineraryDetailView(store: s)
            case .place(let s):     PlaceView(store: s)
            }
        }
        .task { send(.task) }
    }

    @ViewBuilder
    private var skeleton: some View {
        ForEach(0..<2, id: \.self) { _ in
            RoundedRectangle(cornerRadius: 12).fill(KWColor.surface).frame(height: 180)
        }
    }

    @ViewBuilder
    private var failure: some View {
        VStack(spacing: KWSpacing.m) {
            Text("We couldn’t load this page.").foregroundStyle(KWColor.ink)
            Button("Try again") { send(.tryAgainTapped) }
                .buttonStyle(.borderedProminent)
                .tint(KWColor.vermilion)
        }
    }

    @ViewBuilder
    private var list: some View {
        ForEach(store.items, id: \.id) { plan in
            Button { send(.rowTapped(plan.id)) } label: {
                VStack(alignment: .leading, spacing: KWSpacing.s) {
                    KWCoverImage(photo: plan.cover, aspect: KWAspect.plan)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                    Text(plan.title).font(.headline).foregroundStyle(KWColor.ink)
                    Text(plan.summary)
                        .font(.subheadline)
                        .foregroundStyle(KWColor.ink)
                        .lineLimit(2)
                    HStack(spacing: KWSpacing.s) {
                        Text("\(hoursMinutes(plan.totalMinutes))")
                        Text("·")
                        Text("\(plan.stopCount) stops")
                    }
                    .font(.caption)
                    .foregroundStyle(KWColor.moss)
                }
            }
            .buttonStyle(.plain)
        }
    }
}

@ViewAction(for: ItineraryDetailFeature.self)
public struct ItineraryDetailView: View {
    @Bindable public var store: StoreOf<ItineraryDetailFeature>

    public init(store: StoreOf<ItineraryDetailFeature>) {
        self.store = store
    }

    public var body: some View {
        ZStack {
            KWColor.paper.ignoresSafeArea()
            switch store.status {
            case .idle, .loading: ProgressView().tint(KWColor.inkSecondary)
            case .failed:
                VStack(spacing: KWSpacing.m) {
                    Text("We couldn’t load this page.").foregroundStyle(KWColor.ink)
                    Button("Try again") { send(.tryAgainTapped) }
                        .buttonStyle(.borderedProminent)
                        .tint(KWColor.vermilion)
                }
            case .notFound:
                Text("This item is no longer available.").foregroundStyle(KWColor.ink)
            case .loaded:
                if let it = store.itinerary { detail(for: it) }
            }
        }
        .task { send(.task) }
        .navigationTitle(store.itinerary?.title ?? "")
        .navigationBarTitleDisplayMode(.inline)
    }

    @ViewBuilder
    private func detail(for it: Itinerary) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: KWSpacing.l) {
                KWCoverImage(photo: it.cover, aspect: KWAspect.plan)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                Text(it.title).font(.title2.weight(.semibold)).foregroundStyle(KWColor.ink)
                Text(it.summary).font(.body).foregroundStyle(KWColor.ink).lineSpacing(4)
                HStack(spacing: KWSpacing.s) {
                    Text(hoursMinutes(it.totalMinutes))
                    Text("·")
                    Text("\(it.stopCount) stops")
                }
                .font(.footnote)
                .foregroundStyle(KWColor.moss)
                Text("Times are estimates.")
                    .font(.caption)
                    .foregroundStyle(KWColor.inkSecondary)

                ForEach(Array(it.stops.enumerated()), id: \.offset) { index, stop in
                    stopRow(index: index, stop: stop, isLast: index == it.stops.count - 1)
                }
            }
            .padding(.horizontal, KWSpacing.pageMargin)
            .padding(.vertical, KWSpacing.m)
        }
    }

    @ViewBuilder
    private func stopRow(index: Int, stop: Stop, isLast: Bool) -> some View {
        Button {
            send(.stopRowTapped(stop.placeID))
        } label: {
            VStack(alignment: .leading, spacing: KWSpacing.s) {
                HStack {
                    Text("\(index + 1)")
                        .font(.footnote.weight(.semibold))
                        .frame(width: 24, height: 24)
                        .background(KWColor.surface)
                        .clipShape(Circle())
                        .foregroundStyle(KWColor.ink)
                    Text(stop.placeID.rawValue)
                        .font(.headline)
                        .foregroundStyle(KWColor.ink)
                    Spacer()
                    Text("\(stop.stayMinutes) min stay")
                        .font(.caption)
                        .foregroundStyle(KWColor.inkSecondary)
                }
                if !isLast, let mode = stop.nextMode, stop.nextMinutes > 0 {
                    Text("\(mode.displayName) \(stop.nextMinutes) min to the next stop")
                        .font(.caption)
                        .foregroundStyle(KWColor.moss)
                        .padding(.leading, 32)
                }
            }
            .padding(KWSpacing.m)
            .background(KWColor.surface)
            .clipShape(RoundedRectangle(cornerRadius: 12))
        }
        .buttonStyle(.plain)
    }
}

private func hoursMinutes(_ minutes: Int) -> String {
    let h = minutes / 60
    let m = minutes % 60
    if h == 0 { return "\(m) min" }
    if m == 0 { return h == 1 ? "1 hr" : "\(h) hr" }
    return "\(h) hr \(m) min"
}
#endif
