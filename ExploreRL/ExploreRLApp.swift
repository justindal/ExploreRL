//
//  ExploreRLApp.swift
//  ExploreRL
//
//  Created by Justin Daludado on 2026-02-02.
//

import Gymnazo
import MLX
import SwiftUI

#if os(macOS)
    import AppKit
#endif

@main
struct ExploreRLApp: App {
    #if os(macOS)
        @NSApplicationDelegateAdaptor private var quitDelegate: QuitDelegate
    #endif

    @State private var librarySync = LibrarySyncViewModel()
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            ContentView()
                .readsAppTheme()
                .environment(librarySync)
                .task {
                    await SessionStorage.shared.prepareForLaunch()
                    librarySync.start()
                }
        }
        .onChange(of: scenePhase) { _, phase in
            guard phase == .active else { return }
            Task { await librarySync.refreshIfNeeded() }
        }
        #if os(macOS)
            .defaultSize(width: 1280, height: 820)
        #endif

        #if os(macOS)
            Settings {
                SettingsView()
                    .frame(width: 560, height: 680)
                    .environment(librarySync)
                    .readsAppTheme()
            }
        #endif
    }
}
