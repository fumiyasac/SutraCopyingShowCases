#if canImport(UIKit)
import ComposableArchitecture
import DesignSystem
import Domain
import SwiftUI
import UIKit

@ViewAction(for: GalleryFeature.self)
public struct GalleryView: View {
    @Bindable public var store: StoreOf<GalleryFeature>
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var dragOffset: CGSize = .zero
    @State private var isZoomed: Bool = false

    private let dismissThreshold: CGFloat = 140

    public init(store: StoreOf<GalleryFeature>) {
        self.store = store
    }

    public var body: some View {
        let dismissProgress = min(1, abs(dragOffset.height) / 400)

        ZStack {
            Color.black
                .opacity(0.96 * (1 - Double(dismissProgress) * 0.55))
                .ignoresSafeArea()

            // Pager: translates and scales with the drag-to-dismiss gesture.
            Group {
                if reduceMotion {
                    reduceMotionPager
                } else {
                    TabView(selection: $store.currentIndex.sending(\.view.indexChanged)) {
                        ForEach(Array(store.photos.enumerated()), id: \.offset) { index, photo in
                            ZoomableImage(photo: photo, isZoomed: $isZoomed)
                                .tag(index)
                                .padding(.horizontal, KWSpacing.m)
                        }
                    }
                    .tabViewStyle(.page(indexDisplayMode: .never))
                }
            }
            .offset(dragOffset)
            .scaleEffect(1 - dismissProgress * 0.08)

            // Caption + page indicator stay anchored; the drag gesture also
            // ignores touches here so the dots and counter don't move.
            VStack {
                Spacer()
                VStack(spacing: KWSpacing.s) {
                    if let caption = store.currentPhoto?.caption, !caption.isEmpty {
                        Text(caption)
                            .font(.footnote)
                            .foregroundStyle(.white.opacity(0.85))
                            .padding(.horizontal, KWSpacing.pageMargin)
                            .multilineTextAlignment(.center)
                    }
                    if store.showsPaging {
                        PageDots(count: store.photos.count, index: store.currentIndex)
                        Text(store.positionText)
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.white.opacity(0.75))
                            .accessibilityIdentifier("gallery.position")
                    }
                }
                .padding(.bottom, KWSpacing.l)
            }
            .allowsHitTesting(false)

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
            .opacity(1 - dismissProgress)
        }
        .statusBar(hidden: true)
        .simultaneousGesture(dismissDragGesture, including: isZoomed ? .subviews : .all)
    }

    // MARK: - Pull-to-dismiss

    private var dismissDragGesture: some Gesture {
        DragGesture(minimumDistance: 10)
            .onChanged { value in
                // Follow the finger on the vertical axis; allow a small amount
                // of horizontal drift so TabView paging still wins for mostly
                // horizontal swipes.
                guard abs(value.translation.height) > abs(value.translation.width) else { return }
                dragOffset = CGSize(width: value.translation.width * 0.2, height: value.translation.height)
            }
            .onEnded { value in
                let shouldDismiss = abs(value.translation.height) > dismissThreshold
                    || abs(value.predictedEndTranslation.height) > dismissThreshold * 2
                if shouldDismiss {
                    withAnimation(.easeOut(duration: 0.2)) {
                        dragOffset = CGSize(width: 0, height: value.translation.height > 0 ? 800 : -800)
                    }
                    send(.closeButtonTapped)
                } else {
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                        dragOffset = .zero
                    }
                }
            }
    }

    // MARK: - Reduce Motion pager

    @ViewBuilder
    private var reduceMotionPager: some View {
        if let photo = store.currentPhoto {
            ZStack {
                ZoomableImage(photo: photo, isZoomed: $isZoomed)
                    .padding(.horizontal, KWSpacing.m)
                    .id(photo.id)
                    .transition(.opacity)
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

// MARK: - Page dots

private struct PageDots: View {
    let count: Int
    let index: Int
    var body: some View {
        HStack(spacing: 6) {
            ForEach(0..<count, id: \.self) { i in
                Circle()
                    .fill(i == index ? Color.white : Color.white.opacity(0.35))
                    .frame(width: 6, height: 6)
            }
        }
        .accessibilityHidden(true)
    }
}

// MARK: - Pinch-to-zoom image
//
// Backed by UIScrollView so pinch/pan survive the UIPageViewController that
// TabView(.page) wraps around us. SwiftUI's MagnificationGesture loses to
// that page view's own gesture recognizers.

private struct ZoomableImage: View {
    let photo: Photo
    @Binding var isZoomed: Bool

    var body: some View {
        ZoomableScrollView(isZoomed: $isZoomed) {
            KWImage.named(photo.assetKey)
                .resizable()
                .scaledToFit()
                .accessibilityLabel(photo.alt)
        }
    }
}

private struct ZoomableScrollView<Content: View>: UIViewRepresentable {
    @Binding var isZoomed: Bool
    let content: () -> Content

    init(isZoomed: Binding<Bool>, @ViewBuilder content: @escaping () -> Content) {
        self._isZoomed = isZoomed
        self.content = content
    }

    func makeCoordinator() -> Coordinator { Coordinator(isZoomed: $isZoomed) }

    func makeUIView(context: Context) -> UIScrollView {
        let scroll = UIScrollView()
        scroll.minimumZoomScale = 1
        scroll.maximumZoomScale = 4
        scroll.showsHorizontalScrollIndicator = false
        scroll.showsVerticalScrollIndicator = false
        scroll.bouncesZoom = true
        scroll.delegate = context.coordinator
        scroll.backgroundColor = .clear
        scroll.contentInsetAdjustmentBehavior = .never

        let host = UIHostingController(rootView: content())
        host.view.backgroundColor = .clear
        host.view.translatesAutoresizingMaskIntoConstraints = false
        scroll.addSubview(host.view)
        NSLayoutConstraint.activate([
            host.view.leadingAnchor.constraint(equalTo: scroll.contentLayoutGuide.leadingAnchor),
            host.view.trailingAnchor.constraint(equalTo: scroll.contentLayoutGuide.trailingAnchor),
            host.view.topAnchor.constraint(equalTo: scroll.contentLayoutGuide.topAnchor),
            host.view.bottomAnchor.constraint(equalTo: scroll.contentLayoutGuide.bottomAnchor),
            host.view.widthAnchor.constraint(equalTo: scroll.frameLayoutGuide.widthAnchor),
            host.view.heightAnchor.constraint(equalTo: scroll.frameLayoutGuide.heightAnchor),
        ])
        context.coordinator.hosted = host.view

        let doubleTap = UITapGestureRecognizer(
            target: context.coordinator,
            action: #selector(Coordinator.handleDoubleTap(_:))
        )
        doubleTap.numberOfTapsRequired = 2
        scroll.addGestureRecognizer(doubleTap)

        return scroll
    }

    func updateUIView(_ uiView: UIScrollView, context: Context) {}

    final class Coordinator: NSObject, UIScrollViewDelegate {
        @Binding var isZoomed: Bool
        weak var hosted: UIView?

        init(isZoomed: Binding<Bool>) {
            self._isZoomed = isZoomed
        }

        func viewForZooming(in scrollView: UIScrollView) -> UIView? { hosted }

        func scrollViewDidZoom(_ scrollView: UIScrollView) {
            let zoomed = scrollView.zoomScale > 1.02
            if isZoomed != zoomed { isZoomed = zoomed }
        }

        @objc func handleDoubleTap(_ gr: UITapGestureRecognizer) {
            guard let scroll = gr.view as? UIScrollView else { return }
            if scroll.zoomScale > 1 {
                scroll.setZoomScale(1, animated: true)
            } else {
                let point = gr.location(in: hosted)
                let target: CGFloat = 2
                let size = scroll.bounds.size
                let w = size.width / target
                let h = size.height / target
                let rect = CGRect(x: point.x - w / 2, y: point.y - h / 2, width: w, height: h)
                scroll.zoom(to: rect, animated: true)
            }
        }
    }
}
#endif
