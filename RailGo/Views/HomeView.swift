//  HomeView.swift
//  首页视图（公告栏 + 轮播 + 功能按钮）
//  Copyright © 2026 AZ Studio. All rights reserved.

import SwiftUI
import AppKit

struct HomeView: View {
    @EnvironmentObject var appState: AppState
    @State private var currentNoticeIndex = 0
    @State private var showAllNotices = false

    /// 数据源管理器：离线模式下部分功能不可用
    @ObservedObject private var dataSource = DataSourceManager.shared

    private let notices: [String] = [
        "欢迎使用RailGo Mac版！",
        "交通强国，铁路先行。",
        "请务必认准正版RailGo软件，盗版举报请联系report@railgo.dev"
    ]

    private let features: [FeatureButton] = [
        FeatureButton(icon: "train.side.front.car", title: "动车组交路", desc: "查询动车组配属和运行交路。", page: .emuRouting),
        FeatureButton(icon: "magnifyingglass", title: "车次查询", desc: "查询时刻、开行日等信息。", page: .trainNumber),
        FeatureButton(icon: "building.2", title: "车站信息", desc: "查询车站基础信息、大屏数据等。", page: .stationInfo),
        FeatureButton(icon: "arrow.left.arrow.right", title: "站到站车次查询", desc: "查询两站之间的车次信息。", page: .stationToStation),
        FeatureButton(icon: "photo.on.rectangle.angled", title: "列车图鉴", desc: "浏览各型列车的实拍照片库。", page: .trainGallery),
        FeatureButton(icon: "ticket.fill", title: "纪念车票", desc: "生成专属铁路纪念车票。", page: .memorialTicket)
    ]

    private let noticeTimer = Timer.publish(every: 5, on: .main, in: .common).autoconnect()

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                noticeBar
                // 把 banner 单独抽成小视图，让 bannerIndex 变化只刷新自己，
                // 不会导致整个 ScrollView 重绘，公告栏/功能按钮区保持复用。
                BannerCarousel()
                featuresSection
            }
            .padding(20)
        }
        .navigationTitle("首页")
        .sheet(isPresented: $showAllNotices) { allNoticesSheet }
        .onReceive(noticeTimer) { _ in
            currentNoticeIndex = (currentNoticeIndex + 1) % notices.count
        }
    }

    // MARK: 公告栏
    private var noticeBar: some View {
        HStack(spacing: 10) {
            Image(systemName: "megaphone.fill")
                .foregroundStyle(Color(.sRGB, red: 17/255, green: 69/255, blue: 152/255))
            Text(notices[currentNoticeIndex])
                .font(.system(size: 13))
                .lineLimit(1)
                .truncationMode(.tail)
                .animation(.easeInOut, value: currentNoticeIndex)
            Spacer()
            Button(action: {
                withAnimation { showAllNotices = true }
            }) {
                Text("查看全部")
                    .font(.system(size: 12))
                    .foregroundStyle(Color(.sRGB, red: 17/255, green: 69/255, blue: 152/255))
            }
            .buttonStyle(.plain)
        }
        .padding(12)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 10))
        .contentShape(RoundedRectangle(cornerRadius: 10))
    }

    // MARK: 功能列表
    private var featuresSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("功能列表")
                .font(.system(size: 16, weight: .bold))
            featuresGrid
        }
    }

    private var featuresGrid: some View {
        // 使用自适应网格排列：窗口较窄时自动换行，
        // 保证「纪念车票」等所有功能卡片在任意窗口宽度下都完整可见、可点击。
        LazyVGrid(
            columns: [GridItem(.adaptive(minimum: 168, maximum: 260), spacing: 12)],
            spacing: 12
        ) {
            ForEach(features) { f in
                featureCard(f)
            }
        }
    }

    private func featureCard(_ f: FeatureButton) -> some View {
        // 需要联网的功能在离线模式下置灰不可点击
        let disabled = f.page.requiresOnline && dataSource.mode == .offline
        return Button {
            guard !disabled else { return }
            appState.selectedPage = f.page
        } label: {
            VStack(alignment: .leading, spacing: 8) {
                Image(systemName: f.icon)
                    .font(.system(size: 28))
                    .foregroundStyle(disabled ? Color.secondary : Color(.sRGB, red: 17/255, green: 69/255, blue: 152/255))
                Text(f.title)
                    .font(.system(size: 14, weight: .semibold))
                    .lineLimit(1)
                Text(disabled ? "离线模式下不可用，需切换到在线模式。" : f.desc)
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.leading)
                    .lineLimit(3)
                Spacer()
                HStack {
                    Spacer()
                    Image(systemName: "arrow.right.circle.fill")
                        .font(.system(size: 16))
                        .foregroundStyle(disabled ? Color.secondary : Color(.sRGB, red: 17/255, green: 69/255, blue: 152/255))
                }
            }
            .padding(14)
            .frame(maxWidth: .infinity, minHeight: 150, alignment: .topLeading)
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(Color(nsColor: .controlBackgroundColor))
            )
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(.quaternary, lineWidth: 0.5))
            .opacity(disabled ? 0.55 : 1)
        }
        .buttonStyle(.plain)
        .disabled(disabled)
    }

    // MARK: 所有公告弹窗
    private var allNoticesSheet: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("所有系统公告")
                .font(.system(size: 16, weight: .bold))
            ScrollView {
                VStack(spacing: 8) {
                    ForEach(notices.indices, id: \.self) { i in
                        Text(notices[i])
                            .font(.system(size: 13))
                            .padding(10)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 8))
                    }
                }
            }
            Spacer(minLength: 12)
            HStack {
                Spacer()
                Button("关闭") { showAllNotices = false }
                    .buttonStyle(.borderedProminent)
                    .tint(Color(.sRGB, red: 17/255, green: 69/255, blue: 152/255))
            }
        }
        .padding(24)
        .frame(width: 460, height: 360)
    }
}

