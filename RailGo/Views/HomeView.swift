//  HomeView.swift
//  首页视图（公告栏 + 轮播 + 功能按钮）
//  Copyright © 2026 AZ Studio. All rights reserved.

import SwiftUI
import AppKit

struct HomeView: View {
    @EnvironmentObject var appState: AppState
    @State private var currentNoticeIndex = 0
    @State private var bannerIndex = 0
    @State private var showAllNotices = false
    @State private var bannerImages: [String] = []
    @State private var bannerLoaded = false
    @State private var featuresScrollOffset: CGFloat = 0

    private let notices: [String] = [
        "欢迎使用RailGo For Mac第一个测试版本！",
        "本软件为免费使用，如果是付费的那就是被骗了，盗版举报请发送邮件至report@railgo.dev",
        "如有问题请在设置-关于中进入交流群中反馈，感谢支持。"
    ]

    private let features: [FeatureButton] = [
        FeatureButton(icon: "train.side.front.car", title: "动车组交路", desc: "查询动车组配属和运行交路。", page: .emuRouting),
        FeatureButton(icon: "magnifyingglass", title: "车次查询", desc: "查询时刻、开行日等信息。", page: .trainNumber),
        FeatureButton(icon: "building.2", title: "车站信息", desc: "查询车站基础信息、大屏数据等。", page: .stationInfo),
        FeatureButton(icon: "arrow.left.arrow.right", title: "站到站车次查询", desc: "查询两站之间的车次信息。", page: .stationToStation)
    ]

    let bannerTimer = Timer.publish(every: 10, on: .main, in: .common).autoconnect()
    let noticeTimer = Timer.publish(every: 5, on: .main, in: .common).autoconnect()

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                noticeBar
                bannerSection
                featuresSection
            }
            .padding(20)
        }
        .navigationTitle("首页")
        .sheet(isPresented: $showAllNotices) { allNoticesSheet }
        .onReceive(noticeTimer) { _ in
            currentNoticeIndex = (currentNoticeIndex + 1) % notices.count
        }
        .onReceive(bannerTimer) { _ in
            if !bannerImages.isEmpty {
                bannerIndex = (bannerIndex + 1) % bannerImages.count
            }
        }
        .onAppear {
            if !bannerLoaded {
                loadBanners()
            }
        }
    }

    private func loadBanners() {
        bannerLoaded = true
        Task { @MainActor in
            do {
                let images = try await OnlineApiService.fetchBannerImages()
                if !images.isEmpty {
                    self.bannerImages = images
                }
            } catch {
                // 保持空数组，使用默认渐变
            }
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

    // MARK: 轮播横幅
    private var bannerSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            if bannerImages.isEmpty {
                ZStack {
                    LinearGradient(colors: [Color.blue.opacity(0.6), Color.purple.opacity(0.4)], startPoint: .topLeading, endPoint: .bottomTrailing)
                        .frame(height: 200)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                    Text("RailGo")
                        .font(.system(size: 36, weight: .bold))
                        .foregroundStyle(.white.opacity(0.8))
                }
            } else {
                GeometryReader { geo in
                    ZStack {
                        ForEach(Array(bannerImages.enumerated()), id: \.offset) { idx, urlString in
                            AsyncImage(url: URL(string: urlString)) { phase in
                                switch phase {
                                case .success(let image):
                                    image
                                        .resizable()
                                        .scaledToFill()
                                case .failure:
                                    LinearGradient(colors: [.blue.opacity(0.6), .purple.opacity(0.4)], startPoint: .topLeading, endPoint: .bottomTrailing)
                                        .overlay(
                                            Image(nsImage: NSImage(named: "HomeBanner") ?? NSImage())
                                                .resizable()
                                                .scaledToFill()
                                                .opacity(0.8)
                                        )
                                default:
                                    ZStack {
                                        Color.gray.opacity(0.08)
                                        Image(nsImage: NSImage(named: "HomeBanner") ?? NSImage())
                                            .resizable()
                                            .scaledToFill()
                                            .opacity(0.9)
                                        ProgressView()
                                    }
                                }
                            }
                            .frame(width: geo.size.width, height: 200)
                            .clipped()
                            .offset(x: dragOffset(for: idx, total: bannerImages.count, width: geo.size.width))
                            .opacity(idx == bannerIndex ? 1.0 : (abs(idx - bannerIndex) == 1 ? 0.0 : 0.0))
                            .animation(.easeInOut(duration: 0.35), value: bannerIndex)
                            .animation(.easeOut(duration: 0.2), value: dragTranslation)
                        }
                    }
                    .frame(width: geo.size.width, height: 200)
                    .contentShape(RoundedRectangle(cornerRadius: 12))
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                    .gesture(
                        DragGesture()
                            .onChanged { value in
                                dragTranslation = value.translation.width
                            }
                            .onEnded { value in
                                let threshold: CGFloat = 60
                                if value.translation.width < -threshold {
                                    bannerIndex = (bannerIndex + 1) % bannerImages.count
                                } else if value.translation.width > threshold {
                                    bannerIndex = (bannerIndex - 1 + bannerImages.count) % bannerImages.count
                                }
                                dragTranslation = 0
                            }
                    )
                    .overlay(alignment: .top) {
                        Color.clear.frame(height: 0)
                    }
                }
                .frame(height: 200)
                if bannerImages.count > 1 {
                    HStack(spacing: 6) {
                        ForEach(0..<bannerImages.count, id: \.self) { i in
                            Circle()
                                .fill(i == bannerIndex ? Color.primary.opacity(0.7) : Color.primary.opacity(0.3))
                                .frame(width: 8, height: 8)
                        }
                    }
                    .frame(maxWidth: .infinity)
                }
            }
        }
    }

    @State private var dragTranslation: CGFloat = 0

    private func dragOffset(for idx: Int, total: Int, width: CGFloat) -> CGFloat {
        guard total > 0 else { return 0 }
        let baseOffset = CGFloat(idx - bannerIndex) * width
        return baseOffset + dragTranslation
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
        let cardWidth: CGFloat = 180
        let gap: CGFloat = 12
        let totalWidth = CGFloat(features.count) * cardWidth + CGFloat(features.count - 1) * gap + 16
        return MouseDragScrollView(
            offset: $featuresScrollOffset,
            content: AnyView(
                HStack(spacing: gap) {
                    ForEach(features) { f in
                        featureCard(f)
                            .frame(width: cardWidth)
                    }
                }
                .padding(.horizontal, 8)
                .frame(width: totalWidth)
            ),
            contentWidth: totalWidth
        )
        .frame(height: 180)
    }

    private func featureCard(_ f: FeatureButton) -> some View {
        Button {
            appState.selectedPage = f.page
        } label: {
            VStack(alignment: .leading, spacing: 8) {
                Image(systemName: f.icon)
                    .font(.system(size: 28))
                    .foregroundStyle(Color(.sRGB, red: 17/255, green: 69/255, blue: 152/255))
                Text(f.title)
                    .font(.system(size: 14, weight: .semibold))
                    .lineLimit(1)
                Text(f.desc)
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.leading)
                    .lineLimit(3)
                Spacer()
                HStack {
                    Spacer()
                    Image(systemName: "arrow.right.circle.fill")
                        .font(.system(size: 16))
                        .foregroundStyle(Color(.sRGB, red: 17/255, green: 69/255, blue: 152/255))
                }
            }
            .padding(14)
            .frame(width: 170, height: 160, alignment: .topLeading)
            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12))
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(.quaternary, lineWidth: 0.5))
        }
        .buttonStyle(.plain)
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
