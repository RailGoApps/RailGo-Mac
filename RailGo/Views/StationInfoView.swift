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
        VStack(spacing: 0) {
            HSplitView {
                searchPane
                    .frame(minWidth: 260, idealWidth: 300, maxWidth: 380)
                detailPane
                    .frame(minWidth: 320)
            }
        }
        .navigationTitle("车站信息")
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
            Text("车站查询")
                .font(.system(size: 18, weight: .bold))
                .foregroundStyle(.white)
            Text("输入车站名、拼音或电报码搜索")
                .font(.system(size: 12))
                .foregroundStyle(.white.opacity(0.8))
            HStack {
                TextField("如：北京南", text: $keyword)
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
                Image(systemName: "building.2")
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
                        StationRow(item: item)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(
                                RoundedRectangle(cornerRadius: 6)
                                    .fill(selectedStation?.id == item.id ? Color.accentColor.opacity(0.15) : Color.clear)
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

    // MARK: 详情面板
    private var detailPane: AnyView {
        if let stationDetail {
            return AnyView(stationDetailContent(station: stationDetail))
        } else if selectedStation != nil {
            return AnyView(ProgressView("正在加载车站信息…").frame(maxWidth: .infinity, maxHeight: .infinity))
        } else {
            return AnyView(EmptyStateView(icon: "building.2", title: "选择左侧车站查看详情")
                .frame(maxWidth: .infinity, maxHeight: .infinity))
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
                .foregroundStyle(.tint)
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
        guard !keyword.trimmingCharacters(in: .whitespaces).isEmpty else { return }
        appState.showLoading()
        do {
            results = try await OnlineApiService.stationPreselect(keyword: keyword)
            selectedStation = nil
            stationDetail = nil
            trains = []
            bigScreenData = []
        } catch {
            appState.showError(error.localizedDescription)
            results = []
        }
        appState.hideLoading()
    }

    private func loadDetail(for item: StationPreselectResult) async {
        guard let telecode = item.telecode else { return }
        appState.showLoading()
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
        appState.hideLoading()
    }
}

// MARK: - 车站行
struct StationRow: View {
    let item: StationPreselectResult
    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "building.2.fill")
                .foregroundStyle(.tint)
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
