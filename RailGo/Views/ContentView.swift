//  ContentView.swift
//  主窗口内容：侧边栏导航 + 详情视图 + 背景图片
//  Copyright © 2026 AZ Studio. All rights reserved.

import SwiftUI
import AppKit

struct ContentView: View {
    @EnvironmentObject var appState: AppState
    /// 观察数据源管理器：离线模式下需要联网的功能会置灰
    @ObservedObject private var dataSource = DataSourceManager.shared

    /// 固定侧边栏展开状态，避免页面切换时侧边栏被异常收缩
    @State private var columnVisibility: NavigationSplitViewVisibility = .all

    var body: some View {
        NavigationSplitView(columnVisibility: $columnVisibility) {
            sidebarView
                .navigationSplitViewColumnWidth(min: 190, ideal: 210, max: 240)
        } detail: {
            detailContainer
        }
        .navigationSplitViewStyle(.balanced)
        .onAppear {
            // 保持侧边栏始终展开（既不折叠为仅图标，也不隐藏）
            columnVisibility = .all
        }
    }

    // MARK: - 侧边栏
    private var sidebarView: some View {
        ZStack {
            VisualEffectView(material: .sidebar, blendingMode: .behindWindow)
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
        // 需要联网的功能在离线模式下置灰不可点击
        let isDisabled = page.requiresOnline && dataSource.mode == .offline
        return Button {
            guard !isDisabled else { return }
            appState.selectedPage = page
        } label: {
            HStack(spacing: 10) {
                Image(systemName: page.systemImage)
                    .font(.system(size: 14))
                    .frame(width: 22, height: 22)
                    .foregroundStyle(isActive ? .white : (isDisabled ? Color.secondary : Color.primary))
                Text(page.title)
                    .font(.system(size: 13, weight: isActive ? .semibold : .regular))
                    .foregroundStyle(isActive ? .white : (isDisabled ? Color.secondary : Color.primary))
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
        .disabled(isDisabled)
        .help(isDisabled ? "该功能需要联网，离线模式下不可用" : "")
    }

    /// 侧边栏顶部标题（仅保留 RailGo 字样）
    /// 说明：使用 .primary 前景色，随系统浅色 / 深色模式自动切换，始终清晰可读。
    private var sidebarHeader: some View {
        HStack(spacing: 10) {
            Text("RailGo")
                .font(.system(size: 16, weight: .bold))
                .foregroundStyle(.primary)
            Spacer()
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 14)
    }

    // MARK: - 详情区域
    @ViewBuilder
    private var detailContainer: some View {
        detailPageView
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            // 用 .background 修饰器代替 ZStack 底层层：
            // 这样背景图不会影响 safe area / frame 计算，完美贴合 safe area 范围
            .background(
                backgroundLayer
            )
            .overlay(alignment: .top) {
                if appState.taskIsInProgress {
                    progressBarOverlay
                        .transition(.opacity)
                        .animation(.easeInOut(duration: 0.2), value: appState.taskIsInProgress)
                }
            }
            .overlay(alignment: .bottom) {
                if appState.showErrorInfoBar {
                    errorInfoBarOverlay
                        // 限制宽度并右对齐，避免遮挡左侧搜索面板（查看车厢图按钮所在区域）
                        .frame(maxWidth: 420, alignment: .trailing)
                        .padding(16)
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                        .animation(.easeInOut(duration: 0.25), value: appState.showErrorInfoBar)
                }
            }
    }

    // MARK: 背景层（用户自定义图片 + 半透明遮罩保证内容可读性）
    // 重要：不用 .ignoresSafeArea()，保持在 detail 区域的 safe area 内，
    // 避免打乱 NavigationSplitView 的布局计算，防止内容被 sidebar 遮挡。
    @ViewBuilder
    private var backgroundLayer: some View {
        if let bgImage = appState.backgroundImage {
            // 用 GeometryReader 确保图片尺寸严格贴合容器，
            // 不会因 scaledToFill 导致越界或 frame 计算异常
            GeometryReader { geo in
                ZStack {
                    Image(nsImage: bgImage)
                        .resizable()
                        .scaledToFill()
                        .frame(width: geo.size.width, height: geo.size.height)
                        .clipped()

                    // 使用纯色半透明遮罩代替 LinearGradient，
                    // 避免每次重绘时都要重新计算渐变色，减少 GPU 负担
                    Color(nsColor: .windowBackgroundColor)
                        .opacity(0.70)
                        .frame(width: geo.size.width, height: geo.size.height)
                }
            }
        } else {
            // 没有自定义背景时使用系统默认背景色
            Color(nsColor: .windowBackgroundColor)
        }
    }

    private var progressBarOverlay: some View {
        ProgressView()
            .progressViewStyle(.linear)
            .frame(height: 2)
            .frame(maxWidth: .infinity)
            .transition(.opacity)
    }

    private var errorInfoBarOverlay: some View {
        errorInfoBarContent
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
    }

    // MARK: 详情页面路由（使用 @ViewBuilder 避免 AnyView 包装，提升性能）
    @ViewBuilder
    private var detailPageView: some View {
        switch appState.selectedPage {
        case .home:
            HomeView()
        case .emuRouting:
            EMURoutingView()
        case .trainNumber:
            TrainQueryView()
        case .trainGallery:
            TrainGalleryView()
        case .memorialTicket:
            MemorialTicketView()
        case .stationInfo:
            StationInfoView()
        case .stationToStation:
            StationToStationView()
        case .settings:
            SettingsView()
        }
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
        // 开启缓存，减少透明材质每帧的 CPU/GPU 合成
        view.wantsLayer = true
        view.layerContentsRedrawPolicy = .onSetNeedsDisplay
        return view
    }

    // 只有真正参数变化时才更新，避免无谓重绘
    func updateNSView(_ nsView: NSVisualEffectView, context: Context) {
        if nsView.material != material { nsView.material = material }
        if nsView.blendingMode != blendingMode { nsView.blendingMode = blendingMode }
        if nsView.state != .active { nsView.state = .active }
    }
}