// MARK: - 功能按钮数据
struct FeatureButton: Identifiable {
    let id = UUID()
    let icon: String
    let title: String
    let desc: String
    let page: AppPage
}

// MARK: - 轮播 Banner 子视图（独立状态，避免重绘整个首页）
/// 首页中间的轮播图：使用随包发布的本地图片（Banner01 / Banner02），
/// 支持自动轮播与鼠标按住左右拖动切换。
struct BannerCarousel: View {
    /// 随包发布的轮播图资源名（不含扩展名）
    private static let resourceNames = ["Banner01", "Banner02"]
    /// 轮播图比例（与 Banner01.jpg 原始比例一致，第二张仅有极轻微裁切）
    private static let aspectRatio: CGFloat = 2558.0 / 752.0

    @State private var images: [NSImage] = []
    @State private var bannerIndex = 0
    @State private var dragTranslation: CGFloat = 0
    @State private var isDragging = false

    // 只在这个子视图里创建定时器，避免泄漏
    private let bannerTimer = Timer.publish(every: 6, on: .main, in: .common).autoconnect()

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if images.isEmpty {
                placeholderBanner
            } else {
                GeometryReader { geo in
                    let width = geo.size.width
                    let height = width / Self.aspectRatio
                    ZStack {
                        ForEach(Array(images.enumerated()), id: \.offset) { idx, nsImage in
                            Image(nsImage: nsImage)
                                .resizable()
                                .interpolation(.high)
                                .scaledToFill()
                                .frame(width: width, height: height)
                                .clipped()
                                .offset(x: dragOffset(for: idx, total: images.count, width: width))
                                // 只渲染当前及左右相邻的一张，其余不绘制
                                .opacity(abs(idx - bannerIndex) <= 1 ? 1.0 : 0.0)
                                .animation(.easeInOut(duration: 0.35), value: bannerIndex)
                                .animation(.easeOut(duration: 0.2), value: dragTranslation)
                        }
                    }
                    .frame(width: width, height: height)
                    .contentShape(RoundedRectangle(cornerRadius: 12))
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                    .gesture(
                        DragGesture(minimumDistance: 4)
                            .onChanged { value in
                                isDragging = true
                                dragTranslation = value.translation.width
                            }
                            .onEnded { value in
                                isDragging = false
                                let threshold: CGFloat = 50
                                if value.translation.width < -threshold {
                                    move(to: bannerIndex + 1)
                                } else if value.translation.width > threshold {
                                    move(to: bannerIndex - 1)
                                }
                                dragTranslation = 0
                            }
                    )
                }
                .aspectRatio(Self.aspectRatio, contentMode: .fit)

                if images.count > 1 {
                    HStack(spacing: 6) {
                        ForEach(0..<images.count, id: \.self) { i in
                            Circle()
                                .fill(i == bannerIndex
                                      ? Color.primary.opacity(0.7)
                                      : Color.primary.opacity(0.3))
                                .frame(width: 8, height: 8)
                        }
                    }
                    .frame(maxWidth: .infinity)
                }
            }
        }
        .task {
            if images.isEmpty {
                images = Self.loadBundledBanners()
            }
        }
        .onReceive(bannerTimer) { _ in
            // 拖动过程中暂停自动轮播，避免画面跳动
            guard !isDragging, images.count > 1 else { return }
            move(to: bannerIndex + 1)
        }
    }

    // MARK: 占位图（资源缺失时的兜底）
    private var placeholderBanner: some View {
        ZStack {
            LinearGradient(colors: [Color.blue.opacity(0.6), Color.purple.opacity(0.4)],
                           startPoint: .topLeading, endPoint: .bottomTrailing)
            Text("RailGo")
                .font(.system(size: 36, weight: .bold))
                .foregroundStyle(.white.opacity(0.8))
        }
        .frame(maxWidth: .infinity)
        .aspectRatio(Self.aspectRatio, contentMode: .fit)
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    // MARK: 切换逻辑
    private func move(to newIndex: Int) {
        guard !images.isEmpty else { return }
        let count = images.count
        bannerIndex = ((newIndex % count) + count) % count
    }

    private func dragOffset(for idx: Int, total: Int, width: CGFloat) -> CGFloat {
        guard total > 0 else { return 0 }
        let baseOffset = CGFloat(idx - bannerIndex) * width
        return baseOffset + dragTranslation
    }

    // MARK: 读取随包资源
    private static func loadBundledBanners() -> [NSImage] {
        resourceNames.compactMap { name in
            if let url = Bundle.main.url(forResource: name, withExtension: "jpg"),
               let image = NSImage(contentsOf: url) {
                return image
            }
            if let url = Bundle.main.url(forResource: name, withExtension: "png"),
               let image = NSImage(contentsOf: url) {
                return image
            }
            return NSImage(named: name)
        }
    }
}
