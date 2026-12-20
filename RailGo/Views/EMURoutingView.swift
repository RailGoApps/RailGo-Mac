//  EMURoutingView.swift
//  动车组交路查询
//  Copyright © 2026 AZ Studio. All rights reserved.

import SwiftUI

struct EMURoutingView: View {
    @EnvironmentObject var appState: AppState
    @State private var keyword = ""
    @State private var results: [EmuRunRecord] = []
    @State private var selectedEmu: EmuRunRecord?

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
        .navigationTitle("动车组交路")
    }

    // MARK: 搜索面板
    private var searchPane: some View {
        VStack(alignment: .leading, spacing: 0) {
            searchHeader
            Rectangle()
                .fill(Color(nsColor: .separatorColor).opacity(0.3))
                .frame(height: 0.5)
            searchResultsList
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .clipped()
    }

    private var searchHeader: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("搜索动车组")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(.primary)
            HStack(spacing: 6) {
                TextField("如：CR400AF-0207", text: $keyword)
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
                .tint(Color(.sRGB, red: 17/255, green: 69/255, blue: 152/255))
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
    }

    @ViewBuilder
    private var searchResultsList: some View {
        if results.isEmpty {
            VStack(spacing: 8) {
                Image(systemName: "train.side.front.car")
                    .font(.system(size: 36))
                    .foregroundStyle(.secondary)
                Text("暂无结果")
                    .font(.system(size: 13))
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else {
            ScrollView {
                LazyVStack(spacing: 2) {
                    ForEach(results) { item in
                        EmuRow(item: item)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(
                                RoundedRectangle(cornerRadius: 6)
                                    .fill(selectedEmu?.id == item.id ? Color(.sRGB, red: 17/255, green: 69/255, blue: 152/255).opacity(0.15) : Color.clear)
                            )
                            .onTapGesture {
                                selectedEmu = item
                            }
                    }
                }
                .padding(6)
            }
        }
    }

    // MARK: 详情面板（使用 @ViewBuilder 避免 AnyView 包装，提升性能）
    @ViewBuilder
    private var detailPane: some View {
        if let emu = selectedEmu {
            emuDetail(emu: emu).padding(20)
        } else {
            EmptyStateView(icon: "train.side.front.car", title: "输入动车组编号查询交路信息")
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    private func emuDetail(emu: EmuRunRecord) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                emuInfoCard(emu: emu)
            }
        }
    }

    private func emuInfoCard(emu: EmuRunRecord) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(emu.emuNoFull ?? "--")
                    .font(.system(size: 22, weight: .bold))
                Spacer()
                if let model = emu.emuNoModel {
                    Text(model)
                        .font(.system(size: 12, weight: .semibold))
                        .padding(.horizontal, 8).padding(.vertical, 3)
                        .background(Color(.sRGB, red: 17/255, green: 69/255, blue: 152/255).opacity(0.15), in: Capsule())
                }
            }
            HStack(spacing: 16) {
                InfoChip(label: "运行日期", value: emu.runDate ?? "--")
                InfoChip(label: "车次", value: emu.trainNum ?? "--")
                InfoChip(label: "联挂", value: emu.coupling == true ? "是" : "否")
            }
            HStack(spacing: 16) {
                InfoChip(label: "车型", value: emu.emuNoModel ?? "--")
                InfoChip(label: "车号", value: emu.emuNoCode ?? "--")
            }
        }
        .padding(16)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12))
    }

    // MARK: 逻辑
    private func search() async {
        guard !keyword.trimmingCharacters(in: .whitespaces).isEmpty else { return }
        appState.showLoading()
        do {
            results = try await OnlineApiService.emuQuery(keyword: keyword)
            selectedEmu = nil
        } catch {
            appState.showError(error.localizedDescription)
            results = []
        }
        appState.hideLoading()
    }
}

// MARK: - 动车组行
struct EmuRow: View {
    let item: EmuRunRecord
    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "train.side.front.car")
                .foregroundStyle(Color(.sRGB, red: 17/255, green: 69/255, blue: 152/255))
                .font(.system(size: 14))
            VStack(alignment: .leading, spacing: 2) {
                Text(item.emuNoFull ?? "--")
                    .font(.system(size: 13, weight: .medium))
                Text("\(item.runDate ?? "") · \(item.trainNum ?? "")")
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
            }
            Spacer()
        }
    }
}
