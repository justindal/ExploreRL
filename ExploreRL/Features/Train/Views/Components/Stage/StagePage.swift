import SwiftUI

extension EnvironmentValues {
    @Entry var stageFillsWidth = true
    @Entry var stageStylesStatusBar = true
    @Entry var stageHeaderIsPinned = false
}

struct StagePage<Header: View, Sheet: View, Title: View>: View {
    let poster: EnvironmentPoster
    var progress = 0.0
    var pinsHeader = false
    @ViewBuilder let header: Header
    @ViewBuilder let sheet: Sheet
    @ViewBuilder let title: (StageScrollState) -> Title
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.stageStylesStatusBar) private var stylesStatusBar
    @Environment(\.verticalSizeClass) private var verticalSizeClass
    @Environment(\.accessibilityReduceMotion) private var reducesMotion
    @State private var headerHeight = 0.0
    @State private var titleBottom = 0.0
    @State private var screenHeight = 0.0
    @State private var scroll = StageScrollState()

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                header
                    .environment(\.previewMaximumHeight, maximumPictureHeight)
                    .environment(\.previewMaximumScale, 3)
                    .environment(\.stageHeaderIsPinned, pinsHeader)
                    .coordinateSpace(.stageHeader)
                    .onGeometryChange(for: Double.self) { $0.size.height } action: {
                        headerHeight = $0
                    }
                    .onPreferenceChange(StageTitleKey.self) { [$titleBottom] in
                        $titleBottom.wrappedValue = $0
                    }
                    .modify(if: pinsHeader) { $0.pinnedBehindSheet(shrinks: !reducesMotion) }
                    .padding(.bottom, Self.sheetOverlap)
                    .background {
                        poster.background
                            .padding(.top, -1_000)
                            .padding(.horizontal, verticalSizeClass == .compact ? -100 : 0)
                    }
                sheet
                    .padding(.vertical, 26)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background {
                        UnevenRoundedRectangle(
                            topLeadingRadius: 36, topTrailingRadius: 36, style: .continuous
                        )
                        .fill(AppColor.paper)
                        .shadow(color: .black.opacity(pinsHeader ? 0.2 : 0), radius: 16)
                        .padding(.bottom, pinsHeader ? -1_000 : 0)
                    }
                    .padding(.top, -Self.sheetOverlap)
            }
        }
        .onGeometryChange(for: Double.self) {
            $0.size.height + $0.safeAreaInsets.top + $0.safeAreaInsets.bottom
        } action: {
            screenHeight = $0
        }
        .onScrollGeometryChange(for: StageScrollState.self) { [headerHeight, titleBottom, pinsHeader] geometry in
            StageScrollState(
                offset: geometry.contentOffset.y + geometry.contentInsets.top,
                headerHeight: headerHeight, titleBottom: titleBottom, pinsHeader: pinsHeader)
        } action: { _, state in
            scroll = state
        }
        .withoutTopEdgeEffect()
        .overlay(alignment: .top) {
            StageNavigationBackground(
                color: pinsHeader ? AppColor.paper : poster.background, progress: progress,
                scroll: scroll)
        }
        .toolbar {
            if #available(iOS 26, macOS 26, *) {
                titleItem.sharedBackgroundVisibility(.hidden)
            } else {
                titleItem
            }
        }
        #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(.hidden, for: .navigationBar)
            .toolbarColorScheme(navigationColorScheme, for: .navigationBar)
            .modify(if: stylesStatusBar) {
                $0.statusBarColorScheme(navigationColorScheme ?? colorScheme)
            }
        #endif
        .background(AppColor.paper)
    }

    private var titleItem: ToolbarItem<Void, some View> {
        ToolbarItem(placement: .principal) {
            if scroll.title > 0 {
                title(scroll)
            } else {
                Text(verbatim: "").accessibilityHidden(true)
            }
        }
    }

    private var navigationColorScheme: ColorScheme? {
        guard scroll.sheet <= 0.5 else { return nil }
        return poster.usesDarkInk ? .light : .dark
    }

    private var maximumPictureHeight: Double {
        max(220, screenHeight * (verticalSizeClass == .compact ? 0.5 : 0.62))
    }

    private static var sheetOverlap: CGFloat { 36 }
}

private struct StageTitleKey: PreferenceKey {
    static let defaultValue = 0.0

    static func reduce(value: inout Double, nextValue: () -> Double) {
        value = max(value, nextValue())
    }
}

extension CoordinateSpaceProtocol where Self == NamedCoordinateSpace {
    fileprivate static var stageHeader: NamedCoordinateSpace { .named("stageHeader") }
}

extension View {
    fileprivate func pinnedBehindSheet(shrinks: Bool) -> some View {
        visualEffect { content, proxy in
            let covered = max(0, -proxy.frame(in: .scrollView(axis: .vertical)).minY)
            let amount = min(1, covered / max(1, proxy.size.height))
            return content
                .scaleEffect(shrinks ? 1 - 0.08 * amount : 1)
                .offset(y: covered)
        }
    }

    func stageTitle() -> some View {
        background {
            GeometryReader { proxy in
                Color.clear.preference(
                    key: StageTitleKey.self, value: proxy.frame(in: .stageHeader).maxY)
            }
        }
    }
}
