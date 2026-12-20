//  SettingsView.swift
//  设置页面（数据源 / 个性化 / 链接与功能 / 关于）
//  Copyright © 2026 AZ Studio. All rights reserved.

import SwiftUI
import AppKit

struct SettingsView: View {
    @EnvironmentObject var appState: AppState
    /// 观察数据源管理器，保证「选择文件 / 清除」后状态即时更新
    @ObservedObject private var dataSource = DataSourceManager.shared

    @State private var showJoinGroup = false
    @State private var showSponsor = false
    @State private var showAcknowledgements = false
    @State private var showingModeConfirmation = false
    @State private var pendingNewMode: DataSourceMode?

    private let versionString = "RailGo For Mac 0.1.0.0"

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                dataSourceSection
                personalizationSection
                linksSection
                aboutSection
            }
            .padding(24)
        }
        .navigationTitle("设置")
        .sheet(isPresented: $showJoinGroup) { joinGroupSheet }
        .sheet(isPresented: $showSponsor) { sponsorSheet }
        .sheet(isPresented: $showAcknowledgements) { AcknowledgementsView() }
        .alert("切换数据源模式", isPresented: $showingModeConfirmation) {
            Button("取消", role: .cancel) {
                pendingNewMode = nil
            }
            Button("确认切换", role: .destructive) {
                if let mode = pendingNewMode {
                    DataSourceManager.shared.mode = mode
                }
                pendingNewMode = nil
            }
        } message: {
            Text(pendingNewMode == .offline
                ? "切换到离线模式后，将使用本地 railgo.sqlite 数据库进行查询。部分数据可能不是最新的，且不支持晚点信息、动车组交路等实时数据。"
                : "切换到在线模式后，将使用远程 API 获取实时数据。需要网络连接。")
        }
    }

    // MARK: 数据源设置
    private var dataSourceSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            sectionTitle("数据源设置")
            settingCard(icon: "externaldrive.connected.to.line.below", title: "数据源模式",
                        desc: "切换在线模式或离线模式") {
                Picker("", selection: Binding(
                    get: { dataSource.mode },
                    set: { newMode in
                        pendingNewMode = newMode
                        showingModeConfirmation = true
                    }
                )) {
                    ForEach(DataSourceMode.allCases) { mode in
                        Text(mode.label).tag(mode)
                    }
                }
                .pickerStyle(.segmented)
                .frame(width: 200)
            }
            settingCard(icon: "icloud.and.arrow.down", title: "下载离线数据库",
                        desc: "从官方服务器下载 railgo.sqlite 数据库文件") {
                Button {
                    if let url = URL(string: "https://update.railgo.zenglingkun.cn/update/db") {
                        NSWorkspace.shared.open(url)
                    }
                } label: {
                    Label("前往下载", systemImage: "arrow.up.right.square")
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.small)
                .tint(RailGoTheme.accent)
            }
            settingCard(icon: "internaldrive", title: "离线数据库",
                        desc: "选择本地 railgo.sqlite 数据库文件用于离线查询") {
                HStack(spacing: 8) {
                    Button("选择文件") { DataSourceManager.shared.pickDatabaseFile() }
                        .buttonStyle(.bordered)
                    if dataSource.databasePath != nil {
                        Button("清除") { DataSourceManager.shared.clearDatabaseFile() }
                            .buttonStyle(.bordered)
                    }
                }
            }
            databaseStateLabel
        }
    }

    /// 数据库状态提示（随选择/清除实时更新）
    @ViewBuilder
    private var databaseStateLabel: some View {
        if let path = dataSource.databasePath {
            HStack(spacing: 8) {
                Image(systemName: dataSource.isDatabaseAvailable
                      ? "checkmark.circle.fill" : "exclamationmark.triangle.fill")
                    .foregroundStyle(dataSource.isDatabaseAvailable ? .green : .orange)
                    .font(.system(size: 12))
                Text(dataSource.isDatabaseAvailable ? path : "文件不存在或不可访问：\(path)")
                    .font(.system(size: 11))
                    .foregroundStyle(dataSource.isDatabaseAvailable ? Color.secondary : Color.orange)
                    .lineLimit(1)
                    .truncationMode(.middle)
            }
            .padding(.leading, 16)
        } else {
            Text("未选择数据库文件，离线模式不可用")
                .font(.system(size: 11))
                .foregroundStyle(.orange)
                .padding(.leading, 16)
        }
    }

    // MARK: 个性化
    private var personalizationSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            sectionTitle("个性化")
            settingCard(icon: "paintbrush", title: "颜色模式选择",
                        desc: "选择浅色，深色，或跟随系统") {
                Picker("", selection: themeBinding) {
                    ForEach(AppTheme.allCases, id: \.self) { Text($0.label).tag($0) }
                }
                .pickerStyle(.segmented)
                .frame(width: 260)
            }
            settingCard(icon: "photo", title: "背景图片",
                        desc: "选择本地图片作为软件背景，可随时恢复默认背景") {
                HStack(spacing: 8) {
                    Button("选择图片") { appState.pickBackgroundImage() }
                        .buttonStyle(.bordered)
                    Button("恢复默认") { appState.clearBackgroundImage() }
                        .buttonStyle(.bordered)
                }
            }
            backgroundPathLabel
        }
    }

    private var backgroundPathLabel: some View {
        Group {
            if let p = appState.backgroundImagePath {
                HStack(spacing: 8) {
                    if let img = appState.backgroundImage {
                        Image(nsImage: img)
                            .resizable()
                            .scaledToFill()
                            .frame(width: 40, height: 28)
                            .clipShape(RoundedRectangle(cornerRadius: 4))
                            .overlay(RoundedRectangle(cornerRadius: 4).stroke(.quaternary, lineWidth: 0.5))
                    }
                    Text("当前：\(p)")
                        .font(.system(size: 11))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                        .truncationMode(.middle)
                }
                .padding(.leading, 16)
            } else {
                Text("当前：默认背景")
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
                    .padding(.leading, 16)
            }
        }
    }

    // MARK: 链接与功能
    private var linksSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            sectionTitle("链接与功能")
            settingCard(icon: "heart.fill", title: "赞助 RailGo",
                        desc: "扫描二维码赞助项目，感谢你的支持",
                        action: { showSponsor = true }) {
                EmptyView()
            }
            settingCard(icon: "hands.clap.fill", title: "鸣谢",
                        desc: "查看开发团队与各位贡献者的鸣谢名单",
                        action: { showAcknowledgements = true }) {
                EmptyView()
            }
            settingCard(icon: "globe", title: "打开官网",
                        desc: "访问 RailGo 官方网站获取更多信息",
                        action: { openURL("https://docs.railgo.dev/") }) {
                EmptyView()
            }
            settingCard(icon: "rectangle.stack.badge.person.crop", title: "RailGo Center",
                        desc: "访问 RailGo Center 管理中心",
                        action: { openURL("https://center.zenglingkun.cn/") }) {
                EmptyView()
            }
            settingCard(icon: "person.3.fill", title: "加入交流群",
                        desc: "加入官方交流群反馈问题",
                        action: { showJoinGroup = true }) {
                EmptyView()
            }
        }
    }

    // MARK: 关于
    private var aboutSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            sectionTitle("关于")
            settingCard(icon: "info.circle", title: "版本信息") {
                Text(versionString)
                    .font(.system(size: 13))
            }
            settingCard(icon: "sparkles", title: "关于 RailGo") {
                VStack(alignment: .leading, spacing: 6) {
                    Text("RailGo 是一款智能铁路出行查询助手，提供车次、车站、动车组交路、列车图鉴等查询服务。")
                        .font(.system(size: 13))
                    Text("AZ Studio 版权所有")
                        .font(.system(size: 13))
                        .foregroundStyle(.secondary)
                }
            }
            settingCard(icon: "lock.shield", title: "隐私政策") {
                Button("查看隐私政策") { openURL("https://docs.railgo.dev/Agreements/PrivacyTerms.html") }
                    .buttonStyle(.borderless)
            }
        }
    }

    // MARK: 组件
    private var themeBinding: Binding<AppTheme> {
        Binding(get: { appState.theme },
                set: { appState.theme = $0; appState.applyTheme() })
    }

    private func sectionTitle(_ title: String) -> some View {
        Text(title)
            .font(.system(size: 14, weight: .bold))
            .padding(.top, 4)
    }

    private func settingCard<Content: View>(icon: String, title: String, desc: String? = nil,
                                             action: (() -> Void)? = nil,
                                             @ViewBuilder content: () -> Content) -> some View {
        HStack(spacing: 14) {
            Image(systemName: icon)
                .font(.system(size: 18))
                .foregroundStyle(RailGoTheme.accent)
                .frame(width: 24)
            VStack(alignment: .leading, spacing: 3) {
                Text(title).font(.system(size: 13, weight: .semibold))
                if let desc { Text(desc).font(.system(size: 11)).foregroundStyle(.secondary) }
            }
            Spacer()
            content()
            if action != nil {
                Image(systemName: "chevron.right")
                    .font(.system(size: 12))
                    .foregroundStyle(.secondary)
            }
        }
        .padding(14)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 10))
        .overlay(RoundedRectangle(cornerRadius: 10).stroke(.quaternary, lineWidth: 0.5))
        .contentShape(RoundedRectangle(cornerRadius: 10))
        .onTapGesture { action?() }
    }

    private func openURL(_ urlString: String) {
        if let url = URL(string: urlString) { NSWorkspace.shared.open(url) }
    }

    private var joinGroupSheet: some View {
        VStack(spacing: 16) {
            Text("加入交流群").font(.system(size: 16, weight: .bold))
            Text("复制群号加入群聊【RailGo 官方反馈 | 重拳出击盗版中】652032716")
                .font(.system(size: 13))
                .multilineTextAlignment(.center)
            Text("群号：652032716")
                .font(.system(size: 20, weight: .bold))
            HStack {
                Button("关闭") { showJoinGroup = false }
                    .buttonStyle(.bordered)
                Button("复制群号") {
                    NSPasteboard.general.clearContents()
                    NSPasteboard.general.setString("652032716", forType: .string)
                    showJoinGroup = false
                }
                .buttonStyle(.borderedProminent)
                .tint(RailGoTheme.accent)
            }
        }
        .padding(28)
        .frame(width: 380)
    }

    // MARK: 赞助弹窗
    private var sponsorSheet: some View {
        VStack(spacing: 14) {
            HStack {
                Text("赞助 RailGo")
                    .font(.system(size: 16, weight: .bold))
                Spacer()
                Button {
                    showSponsor = false
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 15))
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
            }
            Text("软件运营需要消耗较多资金，如果您有能力，欢迎赞助我们以补贴运营费用！亦或支持一下我们的周边～")
                .font(.system(size: 12))
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            sponsorImageView
                .frame(maxWidth: 420, maxHeight: 420)
                .background(Color.white)
                .clipShape(RoundedRectangle(cornerRadius: 10))
                .overlay(RoundedRectangle(cornerRadius: 10).stroke(.quaternary, lineWidth: 0.5))
            HStack {
                Spacer()
                Button("关闭") { showSponsor = false }
                    .buttonStyle(.borderedProminent)
                    .tint(RailGoTheme.accent)
            }
        }
        .padding(24)
        .frame(width: 480)
        .background(Color(nsColor: .windowBackgroundColor))
    }

    /// 赞助二维码（深色模式下也保持浅色底，保证可扫描）
    @ViewBuilder
    private var sponsorImageView: some View {
        if let image = bundledSponsorImage() {
            Image(nsImage: image)
                .resizable()
                .interpolation(.high)
                .scaledToFit()
                .padding(10)
                .background(Color.white)
        } else {
            VStack(spacing: 8) {
                Image(systemName: "qrcode")
                    .font(.system(size: 60))
                    .foregroundStyle(.secondary)
                Text("赞助二维码加载失败")
                    .font(.system(size: 12))
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    private func bundledSponsorImage() -> NSImage? {
        if let url = Bundle.main.url(forResource: "赞助", withExtension: "jpg"),
           let image = NSImage(contentsOf: url) {
            return image
        }
        if let url = Bundle.main.url(forResource: "Sponsor", withExtension: "jpg"),
           let image = NSImage(contentsOf: url) {
            return image
        }
        return nil
    }
}
