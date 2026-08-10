//  ContentView.swift
//  主窗口内容：侧边栏导航 + 详情视图 + 背景图片
//  Copyright © 2026 AZ Studio. All rights reserved.

import SwiftUI
import AppKit

struct ContentView: View {
    @EnvironmentObject var appState: AppState

    var body: some View {
        NavigationSplitView {
            sidebarView
                .navigationSplitViewColumnWidth(min: 200, ideal: 220, max: 280)
        } detail: {
            detailContainer
        }
        .navigationSplitViewStyle(.balanced)
    }

    // MARK: - 侧边栏
    private var sidebarView: some View {
        ZStack {
            VisualEffectView(material: .sidebar, blendingMode: .behindWindow)
            Color(nsColor: .windowBackgroundColor).opacity(0.3)
        }
        .overlay {
            VStack(alignment: .leading, spacing: 0) {
                sidebarHeader
                Divider()
                scrollableSidebarList
                Spacer(minLength: 0)
            }
        }
    }

    private var scrollableSidebarList: some View {
        ScrollView(.vertical, showsIndicators: false) {
            VStack(alignment: .leading, spacing: 4) {
                ForEach(AppPage.allCases) { page in
                    sidebarItem(page)
                }
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
        }
    }

    private func sidebarItem(_ page: AppPage) -> some View {
        let isActive = appState.selectedPage == page
        return Button {
            appState.selectedPage = page
        } label: {
            HStack(spacing: 10) {
                Image(systemName: page.systemImage)
                    .font(.system(size: 14))
                    .frame(width: 22, height: 22)
                    .foregroundStyle(isActive ? .white : .primary)
                Text(page.title)
                    .font(.system(size: 13, weight: isActive ? .semibold : .regular))
                    .foregroundStyle(isActive ? .white : .primary)
                    .lineLimit(1)
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 7)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 8)
                    .fill(isActive ? Color(.sRGB, red: 17/255, green: 69/255, blue: 152/255) : Color.clear)
            )
        }
        .buttonStyle(.plain)
    }

    private var sidebarHeader: some View {
        HStack(spacing: 10) {
            if let icon = bundledAppIcon() {
                Image(nsImage: icon)
                    .resizable()
                    .interpolation(.high)
                    .frame(width: 26, height: 26)
            }
            Text("RailGo")
                .font(.system(size: 16, weight: .bold))
                .foregroundStyle(.primary)
            Spacer()
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 14)
    }

    // MARK: - 详情区域
    private var detailContainer: some View {
        ZStack(alignment: .top) {
            Color(nsColor: .windowBackgroundColor)
                .ignoresSafeArea()

            detailPageView
                .frame(maxWidth: .infinity, maxHeight: .infinity)

            if appState.taskIsInProgress {
                progressBarOverlay
            }

            if appState.showErrorInfoBar {
                errorInfoBarOverlay
            }
        }
        .animation(.easeInOut(duration: 0.2), value: appState.taskIsInProgress)
        .animation(.easeInOut(duration: 0.25), value: appState.showErrorInfoBar)
    }

    private var progressBarOverlay: some View {
        ProgressView()
            .progressViewStyle(.linear)
            .frame(height: 2)
            .frame(maxWidth: .infinity)
            .transition(.opacity)
    }

    private var errorInfoBarOverlay: some View {
        VStack {
            Spacer()
            errorInfoBarContent
        }
        .transition(.move(edge: .bottom).combined(with: .opacity))
    }

    private var errorInfoBarContent: some View {
        HStack(spacing: 10) {
            Image(systemName: "xmark.octagon.fill")
                .foregroundStyle(.red)
            VStack(alignment: .leading, spacing: 2) {
                Text(appState.errorInfoBarTitle.isEmpty ? "错误" : appState.errorInfoBarTitle)
                    .font(.system(size: 13, weight: .semibold))
                Text(appState.errorInfoBarContent)
                    .font(.system(size: 12))
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }
            Spacer()
            Button(action: { appState.showErrorInfoBar = false }) {
                Image(systemName: "xmark").font(.system(size: 10, weight: .bold))
            }
            .buttonStyle(.plain)
        }
        .padding(12)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 10))
        .padding(16)
    }

    private var detailPageView: AnyView {
        switch appState.selectedPage {
        case .home: return AnyView(HomeView())
        case .emuRouting: return AnyView(EMURoutingView())
        case .trainNumber: return AnyView(TrainQueryView())
        case .stationInfo: return AnyView(StationInfoView())
        case .stationToStation: return AnyView(StationToStationView())
        case .settings: return AnyView(SettingsView())
        }
    }

    private func bundledAppIcon() -> NSImage? {
        if let url = Bundle.main.url(forResource: "AppIcon", withExtension: "icns") {
            return NSImage(contentsOf: url)
        }
        if let url = Bundle.main.url(forResource: "Square150x150Logo.scale-200", withExtension: "png")
            ?? Bundle.main.url(forResource: "StoreLogo", withExtension: "png") {
            return NSImage(contentsOf: url)
        }
        return nil
    }
}

// MARK: - VisualEffectView 包装 NSVisualEffectView
struct VisualEffectView: NSViewRepresentable {
    let material: NSVisualEffectView.Material
    let blendingMode: NSVisualEffectView.BlendingMode

    func makeNSView(context: Context) -> NSVisualEffectView {
        let view = NSVisualEffectView()
        view.material = material
        view.blendingMode = blendingMode
        view.state = .active
        return view
    }

    func updateNSView(_ nsView: NSVisualEffectView, context: Context) {
        nsView.material = material
        nsView.blendingMode = blendingMode
    }
}
