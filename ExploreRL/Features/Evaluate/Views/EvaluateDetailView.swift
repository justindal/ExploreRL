//
//  EvaluateDetailView.swift
//  ExploreRL
//

import Gymnazo
import SwiftUI
#if os(iOS)
import UIKit
#endif

struct EvaluateDetailView: View {
    let session: SavedSession
    @Bindable var vm: EvaluateViewModel
    var showsCloseButton = true
    var checkpointDirectory: URL? = nil
    var startsOnLoad = false
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var scenePhase
    @State private var reloadID = 0
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @State private var contentWidth = 0.0

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: AppLayout.sectionSpacing) {
                if showsEnvironment {
                    SessionTitle(session: session)
                } else {
                    SessionHero(session: session)
                }
                if let message = vm.state.status.errorMessage {
                    VStack(alignment: .leading, spacing: 8) {
                        Label("Evaluation failed", systemImage: "exclamationmark.triangle")
                            .font(.app(.headline))
                        Text(message)
                            .font(.app(.subheadline))
                            .textSelection(.enabled)
                    }
                    .foregroundStyle(AppColor.declining)
                    .surfacePanel()
                    .accessibilityElement(children: .combine)
                }
                topSection
                if !vm.state.episodeRewards.isEmpty {
                    EvaluationResults(state: vm.state)
                }
            }
            .frame(maxWidth: AppLayout.contentMaxWidth, alignment: .leading)
            .onGeometryChange(for: Double.self) { $0.size.width } action: { contentWidth = $0 }
            .frame(maxWidth: .infinity)
            .padding(AppLayout.spacing)
        }
        .background(AppColor.paper)
        .navigationTitle(session.name)
        #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
        #endif
        .toolbar {
            #if os(iOS)
                ToolbarItem(placement: .principal) { Text(verbatim: "").accessibilityHidden(true) }
            #endif
            if showsCloseButton {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close", systemImage: "xmark") {
                        dismiss()
                    }
                    .labelStyle(.iconOnly)
                }
            }
        }
        #if os(iOS)
        .onChange(of: scenePhase, initial: true) { _, phase in
            vm.setEvaluationActive(phase == .active)
        }
        .onReceive(NotificationCenter.default.publisher(for: UIApplication.willResignActiveNotification)) { _ in
            vm.setEvaluationActive(false)
        }
        #endif
        .onDisappear { vm.stopEvaluation() }
        .task(id: "\(session.id)-\(reloadID)-\(isForeground)") {
            guard isForeground else { return }
            await vm.loadSession(session, checkpointDirectory: checkpointDirectory)
            if startsOnLoad, !Task.isCancelled, vm.env != nil { vm.startEvaluation() }
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            if usesBottomControls {
                EvaluationRunBar(
                    state: vm.state,
                    isReady: vm.env != nil,
                    onStart: vm.startEvaluation,
                    onStop: vm.stopEvaluation,
                    onReload: { reloadID += 1 }
                )
                .padding(.horizontal, AppLayout.spacing)
                .padding(.bottom, AppLayout.compactSpacing)
            }
        }
    }

    private var isForeground: Bool {
        #if os(iOS)
        scenePhase == .active
        #else
        true
        #endif
    }

    private var showsEnvironment: Bool { vm.state.renderEnabled && vm.env != nil }

    @ViewBuilder
    private var topSection: some View {
        if vm.state.renderEnabled, let env = vm.env {
            if usesColumns {
                HStack(alignment: .top, spacing: 20) {
                    envSection(env: env)
                        .environment(\.previewMaximumScale, 1.5)
                        .environment(\.previewMaximumHeight, 560)
                        .frame(maxWidth: .infinity)
                    controlsCard
                        .frame(width: 320)
                }
                summary
            } else {
                envSection(env: env)
                    .frame(maxWidth: .infinity, alignment: .center)
                summary
                controlsCard
            }
        } else {
            summary
            controlsCard
        }
    }

    @ViewBuilder
    private var summary: some View {
        if vm.state.status == .completed || !vm.state.episodeRewards.isEmpty {
            EvaluationSummaryCard(
                state: vm.state, trainingReward: session.trainingState.meanReward)
        }
    }

    @ViewBuilder
    private func envSection(env: any Env) -> some View {
        EnvView(
            env: env,
            snapshot: vm.renderSnapshot,
            renderVersion: vm.state.renderVersion
        )
    }

    @ViewBuilder
    private var controlsCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Evaluation")
                .font(.app(.headline))

            if vm.state.status == .running && !usesBottomControls {
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text("Episode \(vm.state.currentEpisode + 1) / \(vm.state.totalEpisodes)")
                            .font(.app(.subheadline))
                            .fontWeight(.medium)
                            .monospacedDigit()
                        Spacer()
                        Text(String(format: "%.0f%%", vm.state.progress * 100))
                            .font(.app(.subheadline))
                            .foregroundStyle(.secondary)
                            .monospacedDigit()
                    }
                    ProgressView(value: vm.state.progress)
                        .tint(AppColor.brand)

                    HStack {
                        Text("Step: \(vm.state.currentStep)")
                            .font(.app(.caption))
                            .foregroundStyle(.secondary)
                            .monospacedDigit()
                        Spacer()
                    }
                    .padding(.top, 2)
                }
            }

            settingsRow
            if !usesBottomControls {
                actionButtons
            }
        }
        .surfacePanel()
    }

    @ViewBuilder
    private var settingsRow: some View {
        let isRunning = vm.state.status == .running
        let isLoading = vm.state.status == .loading

        VStack(alignment: .leading, spacing: 12) {
            let isStacked = usesColumns || dynamicTypeSize.isAccessibilitySize
            let layout = isStacked
                ? AnyLayout(VStackLayout(alignment: .leading, spacing: 12))
                : AnyLayout(HStackLayout())
            layout {
                Stepper(
                    "Episodes: \(vm.state.totalEpisodes)",
                    value: $vm.state.totalEpisodes,
                    in: 1...100
                )
                .font(.app(.subheadline))
                .disabled(isRunning || isLoading)

                if !isStacked { Spacer() }

                Toggle("Render", isOn: $vm.state.renderEnabled)
                    .font(.app(.subheadline))
                    .fixedSize(horizontal: !isStacked, vertical: true)
                    .disabled(isRunning || isLoading)
            }

            if vm.state.renderEnabled {
                let sliderBinding = Binding<Double>(
                    get: { vm.state.renderFPS <= 0 ? 121 : Double(min(120, vm.state.renderFPS)) },
                    set: { value in
                        let v = Int(value.rounded())
                        vm.state.renderFPS = v >= 121 ? 0 : max(1, min(120, v))
                    }
                )

                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text("FPS")
                            .font(.app(.subheadline))
                        Spacer()
                        Text(vm.state.renderFPS <= 0 ? "Unlimited" : "\(vm.state.renderFPS) fps")
                            .font(.app(.caption))
                            .foregroundStyle(.secondary)
                            .monospacedDigit()
                    }
                    Slider(value: sliderBinding, in: 1...121)
                        .disabled(isRunning || isLoading)
                }
            }
        }
    }

    @ViewBuilder
    private var actionButtons: some View {
        switch vm.state.status {
        case .running:
            Button("Stop", systemImage: "stop.fill", action: vm.stopEvaluation)
                .buttonStyle(.quietCapsuleAction)
        case .loading:
            ProgressView()
                .frame(maxWidth: .infinity)
        case .failed:
            Button("Reload Agent", systemImage: "arrow.clockwise") { reloadID += 1 }
                .buttonStyle(.capsuleAction)
        case .idle, .completed:
            Button("Run Evaluation", systemImage: "play.fill", action: vm.startEvaluation)
                .buttonStyle(.capsuleAction)
                .disabled(vm.env == nil)
        }
    }

    private var usesColumns: Bool {
        !usesBottomControls && !dynamicTypeSize.isAccessibilitySize && contentWidth >= 700
    }

    private var usesBottomControls: Bool {
        #if os(iOS)
            horizontalSizeClass == .compact
        #else
            false
        #endif
    }
}
