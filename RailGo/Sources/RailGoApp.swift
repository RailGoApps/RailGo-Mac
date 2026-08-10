//  RailGoApp.swift
//  应用入口
//  Copyright © 2026 AZ Studio. All rights reserved.

import SwiftUI
import AppKit

@main
struct RailGoApp: App {
    @StateObject private var appState = AppState()

    var body: some Scene {
        WindowGroup("RailGo") {
            ContentView()
                .environmentObject(appState)
                .frame(minWidth: 1000, minHeight: 650)
                .onAppear {
                    appState.applyTheme()
                }
        }
        .windowStyle(.titleBar)
        .windowToolbarStyle(.unified(showsTitle: true))
        .commands {
            CommandGroup(replacing: .appInfo) {
                Button("关于 RailGo") {
                    NSApp.orderFrontStandardAboutPanel()
                }
            }
        }
    }
}
