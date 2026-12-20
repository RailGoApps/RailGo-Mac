//  PhotoViewer.swift
//  应用内图片查看器（列车图鉴 / 车型图片共用，无需跳转浏览器）
//  Copyright © 2026 AZ Studio. All rights reserved.

import SwiftUI

// MARK: - 图片查看弹窗
struct PhotoViewerSheet: View {
    let photo: CTPhoto
    var titleOverride: String? = nil

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 0) {
            header
            Divider()
            ScrollView {
                VStack(spacing: 14) {
                    imageBlock
                    metaBlock
                }
                .padding(20)
            }
        }
        .frame(minWidth: 640, idealWidth: 820, minHeight: 520, idealHeight: 720)
    }

    // MARK: 顶部标题栏
    private var header: some View {
        HStack(spacing: 10) {
            Image(systemName: "photo.fill")
                .foregroundStyle(RailGoTheme.accent)
            Text(titleOverride ?? photo.title ?? "列车图片")
                .font(.system(size: 15, weight: .semibold))
                .lineLimit(1)
            Spacer()
            Button {
                dismiss()
            } label: {
                Image(systemName: "xmark.circle.fill")
                    .font(.system(size: 16))
                    .foregroundStyle(.secondary)
            }
            .buttonStyle(.plain)
            .help("关闭")
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
    }

    // MARK: 大图
    private var imageBlock: some View {
        Group {
            if let urlStr = photo.bestImageUrl, let url = URL(string: urlStr) {
                AsyncImage(url: url) { phase in
                    switch phase {
                    case .success(let image):
                        image
                            .resizable()
                            .scaledToFit()
                            .frame(maxWidth: .infinity)
                            .clipShape(RoundedRectangle(cornerRadius: 10))
                    case .failure:
                        placeholder(text: "图片加载失败")
                    default:
                        ZStack {
                            Color.secondary.opacity(0.08)
                            ProgressView()
                        }
                        .frame(maxWidth: .infinity, minHeight: 240)
                    }
                }
            } else {
                placeholder(text: "暂无图片")
            }
        }
        .background(Color(nsColor: .textBackgroundColor).opacity(0.4))
        .clipShape(RoundedRectangle(cornerRadius: 10))
    }

    private func placeholder(text: String) -> some View {
        VStack(spacing: 8) {
            Image(systemName: "photo")
                .font(.system(size: 30))
                .foregroundStyle(.secondary)
            Text(text)
                .font(.system(size: 12))
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, minHeight: 240)
    }

    // MARK: 信息
    private var metaBlock: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                if let avatar = photo.author?.avatar, let url = URL(string: avatar) {
                    AsyncImage(url: url) { phase in
                        if case .success(let image) = phase {
                            image.resizable().scaledToFill()
                        } else {
                            Circle().fill(Color.secondary.opacity(0.2))
                        }
                    }
                    .frame(width: 30, height: 30)
                    .clipShape(Circle())
                }
                Text(photo.author?.nickname ?? "未知作者")
                    .font(.system(size: 13, weight: .medium))
                Spacer()
                if let likes = photo.likesCount {
                    Label("\(likes)", systemImage: "hand.thumbsup")
                        .font(.system(size: 11))
                        .foregroundStyle(.secondary)
                }
                if let views = photo.viewsCount {
                    Label("\(views)", systemImage: "eye")
                        .font(.system(size: 11))
                        .foregroundStyle(.secondary)
                }
            }
            Divider()
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 160), spacing: 12)], alignment: .leading, spacing: 8) {
                metaItem("车次", photo.trainNumber)
                metaItem("拍摄地点", photo.stationName)
                metaItem("路局", photo.railwayBureau)
                metaItem("拍摄日期", photo.shootDate)
                metaItem("分类", photo.category)
                metaItem("发布时间", photo.createdAt)
            }
        }
        .padding(16)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 10))
    }

    private func metaItem(_ label: String, _ value: String?) -> some View {
        HStack(spacing: 6) {
            Text(label)
                .font(.system(size: 11))
                .foregroundStyle(.secondary)
            Text((value?.isEmpty == false ? value! : "--"))
                .font(.system(size: 12, weight: .medium))
                .lineLimit(1)
            Spacer(minLength: 0)
        }
    }
}
