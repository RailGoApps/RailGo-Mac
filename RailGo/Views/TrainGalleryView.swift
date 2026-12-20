//  TrainGalleryView.swift
//  列车图鉴（车型照片库，接口见《列车图鉴API.txt》）
//  Copyright © 2026 AZ Studio. All rights reserved.

import SwiftUI

struct TrainGalleryView: View {
    @EnvironmentObject var appState: AppState

    @State private var keyword = ""
    @State private var models: [CTModel] = []
    @State private var selectedModel: CTModel?
    @State private var loading = false
    @State private var searched = false
    @State private var viewerPhoto: CTPhoto?

    /// 一行显示 4 张图
    private let gridColumns = Array(repeating: GridItem(.flexible(), spacing: 12), count: 4)

    private let hotKeywords = ["CR400AF", "CR400BF", "复兴号", "CRH380A", "HXD3D", "CRH3A"]

    var body: some View {
        HStack(spacing: 0) {
            searchPane
                .frame(width: 280)
                .background(Color(nsColor: .controlBackgroundColor).opacity(0.4))

            Rectangle()
                .fill(Color(nsColor: .separatorColor).opacity(0.5))
                .frame(width: 1)

            detailPane
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .navigationTitle("列车图鉴")
        .sheet(item: $viewerPhoto) { photo in
            PhotoViewerSheet(photo: photo)
        }
    }

    // MARK: - 左侧：搜索 + 车型列表
    private var searchPane: some View {
        VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: 8) {
                Text("搜索车型")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(.primary)
                HStack(spacing: 6) {
                    TextField("如：CR400AF", text: $keyword)
                        .textFieldStyle(.roundedBorder)
                        .onSubmit { Task { await search() } }
                    Button {
                        Task { await search() }
                    } label: {
                        Image(systemName: "magnifyingglass")
                            .font(.system(size: 11, weight: .semibold))
                            .frame(width: 18, height: 18)
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.small)
                    .tint(RailGoTheme.accent)
                }
                if !searched && models.isEmpty {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 6) {
                            ForEach(hotKeywords, id: \.self) { k in
                                Button(k) {
                                    keyword = k
                                    Task { await search() }
                                }
                                .font(.system(size: 11))
                                .buttonStyle(.bordered)
                                .controlSize(.mini)
                            }
                        }
                        .padding(.vertical, 2)
                    }
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)

            Rectangle()
                .fill(Color(nsColor: .separatorColor).opacity(0.3))
                .frame(height: 0.5)

