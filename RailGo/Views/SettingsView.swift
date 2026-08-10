//  SettingsView.swift
//  设置页面（镜像 SettingsPage.xaml）
//  Copyright © 2026 AZ Studio. All rights reserved.

import SwiftUI
import AppKit

struct SettingsView: View {
    @EnvironmentObject var appState: AppState
    @State private var showJoinGroup = false

    private let versionString = "RailGo For Mac 0.0.1.0"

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
    }

    // MARK: 数据源设置
    private var dataSourceSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            sectionTitle("数据源设置")
            settingCard(icon: "externaldrive.connected.to.line.below", title: "数据源设置",
                        desc: "设置离线数据库，数据源集合，以及第三方数据等") {
                EmptyView()
            }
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
                Text("当前：\(p)")
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
                    .padding(.leading, 16)
                    .lineLimit(1)
                    .truncationMode(.middle)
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
                    Text("RailGo 是一款智能铁路出行查询助手，提供车次、车站、动车组交路等查询服务。")
                        .font(.system(size: 13))
                    Text("AZ Studio 版权所有")
                        .font(.system(size: 13))
                        .foregroundStyle(.secondary)
                }
            }
            settingCard(icon: "lock.shield", title: "隐私政策") {
                Button("查看隐私政策") { openURL("https://docs.railgo.dev/privacy") }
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
                .foregroundStyle(Color(.sRGB, red: 17/255, green: 69/255, blue: 152/255))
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
                .tint(Color(.sRGB, red: 17/255, green: 69/255, blue: 152/255))
            }
        }
        .padding(28)
        .frame(width: 380)
    }
}
