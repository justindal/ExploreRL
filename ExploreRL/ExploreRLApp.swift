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

    var body: some Scene {
        WindowGroup {
            ContentView()
                .readsAppTheme()
                .task { await SessionStorage.shared.prepareForLaunch() }
        }
        #if os(macOS)
            .defaultSize(width: 1280, height: 820)
        #endif

        #if os(macOS)
            Settings {
                SettingsView()
                    .frame(width: 560, height: 680)
                    .readsAppTheme()
            }
        #endif
    }
}
