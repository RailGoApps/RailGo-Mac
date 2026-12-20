//  CoachPicView.swift
//  列车车厢图（新版接口 getCoachPic）
//  Copyright © 2026 AZ Studio. All rights reserved.

import SwiftUI

// MARK: - 车厢图弹窗
struct CoachPicSheet: View {
    let trainNumber: String
    let data: CoachPicResponse

    @Environment(\.dismiss) private var dismiss

    private let columns = [GridItem(.adaptive(minimum: 220, maximum: 320), spacing: 14)]

    var body: some View {
        VStack(spacing: 0) {
            header
            Divider()
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    if let carPic = data.carPic, !carPic.isEmpty, let url = URL(string: carPic) {
                        compositionCard(url: url)
                    }
                    if let infos = data.carInfo, !infos.isEmpty {
                        carInfoSection(infos)
                    }
                    if let list = data.coachPicList, !list.isEmpty {
                        coachListSection(list)
                    }
                    if let list = data.coachDetailPicList, !list.isEmpty {
                        detailPicSection(list)
                    }
                }
                .padding(20)
            }
        }
        .frame(minWidth: 700, idealWidth: 900, minHeight: 560, idealHeight: 780)
    }

    // MARK: 顶部
    private var header: some View {
        HStack(spacing: 12) {
            Image(systemName: "tram.fill")
                .font(.system(size: 18))
                .foregroundStyle(RailGoTheme.accent)
            VStack(alignment: .leading, spacing: 2) {
                Text("列车车厢图")
                    .font(.system(size: 16, weight: .bold))
                HStack(spacing: 6) {
                    Text(trainNumber)
                        .font(.system(size: 12, weight: .semibold))
                    if let carType = data.carType, !carType.isEmpty {
                        Text(carType)
                            .font(.system(size: 11))
                            .padding(.horizontal, 6).padding(.vertical, 2)
                            .background(RailGoTheme.accent.opacity(0.15), in: Capsule())
                            .foregroundStyle(RailGoTheme.accent)
                    }
                    if let code = data.carCode, !code.isEmpty {
                        Text(code)
                            .font(.system(size: 11))
                            .foregroundStyle(.secondary)
                    }
                    if let style = data.trainStyle, !style.isEmpty {
                        Text("车型 \(style)")
                            .font(.system(size: 11))
                            .foregroundStyle(.secondary)
                    }
                }
            }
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
        .padding(.horizontal, 18)
        .padding(.vertical, 12)
    }

    // MARK: 编组示意图
    private func compositionCard(url: URL) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            sectionTitle("列车编组示意", icon: "rectangle.split.3x1")
            AsyncImage(url: url) { phase in
                switch phase {
                case .success(let image):
                    image.resizable().scaledToFit()
                case .failure:
                    failPlaceholder
                default:
                    ZStack {
                        Color.secondary.opacity(0.08)
                        ProgressView()
                    }
                    .frame(maxWidth: .infinity, minHeight: 120)
                }
            }
            .frame(maxWidth: .infinity)
            .background(Color(nsColor: .textBackgroundColor).opacity(0.35))
            .clipShape(RoundedRectangle(cornerRadius: 10))
        }
        .padding(16)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12))
    }

    // MARK: 车辆参数
    private func carInfoSection(_ infos: [CoachCarInfo]) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            sectionTitle("车辆参数", icon: "speedometer")
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 150), spacing: 10)], spacing: 10) {
                ForEach(infos) { info in
                    HStack(spacing: 8) {
                        if let urlStr = info.pictureUrl, !urlStr.isEmpty, let url = URL(string: urlStr) {
                            AsyncImage(url: url) { phase in
                                if case .success(let image) = phase {
                                    image.resizable().scaledToFit()
                                } else {
                                    Image(systemName: "square.dashed")
                                        .foregroundStyle(.secondary)
                                }
                            }
                            .frame(width: 22, height: 22)
                        }
                        VStack(alignment: .leading, spacing: 1) {
                            Text(info.pictureName ?? "")
                                .font(.system(size: 10))
                                .foregroundStyle(.secondary)
                            Text((info.pictureValue?.isEmpty == false ? info.pictureValue! : "--"))
                                .font(.system(size: 13, weight: .semibold))
                                .lineLimit(1)
                        }
                        Spacer(minLength: 0)
                    }
                    .padding(10)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color(nsColor: .controlBackgroundColor).opacity(0.6),
                                in: RoundedRectangle(cornerRadius: 8))
                }
            }
        }
        .padding(16)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12))
    }

    // MARK: 车厢图列表
    private func coachListSection(_ list: [CoachPicture]) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            sectionTitle("车厢示意图", icon: "square.grid.3x3")
            LazyVGrid(columns: columns, spacing: 14) {
                ForEach(list.sorted { ($0.picOrder ?? 0) < ($1.picOrder ?? 0) }) { pic in
                    VStack(alignment: .leading, spacing: 6) {
                        if let urlStr = pic.pictureUrl, let url = URL(string: urlStr) {
                            AsyncImage(url: url) { phase in
                                switch phase {
                                case .success(let image):
                                    image.resizable().scaledToFit()
                                case .failure:
                                    failPlaceholder
                                default:
                                    ZStack {
                                        Color.secondary.opacity(0.08)
                                        ProgressView()
                                    }
                                    .frame(maxWidth: .infinity, minHeight: 90)
                                }
                            }
                            .frame(maxWidth: .infinity)
                            .background(Color(nsColor: .textBackgroundColor).opacity(0.35))
                            .clipShape(RoundedRectangle(cornerRadius: 8))
                        }
                        Text(pic.pictureName ?? "")
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }
                }
            }
        }
        .padding(16)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12))
    }

    // MARK: 车厢细节
    private func detailPicSection(_ list: [CoachDetailPicture]) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            sectionTitle("车厢设施", icon: "sparkles")
            LazyVGrid(columns: columns, spacing: 14) {
                ForEach(list.sorted { ($0.picOrder ?? 0) < ($1.picOrder ?? 0) }) { pic in
                    VStack(alignment: .leading, spacing: 6) {
                        if let urlStr = pic.pictureUrl, let url = URL(string: urlStr) {
                            AsyncImage(url: url) { phase in
                                switch phase {
                                case .success(let image):
                                    image.resizable().scaledToFit()
                                case .failure:
                                    failPlaceholder
                                default:
                                    ZStack {
                                        Color.secondary.opacity(0.08)
                                        ProgressView()
                                    }
                                    .frame(maxWidth: .infinity, minHeight: 90)
                                }
                            }
                            .frame(maxWidth: .infinity)
                            .background(Color(nsColor: .textBackgroundColor).opacity(0.35))
                            .clipShape(RoundedRectangle(cornerRadius: 8))
                        }
                        Text(pic.pictureName ?? "")
                            .font(.system(size: 11))
                            .foregroundStyle(.secondary)
                            .lineLimit(3)
                    }
                }
            }
        }
        .padding(16)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12))
    }

    // MARK: 组件
    private func sectionTitle(_ title: String, icon: String) -> some View {
        HStack(spacing: 6) {
            Image(systemName: icon)
                .font(.system(size: 13))
                .foregroundStyle(RailGoTheme.accent)
            Text(title)
                .font(.system(size: 14, weight: .bold))
        }
    }

    private var failPlaceholder: some View {
        ZStack {
            Color.secondary.opacity(0.08)
            Image(systemName: "photo")
                .font(.system(size: 22))
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, minHeight: 90)
    }
}
