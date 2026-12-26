import SwiftUI

extension EnvironmentValues {
    @Entry var stageTopInset: CGFloat = 0
    @Entry var stageFillsWidth = true
    @Entry var stageStylesStatusBar = true
}

struct StagePage<Header: View, Sheet: View, Title: View>: View {
    let poster: EnvironmentPoster
    var progress = 0.0
    @ViewBuilder let header: Header
    @ViewBuilder let sheet: Sheet
    @ViewBuilder let title: (StageScrollState) -> Title
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.stageStylesStatusBar) private var stylesStatusBar
    @Environment(\.verticalSizeClass) private var verticalSizeClass
    @State private var headerHeight = 0.0
    @State private var titleBottom = 0.0
    @State private var topInset = 0.0
    @State private var screenHeight = 0.0
    @State private var scroll = StageScrollState()

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                header
                    .environment(\.stageTopInset, topInset)
                    .environment(\.previewMaximumHeight, maximumPictureHeight)
                    .environment(\.previewMaximumScale, 3)
                    .coordinateSpace(.stageHeader)
                    .onGeometryChange(for: Double.self) { $0.size.height } action: {
                        headerHeight = $0
                    }
                    .onPreferenceChange(StageTitleKey.self) { [$titleBottom] in
                        $titleBottom.wrappedValue = $0
                    }
                    .padding(.bottom, Self.sheetOverlap)
                    .background {
                        poster.background
                            .padding(.top, -1_000)
                            .padding(.horizontal, verticalSizeClass == .compact ? -100 : 0)
                    }
                sheet
                    .padding(.vertical, 26)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(
                        AppColor.paper,
                        in: .rect(topLeadingRadius: 36, topTrailingRadius: 36, style: .continuous)
                    )
                    .padding(.top, -Self.sheetOverlap)
            }
        }
        .onGeometryChange(for: Double.self) { $0.safeAreaInsets.top } action: { topInset = $0 }
        .onGeometryChange(for: Double.self) {
            $0.size.height + $0.safeAreaInsets.top + $0.safeAreaInsets.bottom
        } action: {
            screenHeight = $0
        }
        .onScrollGeometryChange(for: StageScrollState.self) { [headerHeight, titleBottom] geometry in
            StageScrollState(
                offset: geometry.contentOffset.y + geometry.contentInsets.top,
                headerHeight: headerHeight, titleBottom: titleBottom)
        } action: { _, state in
            scroll = state
        }
        .withoutTopEdgeEffect()
        .overlay(alignment: .top) {
            StageNavigationBackground(poster: poster, progress: progress, scroll: scroll)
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
    func stageTitle() -> some View {
        background {
            GeometryReader { proxy in
                Color.clear.preference(
                    key: StageTitleKey.self, value: proxy.frame(in: .stageHeader).maxY)
            }
        }
    }
}
