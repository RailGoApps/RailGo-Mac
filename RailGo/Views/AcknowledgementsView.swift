//  AcknowledgementsView.swift
//  鸣谢名单（依据根目录《需求文档.md》第 5 章实现）
//  Copyright © 2026 AZ Studio. All rights reserved.

import SwiftUI
import AppKit

// MARK: - 名单数据模型

/// 带头像与名字的成员（开发 / 特别鸣谢）
struct AckPerson: Identifiable, Hashable {
    let id: String
    let name: String
    let qq: String

    /// QQ 公共头像接口
    var avatarURL: URL? {
        URL(string: "https://q1.qlogo.cn/g?b=qq&s=100&nk=\(qq)")
    }
}

/// 数据源表格行
struct AckDataSource: Identifiable, Hashable {
    let id = UUID()
    let name: String
    let site: String
    let feature: String
}

/// 合作伙伴
struct AckPartner: Identifiable, Hashable {
    let id = UUID()
    let name: String
    let site: String
}

// MARK: - 鸣谢页面

struct AcknowledgementsView: View {
    @Environment(\.dismiss) private var dismiss

    /// 开发成员（硬编码）
    private let developers: [AckPerson] = [
        AckPerson(id: "dev1", name: "辰墨", qq: "1316280182"),
        AckPerson(id: "dev2", name: "TKP30", qq: "572747232"),
        AckPerson(id: "dev3", name: "姜胤", qq: "1219439938"),
        AckPerson(id: "dev4", name: "mstouk57g", qq: "3776473661"),
        AckPerson(id: "dev5", name: "心不负相思", qq: "1808717406")
    ]

    /// 特别鸣谢（硬编码）
    private let specialThanks: [AckPerson] = [
        AckPerson(id: "st1", name: "XieXiLin", qq: "3068342155"),
        AckPerson(id: "st2", name: "bcdt", qq: "2396807944"),
        AckPerson(id: "st3", name: "lihugang", qq: "3186095880"),
        AckPerson(id: "st4", name: "Sutarn", qq: "1482163108"),
        AckPerson(id: "st5", name: "小白告天", qq: "11482827")
    ]

    /// 服务器赞助者（仅 QQ 号，不显示名字）
    private let serverSponsors: [String] = [
        "1708208890", "525637945", "11482827", "740528989",
        "375166221", "1067519395", "2068364343", "3418736198"
    ]

    /// 动车组图片贡献者（硬编码部分，远程部分加载后合并去重）
    private let picgiveLocal: [String] = [
        "1972867189", "2151235831", "1069943593", "525637945", "3596323062",
        "2377807972", "982588465", "1779378782", "516127399", "2533221373",
        "2387845184", "365736548", "1983163227", "3111737636"
    ]

    /// 合作伙伴
    private let partners: [AckPartner] = [
        AckPartner(name: "RailGo.Parser", site: "railgo.dev"),
        AckPartner(name: "OpenCRHTracker", site: "crh.lihugang.top"),
        AckPartner(name: "CT Photos", site: "train.idcmoss.cn")
    ]

    /// 数据源表格
    private let dataSources: [AckDataSource] = [
        AckDataSource(name: "RailGo.Parser", site: "railgo.dev", feature: "车次、车站、正晚点、动车组担当、大屏"),
        AckDataSource(name: "OpenCRHTracker", site: "crh.lihugang.top", feature: "担当、配属"),
        AckDataSource(name: "CT Photos", site: "train.idcmoss.cn", feature: "列车图鉴")
    ]

    /// 远程名单状态
    @State private var picgiveUsers: [String] = []
    @State private var sponsorUsers: [String] = []
    @State private var feedbackUsers: [String] = []
    @State private var remoteLoaded = false

