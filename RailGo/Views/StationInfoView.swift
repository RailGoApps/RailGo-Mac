//  StationInfoView.swift
//  车站信息查询
//  Copyright © 2026 AZ Studio. All rights reserved.

import SwiftUI

struct StationInfoView: View {
    @EnvironmentObject var appState: AppState
    @State private var keyword = ""
    @State private var results: [StationPreselectResult] = []
    @State private var selectedStation: StationPreselectResult?
    @State private var stationDetail: Station?
    @State private var trains: [StationTrain] = []
    @State private var bigScreenData: [StationScreenItem] = []
    @State private var detailTab = 0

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
        .navigationTitle("车站信息")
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
            Text("搜索车站")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(.primary)
            HStack(spacing: 6) {
                TextField("如：北京南", text: $keyword)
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
                Image(systemName: "building.2")
                    .font(.system(size: 36))
                    .foregroundStyle(.secondary)
                Text("暂无结果")
                    .font(.system(size: 13))
                    .foregroundStyle(.secondary)
                Text("输入站名后点击搜索，如「北京南」")
                    .font(.system(size: 11))
                    .foregroundStyle(.tertiary)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else {
            ScrollView {
                LazyVStack(spacing: 2) {
                    ForEach(results) { item in
                        StationRow(item: item)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(
                                RoundedRectangle(cornerRadius: 6)
                                    .fill(selectedStation?.id == item.id ? Color(.sRGB, red: 17/255, green: 69/255, blue: 152/255).opacity(0.15) : Color.clear)
                            )
                            .onTapGesture {
                                selectedStation = item
                                Task { await loadDetail(for: item) }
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
        if let stationDetail {
            stationDetailContent(station: stationDetail)
        } else if selectedStation != nil {
            ProgressView("正在加载车站信息…").frame(maxWidth: .infinity, maxHeight: .infinity)
        } else {
            EmptyStateView(icon: "building.2", title: "选择左侧车站查看详情")
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    private func stationDetailContent(station: Station) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                stationInfoCard(station: station)
                detailTabSelector
                if detailTab == 0 {
                    trainsList
                } else {
                    bigScreenList
                }
            }
            .padding(20)
        }
    }

    private func stationInfoCard(station: Station) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(station.name ?? "")
                    .font(.system(size: 22, weight: .bold))
                Spacer()
                if let level = station.level {
                    Text(level)
                        .font(.system(size: 12, weight: .semibold))
                        .padding(.horizontal, 8).padding(.vertical, 3)
                        .background(Color(.sRGB, red: 17/255, green: 69/255, blue: 152/255).opacity(0.15), in: Capsule())
                }
            }
            HStack(spacing: 16) {
                InfoChip(label: "电报码", value: station.telecode ?? "--")
                InfoChip(label: "所属局", value: station.bureau ?? "--")
                InfoChip(label: "城市", value: station.city ?? "--")
                InfoChip(label: "省份", value: station.province ?? "--")
            }
            if let lines = station.lines, !lines.isEmpty {
                VStack(alignment: .leading, spacing: 4) {
                    Text("途经线路")
                        .font(.system(size: 11))
                        .foregroundStyle(.secondary)
                    Text(lines.joined(separator: "、"))
                        .font(.system(size: 12))
                }
            }
        }
        .padding(16)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12))
    }

    private var detailTabSelector: some View {
        Picker("", selection: $detailTab) {
            Text("途经车次").tag(0)
            Text("大屏数据").tag(1)
        }
        .pickerStyle(.segmented)
    }

    private var trainsList: some View {
        VStack(alignment: .leading, spacing: 8) {
            if trains.isEmpty {
                Text("暂无途经车次数据")
                    .font(.system(size: 13))
                    .foregroundStyle(.secondary)
            } else {
                ForEach(trains) { t in
                    trainRow(t)
                    Divider().opacity(0.5)
                }
            }
        }
        .padding(16)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12))
    }

    private func trainRow(_ t: StationTrain) -> some View {
        HStack(spacing: 10) {
            Text(t.displayFullNumber)
                .font(.system(size: 13, weight: .semibold))
                .frame(width: 100, alignment: .leading)
            Text(t.type ?? "")
                .font(.system(size: 11))
                .foregroundStyle(.secondary)
                .frame(width: 60)
            Text("到: \(t.arrive ?? "--")")
                .font(.system(size: 12))
                .foregroundStyle(.secondary)
            Text("发: \(t.depart ?? "--")")
                .font(.system(size: 12))
                .foregroundStyle(.secondary)
            Spacer()
            if let stop = t.stopTime, stop > 0 {
                Text("停\(stop)分")
                    .font(.system(size: 11))
                    .foregroundStyle(Color(.sRGB, red: 17/255, green: 69/255, blue: 152/255))
            }
        }
        .padding(.vertical, 4)
    }

    private var bigScreenList: some View {
        VStack(alignment: .leading, spacing: 8) {
            if bigScreenData.isEmpty {
                Text("暂无大屏数据")
                    .font(.system(size: 13))
                    .foregroundStyle(.secondary)
            } else {
                ForEach(bigScreenData) { s in
                    bigScreenRow(s)
                    Divider().opacity(0.5)
                }
            }
        }
        .padding(16)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12))
    }

    private func bigScreenRow(_ s: StationScreenItem) -> some View {
        HStack(spacing: 10) {
            Text(s.trainNum ?? "")
                .font(.system(size: 13, weight: .semibold))
                .frame(width: 80, alignment: .leading)
            Text(s.displayTime)
                .font(.system(size: 12))
                .frame(width: 50)
            Text(s.status)
                .font(.system(size: 11))
                .foregroundStyle(Color(.sRGB, red: 17/255, green: 69/255, blue: 152/255))
                .frame(width: 60)
            Text("\(s.trainStartStation ?? "")→\(s.trainEndStation ?? "")")
                .font(.system(size: 11))
                .foregroundStyle(.secondary)
                .lineLimit(1)
            Spacer()
            Text(s.waitingArea)
                .font(.system(size: 11))
                .foregroundStyle(.secondary)
        }
        .padding(.vertical, 4)
    }

    // MARK: 逻辑
    private func search() async {
        let raw = keyword.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !raw.isEmpty else { return }
        appState.showLoading()
        defer { appState.hideLoading() }
        do {
            // 依次尝试多种关键词写法：接口中的站名通常不带「站」字，
            // 例如输入「上饶站」时接口无法命中，需要回退为「上饶」。
            var found: [StationPreselectResult] = []
            for candidate in searchCandidates(for: raw) {
                found = try await fetchStations(keyword: candidate)
                if !found.isEmpty { break }
            }
            results = found
            selectedStation = nil
            stationDetail = nil
            trains = []
            bigScreenData = []

            if results.isEmpty {
                appState.showError("未找到车站「\(raw)」，可尝试只输入站名（如：北京南）")
                return
            }

            // 自动选中第一条结果并加载详情
            if let first = results.first {
                selectedStation = first
                await loadDetail(for: first)
            }
        } catch {
            appState.showError(error.localizedDescription)
            results = []
        }
    }

    /// 生成搜索关键词候选（依次尝试）
    private func searchCandidates(for raw: String) -> [String] {
        var candidates: [String] = [raw]
        // 去掉结尾的「站」字，如「上饶站」→「上饶」
        if raw.hasSuffix("站") {
            let trimmed = String(raw.dropLast()).trimmingCharacters(in: .whitespacesAndNewlines)
            if !trimmed.isEmpty && !candidates.contains(trimmed) {
                candidates.append(trimmed)
            }
        }
        // 去掉所有「站」字，如「北京南站」
        let withoutAll = raw.replacingOccurrences(of: "站", with: "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        if !withoutAll.isEmpty && !candidates.contains(withoutAll) {
            candidates.append(withoutAll)
        }
        // 去掉常见的城市前缀之外的空格
        let noSpace = raw.replacingOccurrences(of: " ", with: "")
        if !noSpace.isEmpty && !candidates.contains(noSpace) {
            candidates.append(noSpace)
        }
        return candidates
    }

    /// 调用接口 / 离线数据库获取车站列表
    private func fetchStations(keyword: String) async throws -> [StationPreselectResult] {
        if DataSourceManager.shared.mode == .offline {
            return await DataSourceManager.shared.offlineStationPreselect(keyword: keyword)
        }
        return try await OnlineApiService.stationPreselect(keyword: keyword)
    }

    private func loadDetail(for item: StationPreselectResult) async {
        guard let telecode = item.telecode else { return }
        if DataSourceManager.shared.mode == .offline {
            // 离线模式没有车站详情接口，仅提示用户切换在线模式
            appState.showError("离线模式下暂不支持车站详情，请切换到在线模式查看", title: "提示")
            return
        }
        appState.showLoading()
        defer { appState.hideLoading() }
        do {
            let resp = try await OnlineApiService.stationQuery(telecode: telecode)
            stationDetail = resp.data
            trains = resp.trains ?? []
            if resp.data != nil {
                do {
                    let screen = try await OnlineApiService.getBigScreenData(stationTelecode: telecode)
                    bigScreenData = screen.data ?? []
                } catch {
                    bigScreenData = []
                }
            }
        } catch {
            appState.showError(error.localizedDescription)
            stationDetail = nil
        }
    }
}

// MARK: - 车站行
struct StationRow: View {
    let item: StationPreselectResult
    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "building.2.fill")
                .foregroundStyle(Color(.sRGB, red: 17/255, green: 69/255, blue: 152/255))
                .font(.system(size: 14))
            VStack(alignment: .leading, spacing: 2) {
                Text(item.name ?? "")
                    .font(.system(size: 13, weight: .medium))
                Text("\(item.telecode ?? "") · \(item.city ?? "")")
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
            }
            Spacer()
        }
    }
}
