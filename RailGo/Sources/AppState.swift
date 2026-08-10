//  AppState.swift
//  应用状态管理（主题、背景、导航、加载、错误提示）
//  Copyright © 2026 AZ Studio. All rights reserved.

import SwiftUI
import AppKit
import Combine

// MARK: - 页面枚举
enum AppPage: String, CaseIterable, Identifiable {
    case home
    case emuRouting
    case trainNumber
    case stationInfo
    case stationToStation
    case settings

    var id: String { rawValue }

    var title: String {
        switch self {
        case .home: return "首页"
        case .emuRouting: return "动车组交路"
        case .trainNumber: return "车次查询"
        case .stationInfo: return "车站信息"
        case .stationToStation: return "站到站查询"
        case .settings: return "设置"
        }
    }

    var systemImage: String {
        switch self {
        case .home: return "house.fill"
        case .emuRouting: return "train.side.front.car"
        case .trainNumber: return "magnifyingglass"
        case .stationInfo: return "building.2"
        case .stationToStation: return "arrow.left.arrow.right"
        case .settings: return "gearshape"
        }
    }
}

// MARK: - 主题
enum AppTheme: String, CaseIterable {
    case light
    case dark
    case system

    var label: String {
        switch self {
        case .light: return "浅色"
        case .dark: return "深色"
        case .system: return "跟随系统"
        }
    }
}

// MARK: - 应用状态
final class AppState: ObservableObject {
    @Published var selectedPage: AppPage = .home
    @Published var selectedTrainNumber: String? = nil
    @Published var taskIsInProgress: Bool = false
    @Published var showErrorInfoBar: Bool = false
    @Published var errorInfoBarTitle: String = ""
    @Published var errorInfoBarContent: String = ""

    @Published var theme: AppTheme {
        didSet { saveTheme() }
    }

    @Published var backgroundImagePath: String? {
        didSet { saveBackgroundPath() }
    }

    @Published var bannerImages: [String] = []

    init() {
        let savedTheme = UserDefaults.standard.string(forKey: "appTheme") ?? "system"
        self.theme = AppTheme(rawValue: savedTheme) ?? .system
        self.backgroundImagePath = UserDefaults.standard.string(forKey: "backgroundImagePath")
        loadBannerImages()
    }

    // MARK: 主题应用
    func applyTheme() {
        DispatchQueue.main.async {
            switch self.theme {
            case .light:
                NSApp.appearance = NSAppearance(named: .aqua)
            case .dark:
                NSApp.appearance = NSAppearance(named: .darkAqua)
            case .system:
                NSApp.appearance = nil
            }
        }
    }

    private func saveTheme() {
        UserDefaults.standard.set(theme.rawValue, forKey: "appTheme")
    }

    // MARK: 导航
    func navigateToTrainDetail(trainNumber: String) {
        selectedTrainNumber = trainNumber
        selectedPage = .trainNumber
    }

    // MARK: 加载控制
    func showLoading() {
        DispatchQueue.main.async { self.taskIsInProgress = true }
    }

    func hideLoading() {
        DispatchQueue.main.async { self.taskIsInProgress = false }
    }

    // MARK: 错误提示
    func showError(_ message: String, title: String = "错误") {
        DispatchQueue.main.async {
            self.errorInfoBarTitle = title
            self.errorInfoBarContent = message
            self.showErrorInfoBar = true
            self.taskIsInProgress = false
        }
    }

    // MARK: 背景图片
    func pickBackgroundImage() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.png, .jpeg, .image]
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false
        panel.canChooseFiles = true
        panel.title = "选择背景图片"
        if panel.runModal() == .OK, let url = panel.url {
            let path = url.path
            if FileManager.default.fileExists(atPath: path) {
                backgroundImagePath = path
            } else {
                showError("文件不存在：\(path)")
            }
        }
    }

    func clearBackgroundImage() {
        backgroundImagePath = nil
    }

    private func saveBackgroundPath() {
        if let path = backgroundImagePath {
            UserDefaults.standard.set(path, forKey: "backgroundImagePath")
        } else {
            UserDefaults.standard.removeObject(forKey: "backgroundImagePath")
        }
    }

    // MARK: 背景图片 NSImage
    var backgroundImage: NSImage? {
        guard let path = backgroundImagePath else { return nil }
        guard FileManager.default.fileExists(atPath: path) else { return nil }
        return NSImage(contentsOfFile: path)
    }

    // MARK: Banner 图片加载
    private func loadBannerImages() {
        Task { [weak self] in
            guard let self = self else { return }
            do {
                let images = try await OnlineApiService.fetchBannerImages()
                if !images.isEmpty {
                    await MainActor.run {
                        self.bannerImages = images
                    }
                }
            } catch {
                // Banner 加载失败不影响主功能
            }
        }
    }
}
