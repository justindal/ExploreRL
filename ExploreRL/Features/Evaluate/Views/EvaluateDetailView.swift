//
//  EvaluateDetailView.swift
//  ExploreRL
//

import SwiftUI
#if os(iOS)
import UIKit
#endif

struct EvaluateDetailView: View {
    let session: SavedSession
    let vm: EvaluateViewModel
    var checkpointDirectory: URL? = nil
    var saving: EvaluationSaving? = nil
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.usesPosters) private var usesPosters
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Environment(\.accessibilityReduceMotion) private var reducesMotion
    @State private var reloadID = 0
    @State private var size = CGSize.zero

    var body: some View {
        layout
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(AppColor.paper)
            .onGeometryChange(for: CGSize.self) { $0.size } action: { size = $0 }
            .animation(reducesMotion ? nil : .smooth(duration: 0.35), value: vm.state.showsResults)
            .animation(reducesMotion ? nil : .smooth(duration: 0.35), value: vm.state.status)
            #if os(iOS)
                .navigationBarTitleDisplayMode(.inline)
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
            }
    }

    @ViewBuilder
    private var layout: some View {
        if usesColumns {
            WideEvaluation(
                session: session, vm: vm, width: size.width, saving: saving, onClose: { dismiss() }
            ) { runBar }
        } else {
            Group {
                if usesPosters {
                    ModernEvaluation(session: session, vm: vm, saving: saving)
                } else {
                    SimplifiedEvaluation(session: session, vm: vm, saving: saving)
                }
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close", systemImage: "xmark") { dismiss() }
                        .tint(.primary)
                }
            }
            .safeAreaInset(edge: .bottom, spacing: 0) {
                runBar
                    .padding(.horizontal, AppLayout.spacing)
                    .padding(.vertical, AppLayout.compactSpacing)
            }
        }
    }

    private var runBar: some View {
        EvaluationRunBar(
            state: vm.state,
            isReady: vm.env != nil,
            onStart: vm.startEvaluation,
            onStop: vm.stopEvaluation,
            onReload: { reloadID += 1 }
        )
    }

    private var isForeground: Bool {
        #if os(iOS)
        scenePhase == .active
        #else
        true
        #endif
    }

    private var usesColumns: Bool {
        #if os(iOS)
            horizontalSizeClass == .regular && !dynamicTypeSize.isAccessibilitySize
                && size.width >= 700 && size.width >= size.height * 0.9
        #else
            true
        #endif
    }
}