    var body: some View {
        VStack(spacing: 0) {
            headerBar
            Divider()
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    personSection(title: "开发", people: developers)
                    personSection(title: "特别鸣谢", people: specialThanks)
                    partnerSection
                    dataSourceSection
                    if !sponsorUsers.isEmpty {
                        avatarSection(title: "赞助", qqList: sponsorUsers,
                                     note: "感谢以下赞助者对 RailGo 的支持")
                    }
                    avatarSection(title: "服务器赞助者", qqList: serverSponsors,
                                 note: "感谢以下赞助者提供的服务器资源")
                    avatarSection(title: "动车组图片", qqList: picgiveUsers,
                                 note: "感谢以下朋友提供的动车组图片，可在 tp.railgo.zenglingkun.cn 提交车图")
                    feedbackSection
                }
                .padding(22)
            }
        }
        .frame(width: 720, height: 620)
        .background(Color(nsColor: .windowBackgroundColor))
        .task {
            await loadRemoteLists()
        }
    }

    // MARK: 标题栏
    private var headerBar: some View {
        HStack {
            Text("鸣谢")
                .font(.system(size: 17, weight: .bold))
            Spacer()
            Button {
                dismiss()
            } label: {
                Image(systemName: "xmark.circle.fill")
                    .font(.system(size: 15))
                    .foregroundStyle(.secondary)
            }
            .buttonStyle(.plain)
            .help("关闭")
        }
        .padding(.horizontal, 22)
        .padding(.vertical, 14)
    }

    // MARK: 开发 / 特别鸣谢
    private func personSection(title: String, people: [AckPerson]) -> some View {
        section(title: title) {
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 150), spacing: 12)], spacing: 12) {
                ForEach(people) { person in
                    HStack(spacing: 10) {
                        QQAvatar(url: person.avatarURL, size: 46)
                        Text(person.name)
                            .font(.system(size: 13, weight: .medium))
                            .lineLimit(1)
                            .truncationMode(.tail)
                        Spacer(minLength: 0)
                    }
                    .padding(8)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 10))
                }
            }
        }
    }

    // MARK: 合作伙伴
    private var partnerSection: some View {
        section(title: "合作伙伴") {
            VStack(spacing: 0) {
                ForEach(Array(partners.enumerated()), id: \.element.id) { index, partner in
                    HStack {
                        Image(systemName: "link.circle.fill")
                            .foregroundStyle(RailGoTheme.accent)
                        Text(partner.name)
                            .font(.system(size: 13))
                        Spacer()
                        Text(partner.site)
                            .font(.system(size: 11))
                            .foregroundStyle(.secondary)
                    }
                    .padding(.vertical, 8)
                    .padding(.horizontal, 4)
                    .contentShape(Rectangle())
                    .onTapGesture { copyLink(partner.site) }
                    if index < partners.count - 1 {
                        Divider().opacity(0.5)
                    }
                }
            }
        }
    }

    // MARK: 数据源
    private var dataSourceSection: some View {
        section(title: "数据源") {
            VStack(spacing: 0) {
                HStack {
                    Text("数据源").frame(width: 130, alignment: .leading)
                    Text("官网").frame(width: 170, alignment: .leading)
                    Text("相关功能").frame(maxWidth: .infinity, alignment: .leading)
                }
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(.secondary)
                .padding(.vertical, 6)
                .padding(.horizontal, 4)
                Divider().opacity(0.5)
                ForEach(Array(dataSources.enumerated()), id: \.element.id) { index, item in
                    HStack {
                        Text(item.name)
                            .font(.system(size: 12))
                            .frame(width: 130, alignment: .leading)
                        Text(item.site)
                            .font(.system(size: 12))
                            .foregroundStyle(RailGoTheme.accent)
                            .frame(width: 170, alignment: .leading)
                            .contentShape(Rectangle())
                            .onTapGesture { copyLink(item.site) }
                        Text(item.feature)
                            .font(.system(size: 12))
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .padding(.vertical, 7)
                    .padding(.horizontal, 4)
                    if index < dataSources.count - 1 {
                        Divider().opacity(0.5)
                    }
                }
            }
            .overlay(alignment: .bottomTrailing) {
                Text("点击官网可复制链接")
                    .font(.system(size: 10))
                    .foregroundStyle(.tertiary)
                    .padding(.trailing, 4)
                    .offset(y: 14)
            }
        }
    }

    // MARK: 头像组（服务器赞助者 / 动车组图片 / 赞助）
    private func avatarSection(title: String, qqList: [String], note: String) -> some View {
        section(title: title) {
            if qqList.isEmpty {
                Text("加载中…")
                    .font(.system(size: 12))
                    .foregroundStyle(.secondary)
            } else {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 68), spacing: 10)], spacing: 10) {
                    ForEach(qqList, id: \.self) { qq in
                        QQAvatar(url: URL(string: "https://q1.qlogo.cn/g?b=qq&s=100&nk=\(qq)"),
                                 size: 46)
                    }
                }
                Text(note)
                    .font(.system(size: 10))
                    .foregroundStyle(.tertiary)
                    .padding(.top, 2)
            }
        }
    }

    // MARK: 反馈
    private var feedbackSection: some View {
        section(title: "反馈") {
            if feedbackUsers.isEmpty {
                Text("暂无反馈用户数据")
                    .font(.system(size: 12))
                    .foregroundStyle(.secondary)
            } else {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 60), spacing: 8)], spacing: 8) {
                    ForEach(feedbackUsers, id: \.self) { qq in
                        QQAvatar(url: URL(string: "https://q1.qlogo.cn/g?b=qq&s=100&nk=\(qq)"),
                                 size: 38)
                    }
                }
            }
        }
    }

    // MARK: 通用分区容器
    private func section<Content: View>(title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.system(size: 14, weight: .bold))
            content()
        }
        .padding(14)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12))
    }

    // MARK: 复制链接
    private func copyLink(_ site: String) {
        let value = "https://\(site)"
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(value, forType: .string)
    }

    // MARK: 远程名单加载
    private func loadRemoteLists() async {
        guard !remoteLoaded else { return }
        remoteLoaded = true

        // 动车组图片贡献者：本地硬编码 + 远程合并去重
        var merged = picgiveLocal
        if let remote = try? await OnlineApiService.picgiveUsers() {
            merged = Array(Set(merged + remote))
                .filter { !$0.isEmpty && $0 != "000000000" }
                .sorted()
        }
        picgiveUsers = merged

        // 赞助名单（远程接口，接口不可用时该分区自动隐藏）
        if let remote = try? await OnlineApiService.sponsorUsers() {
            sponsorUsers = remote
        }

        // 反馈名单（远程接口）
        if let remote = try? await OnlineApiService.feedbackUsers() {
            feedbackUsers = remote
        }
    }
}

// MARK: - QQ 公共头像
struct QQAvatar: View {
    let url: URL?
    var size: CGFloat = 46

    var body: some View {
        ZStack {
            Circle()
                .fill(Color(nsColor: .controlBackgroundColor))
            if let url {
                AsyncImage(url: url) { phase in
                    switch phase {
                    case .success(let image):
                        image.resizable().scaledToFill()
                    case .failure:
                        Image(systemName: "person.fill")
                            .font(.system(size: size * 0.4))
                            .foregroundStyle(.secondary)
                    default:
                        ProgressView().controlSize(.small)
                    }
                }
            } else {
                Image(systemName: "person.fill")
                    .font(.system(size: size * 0.4))
                    .foregroundStyle(.secondary)
            }
        }
        .frame(width: size, height: size)
        .clipShape(Circle())
        .overlay(Circle().stroke(Color.primary.opacity(0.12), lineWidth: 0.8))
    }
}
