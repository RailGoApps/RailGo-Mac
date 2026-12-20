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
    case trainGallery
    case memorialTicket
    case stationInfo
    case stationToStation
    case settings

    var id: String { rawValue }

    var title: String {
        switch self {
        case .home: return "首页"
        case .emuRouting: return "动车组交路"
        case .trainNumber: return "车次查询"
        case .trainGallery: return "列车图鉴"
        case .memorialTicket: return "纪念车票"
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
        case .trainGallery: return "photo.on.rectangle.angled"
        case .memorialTicket: return "ticket.fill"
        case .stationInfo: return "building.2"
        case .stationToStation: return "arrow.left.arrow.right"
        case .settings: return "gearshape"
        }
    }

    /// 该功能是否依赖网络。离线模式下此类功能在侧边栏与首页均置灰不可点击。
    var requiresOnline: Bool {
        switch self {
        case .memorialTicket: return true
        default: return false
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

// MARK: - 全局配色
enum RailGoTheme {
    /// 主题色
    static let accent = Color(.sRGB, red: 17/255, green: 69/255, blue: 152/255)
    /// 深色模式下更明亮的主题色
    static let accentBright = Color(.sRGB, red: 64/255, green: 132/255, blue: 236/255)
}

// MARK: - 应用状态
final class AppState: ObservableObject {
    @Published var selectedPage: AppPage = .home
    @Published var selectedTrainNumber: String? = nil
    @Published var taskIsInProgress: Bool = false
    @Published var showErrorInfoBar: Bool = false
    @Published var errorInfoBarTitle: String = ""
    @Published var errorInfoBarContent: String = ""

    /// 错误提示自动关闭任务
    private var errorDismissToken: DispatchWorkItem?

    @Published var theme: AppTheme {
        didSet { saveTheme() }
    }

    @Published var backgroundImagePath: String? {
        didSet {
            saveBackgroundPath()
            // 触发背景图片重新加载
            loadBackgroundImage()
        }
    }

    /// 当前已加载的背景图片（缓存，避免每次访问都重新从磁盘读取）
    @Published var backgroundImage: NSImage? = nil

    @Published var bannerImages: [String] = []

    init() {
        let savedTheme = UserDefaults.standard.string(forKey: "appTheme") ?? "system"
        self.theme = AppTheme(rawValue: savedTheme) ?? .system
        self.backgroundImagePath = UserDefaults.standard.string(forKey: "backgroundImagePath")
        loadBackgroundImage()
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
            self.scheduleErrorDismiss()
        }
    }

    /// 错误提示 4 秒后自动消失，避免长期遮挡界面
    private func scheduleErrorDismiss() {
        errorDismissToken?.cancel()
        let token = DispatchWorkItem { [weak self] in
            self?.showErrorInfoBar = false
        }
        errorDismissToken = token
        DispatchQueue.main.asyncAfter(deadline: .now() + 4, execute: token)
    }

    // MARK: 背景图片
    func pickBackgroundImage() {        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.png, .jpeg, .image]
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false
        panel.canChooseFiles = true
        panel.title = "选择背景图片"
        if panel.runModal() == .OK, let url = panel.url {
            // 安全处理沙盒路径：启动安全访问
            let didStartAccessing = url.startAccessingSecurityScopedResource()
            let path = url.path
            if FileManager.default.fileExists(atPath: path) {
                backgroundImagePath = path
                if didStartAccessing {
                    // 不立即停止访问，保留路径以便后续读取
                    // 下次启动时通过 bookmark 恢复
                }
            } else {
                showError("文件不存在：\(path)")
                if didStartAccessing { url.stopAccessingSecurityScopedResource() }
            }
        }
    }

    func clearBackgroundImage() {
        backgroundImagePath = nil
        backgroundImage = nil
    }

    private func saveBackgroundPath() {
        if let path = backgroundImagePath {
            UserDefaults.standard.set(path, forKey: "backgroundImagePath")
        } else {
            UserDefaults.standard.removeObject(forKey: "backgroundImagePath")
        }
    }

    // MARK: 背景图片加载（缓存 NSImage，避免每次访问都从磁盘读取）
    private func loadBackgroundImage() {
        guard let path = backgroundImagePath else {
            DispatchQueue.main.async { self.backgroundImage = nil }
            return
        }
        guard FileManager.default.fileExists(atPath: path) else {
            DispatchQueue.main.async { self.backgroundImage = nil }
            return
        }
        // 在后台线程加载图片，避免阻塞 UI
        DispatchQueue.global(qos: .userInitiated).async {
            let image = NSImage(contentsOfFile: path)
            DispatchQueue.main.async {
                self.backgroundImage = image
            }
        }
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
