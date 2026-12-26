import SwiftUI

struct PlayView: View {
    let request: PlayRequest
    @State private var vm: PlayViewModel
    @State private var size = CGSize.zero
    @FocusState private var hasFocus: Bool
    @Environment(\.dismiss) private var dismiss
    @Environment(\.usesPosters) private var usesPosters
    @Environment(\.accessibilityReduceMotion) private var reducesMotion

    init(request: PlayRequest) {
        self.request = request
        _vm = State(initialValue: PlayViewModel(game: request.game))
    }

    var body: some View {
        ZStack {
            palette.background.ignoresSafeArea()
            PlayTouchSurface(game: vm.game, onPress: vm.press)
                .ignoresSafeArea()
            VStack(spacing: isShort ? 8 : 16) {
                PlayTopBar(
                    title: vm.game.title, canPause: vm.phase == .playing && vm.game.usesTimer,
                    onPause: vm.pause, onClose: close)
                lanes
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                if !isShort || vm.phase == .ready { setup }
            }
            .padding(.horizontal, isWide ? 28 : 16)
            .padding(.vertical, isWide && !isShort ? 16 : 8)
            .frame(maxWidth: AppLayout.contentMaxWidth)
        }
        .overlay(alignment: .bottom) { resultPanel }
        .animation(reducesMotion ? .smooth(duration: 0.2) : .snappy(duration: 0.4), value: vm.phase)
        .environment(\.playPalette, palette)
        .onGeometryChange(for: CGSize.self) { $0.size } action: { size = $0 }
        .focusable()
        .focusEffectDisabled()
        .focused($hasFocus)
        .playKeyboard(vm.press)
        .onChange(of: vm.phase, initial: true) { hasFocus = true }
        .sensoryFeedback(.increase, trigger: vm.player?.score) { ($1 ?? 0) > ($0 ?? 0) }
        .sensoryFeedback(.impact, trigger: vm.phase) { $1 == .finished }
        .sensoryFeedback(.selection, trigger: vm.blockedMoves)
        .modifier(PlayActivity(onChange: vm.setActive))
        #if os(iOS)
            .persistentSystemOverlays(.hidden)
            .defersSystemGestures(on: .all)
            .modify { view in
                if let colorScheme = palette.colorScheme {
                    view.statusBarColorScheme(colorScheme)
                } else {
                    view
                }
            }
        #endif
        .task {
            await vm.open(
                opponents: SessionStorage.shared.opponents(including: request.opponentID),
                choosing: request.opponentID)
        }
        .onDisappear(perform: vm.close)
        .alert(
            "Something went wrong",
            isPresented: Binding(get: { vm.failure != nil }, set: { if !$0 { vm.dismissFailure() } })
        ) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(vm.failure ?? "")
        }
    }

    // MARK: Lanes

    @ViewBuilder
    private var lanes: some View {
        if let player = vm.player {
            if isWide {
                PlayWideLayout(ratios: vm.game.boardRatios) {
                    playerScore
                    board(player)
                    if let agent = vm.agent {
                        agentScore(agent)
                        agentBoard(agent, cornerRadius: 22)
                    }
                }
            } else {
                VStack(spacing: 16) {
                    if let agent = vm.agent {
                        HStack(spacing: 16) {
                            agentBoard(agent, cornerRadius: 18)
                                .frame(width: compactAgentSide, height: compactAgentSide)
                            agentScore(agent)
                                .frame(maxWidth: .infinity, alignment: .leading)
                        }
                    }
                    VStack(spacing: 10) {
                        playerScore
                        board(player)
                            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                    }
                }
            }
        } else {
            ProgressView()
        }
    }

    private var playerScore: some View {
        PlayScore(
            name: "You", score: vm.player?.score ?? 0,
            detail: bestText,
            size: scoreSize, isRow: !isWide || isShort)
    }

    private var bestText: String {
        guard let best = vm.best, best > 0 else { return "No best score yet" }
        return "Best \(best.formatted())"
    }

    private func agentScore(_ agent: PlayLaneState) -> some View {
        PlayScore(
            name: vm.opponent?.name ?? "Agent", score: agent.score, detail: vm.agentDetail,
            size: scoreSize, isRow: isShort)
    }

    private func board(_ lane: PlayLaneState) -> some View {
        PlayBoard(
            game: vm.game, lane: lane, isMoving: vm.phase == .playing, message: playerMessage)
    }

    private func agentBoard(_ lane: PlayLaneState, cornerRadius: CGFloat) -> some View {
        PlayBoard(
            game: vm.game, lane: lane,
            isMoving: !lane.isOver && (vm.phase == .playing || vm.phase == .finished),
            message: agentMessage(lane), cornerRadius: cornerRadius)
    }

    private var playerMessage: String? {
        switch vm.phase {
        case .ready: vm.isReady ? startPrompt : "Loading your agent"
        case .paused: "Paused, \(startPrompt.lowercased())"
        case .loading, .playing, .finished: nil
        }
    }

    private var startPrompt: String {
        #if os(macOS)
            vm.game == .flappyBird ? "Press space to flap" : "Press an arrow key"
        #else
            vm.game == .flappyBird ? "Tap to flap" : "Swipe to start"
        #endif
    }

    private func agentMessage(_ lane: PlayLaneState) -> String? {
        switch lane.ending {
        case .gameOver: "Out"
        case .stuck: "Going in circles"
        case .stepLimit: "Out of time"
        case nil: nil
        }
    }

    // MARK: Panels

    private var setup: some View {
        VStack(spacing: 10) {
            if case .failed(let message) = vm.opponentStatus {
                Text("This agent can't race. \(message)")
                    .font(.app(.footnote).weight(.medium))
                    .foregroundStyle(palette.ink)
                    .multilineTextAlignment(.center)
            }
            PlaySetup(vm: vm)
        }
        .opacity(vm.phase == .ready ? 1 : 0)
        .disabled(vm.phase != .ready)
        .allowsHitTesting(vm.phase == .ready)
        .accessibilityHidden(vm.phase != .ready)
    }

    @ViewBuilder
    private var resultPanel: some View {
        if let result = vm.result {
            PlayResultPanel(
                result: result, agentName: vm.opponent?.name, isBar: isWide,
                onRematch: { Task { await vm.deal() } }, onClose: close
            )
            .padding(.horizontal, isWide ? 28 : 24)
            .padding(.vertical, isWide ? 14 : 24)
            .frame(maxWidth: isWide ? 760 : .infinity)
            .background {
                if isWide {
                    Capsule()
                        .fill(AppColor.paper)
                        .shadow(color: .black.opacity(0.25), radius: 24, y: 8)
                } else {
                    UnevenRoundedRectangle(
                        topLeadingRadius: 36, topTrailingRadius: 36, style: .continuous
                    )
                    .fill(AppColor.paper)
                    .shadow(color: .black.opacity(0.2), radius: 16)
                    .ignoresSafeArea(edges: .bottom)
                }
            }
            .padding(.horizontal, isWide ? 28 : 0)
            .padding(.bottom, isWide ? 10 : 0)
            .transition(reducesMotion ? .opacity : .move(edge: .bottom).combined(with: .opacity))
        }
    }

    private var compactAgentSide: Double { min(170, max(96, size.height * 0.17)) }

    private var scoreSize: Double {
        if isShort { return 32 }
        return size.width > 700 ? 60 : 44
    }

    private var isShort: Bool { isWide && size.height < 500 }

    private var isWide: Bool { size.width > size.height && size.width >= 560 }

    private var palette: PlayPalette { PlayPalette(game: vm.game, usesPosters: usesPosters) }

    private func close() {
        vm.close()
        dismiss()
    }
}
