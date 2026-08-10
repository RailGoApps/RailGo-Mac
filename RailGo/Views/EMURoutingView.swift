//  EMURoutingView.swift
//  动车组交路查询
//  Copyright © 2026 AZ Studio. All rights reserved.

import SwiftUI

struct EMURoutingView: View {
    @EnvironmentObject var appState: AppState
    @State private var keyword = ""
    @State private var results: [EmuOperation] = []
    @State private var selectedEmu: EmuOperation?

    var body: some View {
        VStack(spacing: 0) {
            HSplitView {
                searchPane
                    .frame(minWidth: 260, idealWidth: 300, maxWidth: 380)
                detailPane
                    .frame(minWidth: 320)
            }
        }
        .navigationTitle("动车组交路")
    }

    // MARK: 搜索面板
    private var searchPane: some View {
        VStack(alignment: .leading, spacing: 0) {
            searchHeader
            Divider()
            searchResultsList
        }
    }

    private var searchHeader: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("动车组交路查询")
                .font(.system(size: 18, weight: .bold))
                .foregroundStyle(.white)
            Text("输入动车组编号进行查询")
                .font(.system(size: 12))
                .foregroundStyle(.white.opacity(0.8))
            HStack {
                TextField("如：CR400AF-0207", text: $keyword)
                    .textFieldStyle(.roundedBorder)
                    .onSubmit { Task { await search() } }
                Button {
                    Task { await search() }
                } label: {
                    Image(systemName: "magnifyingglass")
                }
                .buttonStyle(.borderedProminent)
                .tint(.white)
            }
        }
        .padding(16)
        .background(Color(.sRGB, red: 17/255, green: 69/255, blue: 152/255))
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
                                    .fill(selectedEmu?.id == item.id ? Color.accentColor.opacity(0.15) : Color.clear)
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

    // MARK: 详情面板
    private var detailPane: AnyView {
        if let emu = selectedEmu {
            return AnyView(emuDetail(emu: emu).padding(20))
        } else {
            return AnyView(EmptyStateView(icon: "train.side.front.car", title: "输入动车组编号查询交路信息")
                .frame(maxWidth: .infinity, maxHeight: .infinity))
        }
    }

    private func emuDetail(emu: EmuOperation) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                emuInfoCard(emu: emu)
            }
        }
    }

    private func emuInfoCard(emu: EmuOperation) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(emu.emuNoFull ?? emu.emu_no ?? "")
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
                InfoChip(label: "日期", value: emu.date ?? "--")
                InfoChip(label: "车次", value: emu.train_no ?? "--")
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
    let item: EmuOperation
    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "train.side.front.car")
                .foregroundStyle(Color(.sRGB, red: 17/255, green: 69/255, blue: 152/255))
                .font(.system(size: 14))
            VStack(alignment: .leading, spacing: 2) {
                Text(item.emuNoFull ?? item.emu_no ?? "")
                    .font(.system(size: 13, weight: .medium))
                Text("\(item.date ?? "") · \(item.train_no ?? "")")
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
            }
            Spacer()
        }
    }
}