            modelList
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .clipped()
    }

    @ViewBuilder
    private var modelList: some View {
        if models.isEmpty {
            VStack(spacing: 8) {
                Image(systemName: "photo.on.rectangle.angled")
                    .font(.system(size: 34))
                    .foregroundStyle(.secondary)
                Text(searched ? "没有找到匹配的车型" : "输入关键词开始浏览")
                    .font(.system(size: 12))
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else {
            ScrollView {
                LazyVStack(spacing: 2) {
                    ForEach(models) { model in
                        HStack(spacing: 8) {
                            Image(systemName: "tram.fill")
                                .foregroundStyle(RailGoTheme.accent)
                                .font(.system(size: 13))
                            VStack(alignment: .leading, spacing: 2) {
                                Text(model.displayName)
                                    .font(.system(size: 13, weight: .medium))
                                    .lineLimit(1)
                                Text("\(model.modelCode ?? "") · \(model.totalPhotos ?? 0) 张")
                                    .font(.system(size: 10))
                                    .foregroundStyle(.secondary)
                                    .lineLimit(1)
                            }
                            Spacer()
                        }
                        .padding(.horizontal, 8)
                        .padding(.vertical, 6)
                        .background(
                            RoundedRectangle(cornerRadius: 6)
                                .fill(selectedModel?.id == model.id
                                      ? RailGoTheme.accent.opacity(0.15)
                                      : Color.clear)
                        )
                        .contentShape(Rectangle())
                        .onTapGesture {
                            selectedModel = model
                        }
                    }
                }
                .padding(6)
            }
        }
    }

    // MARK: - 右侧：车型详情 + 照片墙
    @ViewBuilder
    private var detailPane: some View {
        if let model = selectedModel {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    modelInfoCard(model)
                    if model.photos.isEmpty {
                        Text("该车型暂无参考照片")
                            .font(.system(size: 12))
                            .foregroundStyle(.secondary)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 40)
                    } else {
                        photoWall(model.photos)
                    }
                }
                .padding(20)
            }
        } else if loading {
            ProgressView("正在加载车型照片…")
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else {
            EmptyStateView(icon: "photo.on.rectangle.angled", title: "选择左侧车型查看照片")
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    // MARK: 车型信息
    private func modelInfoCard(_ model: CTModel) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                Text(model.displayName)
                    .font(.system(size: 20, weight: .bold))
                if let code = model.modelCode {
                    Text(code)
                        .font(.system(size: 12, weight: .semibold))
                        .padding(.horizontal, 8).padding(.vertical, 3)
                        .background(RailGoTheme.accent.opacity(0.15), in: Capsule())
                        .foregroundStyle(RailGoTheme.accent)
                }
                Spacer()
            }
            HStack(spacing: 16) {
                InfoChip(label: "照片总数", value: "\(model.totalPhotos ?? 0)")
                InfoChip(label: "车厢外部", value: "\(model.exteriorPhotos ?? 0)")
                InfoChip(label: "车厢内部", value: "\(model.interiorPhotos ?? 0)")
                InfoChip(label: "制造厂", value: model.manufacturer ?? "--")
            }
            if let desc = model.modelDescription, !desc.isEmpty {
                Text(desc)
                    .font(.system(size: 12))
                    .foregroundStyle(.secondary)
                    .lineLimit(4)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(16)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12))
    }

    // MARK: 照片墙（一行 4 张）
    private func photoWall(_ photos: [CTPhoto]) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("参考照片")
                    .font(.system(size: 14, weight: .bold))
                Text("共 \(photos.count) 张")
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
                Spacer()
            }
            LazyVGrid(columns: gridColumns, spacing: 12) {
                ForEach(photos) { photo in
                    photoCell(photo)
                }
            }
        }
        .padding(16)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12))
    }

    private func photoCell(_ photo: CTPhoto) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            ZStack {
                if let urlStr = photo.thumbnailUrl ?? photo.bestImageUrl, let url = URL(string: urlStr) {
                    AsyncImage(url: url) { phase in
                        switch phase {
                        case .success(let image):
                            image.resizable().scaledToFill()
                        case .failure:
                            Color.secondary.opacity(0.12)
                        default:
                            ZStack {
                                Color.secondary.opacity(0.08)
                                ProgressView()
                            }
                        }
                    }
                } else {
                    Color.secondary.opacity(0.08)
                }
            }
            .frame(maxWidth: .infinity)
            .aspectRatio(4/3, contentMode: .fit)
            .clipped()
            .clipShape(RoundedRectangle(cornerRadius: 8))
            Text(photo.title ?? "列车照片")
                .font(.system(size: 11))
                .lineLimit(1)
            HStack(spacing: 6) {
                Text(photo.stationName ?? "--")
                    .font(.system(size: 10))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                Spacer(minLength: 0)
                if let likes = photo.likesCount {
                    HStack(spacing: 2) {
                        Image(systemName: "hand.thumbsup")
                        Text("\(likes)")
                    }
                    .font(.system(size: 10))
                    .foregroundStyle(.secondary)
                }
            }
        }
        .padding(8)
        .background(Color(nsColor: .controlBackgroundColor).opacity(0.6),
                    in: RoundedRectangle(cornerRadius: 8))
        .contentShape(Rectangle())
        .onTapGesture { viewerPhoto = photo }
        .onHover { hovering in
            if hovering { NSCursor.pointingHand.push() } else { NSCursor.pop() }
        }
    }

    // MARK: - 逻辑
    private func search() async {
        let kw = keyword.trimmingCharacters(in: .whitespaces)
        guard !kw.isEmpty else { return }
        loading = true
        appState.showLoading()
        do {
            let resp = try await OnlineApiService.gallerySearch(keyword: kw, page: 1, perPage: 40)
            models = resp.models ?? []
            searched = true
            // 默认选中第一个有照片的车型
            selectedModel = models.first(where: { !$0.photos.isEmpty }) ?? models.first
        } catch {
            appState.showError(error.localizedDescription)
            models = []
            searched = true
        }
        loading = false
        appState.hideLoading()
    }
}
