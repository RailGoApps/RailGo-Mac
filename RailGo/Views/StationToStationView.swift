//  StationToStationView.swift
//  站到站查询 - 使用车站电报码调用 API
//  Copyright © 2026 AZ Studio. All rights reserved.

import SwiftUI

struct StationToStationView: View {
    @EnvironmentObject var appState: AppState
    @State private var fromStationName = ""
    @State private var fromStationTelecode: String? = nil
    @State private var toStationName = ""
    @State private var toStationTelecode: String? = nil
    @State private var date: Date = Date()
    @State private var results: [TrainRunInfo] = []

    @State private var fromSuggestions: [StationPreselectResult] = []
    @State private var toSuggestions: [StationPreselectResult] = []
    @State private var showFromSuggestions = false
    @State private var showToSuggestions = false

    @State private var searchTaskFrom: DispatchWorkItem?
    @State private var searchTaskTo: DispatchWorkItem?

    /// 未从候选列表中选定的输入框（用于红色高亮提示）
    @State private var invalidField: StationQueryValidator.Field? = nil
    /// 弹窗提示内容
    @State private var validationAlert: StationValidationAlert? = nil

    /// 弹窗提示信息
    private struct StationValidationAlert: Identifiable {
        let id = UUID()
        let title: String
        let message: String
    }

    private var dateStringForAPI: String {
        let df = DateFormatter()
        df.dateFormat = "yyyyMMdd"
        return df.string(from: date)
    }

    var body: some View {
        VStack(spacing: 0) {
            searchBar
            Divider()
            resultsArea
        }
        .navigationTitle("站到站查询")
        .alert(
            validationAlert?.title ?? "提示",
            isPresented: Binding(
                get: { validationAlert != nil },
                set: { if !$0 { validationAlert = nil } }
            ),
            presenting: validationAlert
        ) { _ in
            Button("知道了", role: .cancel) { }
        } message: { alert in
            Text(alert.message)
        }
    }

    private var searchBar: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("站到站车次查询")
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(.primary)
            HStack(spacing: 12) {
                stationField(
                    label: "出发站",
                    text: $fromStationName,
                    telecode: $fromStationTelecode,
                    suggestions: fromSuggestions,
                    showSuggestions: $showFromSuggestions,
                    isInvalid: invalidField == .from,
                    onSearch: { query in
                        invalidField = nil
                        searchStations(query: query, field: .from)
                    },
                    onSelect: { station in
                        fromStationName = station.name ?? ""
                        fromStationTelecode = station.telecode
                        showFromSuggestions = false
                        invalidField = nil
                    }
                )
                Image(systemName: "arrow.right")
                    .foregroundStyle(.secondary)
                stationField(
                    label: "到达站",
                    text: $toStationName,
                    telecode: $toStationTelecode,
                    suggestions: toSuggestions,
                    showSuggestions: $showToSuggestions,
                    isInvalid: invalidField == .to,
                    onSearch: { query in
                        invalidField = nil
                        searchStations(query: query, field: .to)
                    },
                    onSelect: { station in
                        toStationName = station.name ?? ""
                        toStationTelecode = station.telecode
                        showToSuggestions = false
                        invalidField = nil
                    }
                )
                DatePicker("", selection: $date, displayedComponents: .date)
                    .datePickerStyle(.field)
                    .frame(width: 130)
                Button {
                    Task { await search() }
                } label: {
                    Label("查询", systemImage: "magnifyingglass")
                        .font(.system(size: 12, weight: .semibold))
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.small)
                .tint(Color(.sRGB, red: 17/255, green: 69/255, blue: 152/255))
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        // 使用半透明材质，与软件整体配色保持一致（此前使用 controlBackgroundColor 会显得突兀）
        .background(.regularMaterial)
    }

    private func stationField(
        label: String,
        text: Binding<String>,
        telecode: Binding<String?>,
        suggestions: [StationPreselectResult],
        showSuggestions: Binding<Bool>,
        isInvalid: Bool,
        onSearch: @escaping (String) -> Void,
        onSelect: @escaping (StationPreselectResult) -> Void
    ) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label)
                .font(.system(size: 10))
                .foregroundStyle(isInvalid ? Color.red : Color.secondary)
            TextField("如：北京南", text: text)
                .textFieldStyle(.roundedBorder)
                .frame(width: 160)
                .overlay(
                    RoundedRectangle(cornerRadius: 5)
                        .stroke(isInvalid ? Color.red : Color.clear, lineWidth: 1.5)
                )
                .onChange(of: text.wrappedValue) { oldValue, newValue in
                    telecode.wrappedValue = nil
                    if newValue.count >= 1 {
                        showSuggestions.wrappedValue = true
                        onSearch(newValue)
                    } else {
                        showSuggestions.wrappedValue = false
                    }
                }
                .onSubmit {
                    // 回车时若候选列表中存在同名车站，直接选中，避免用户必须精确点击
                    if let match = suggestions.first(where: { ($0.name ?? "") == text.wrappedValue.trimmingCharacters(in: .whitespaces) }) {
                        onSelect(match)
                    } else {
                        showSuggestions.wrappedValue = false
                    }
                }
                .overlay(alignment: .topLeading) {
                    if showSuggestions.wrappedValue && !suggestions.isEmpty {
                        VStack(alignment: .leading, spacing: 0) {
                            ForEach(Array(suggestions.prefix(5).enumerated()), id: \.offset) { _, station in
                                Button(action: {
                                    onSelect(station)
                                }) {
                                    HStack(spacing: 6) {
                                        Text(station.name ?? "")
                                            .font(.system(size: 13))
                                        if let code = station.telecode {
                                            Text(code)
                                                .font(.system(size: 10, weight: .medium))
                                                .foregroundStyle(.secondary)
                                        }
                                        Spacer()
                                        if let city = station.city {
                                            Text(city)
                                                .font(.system(size: 10))
                                                .foregroundStyle(.tertiary)
                                        }
                                    }
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 5)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .contentShape(Rectangle())
                                }
                                .buttonStyle(.plain)
                                if station.id != suggestions.prefix(5).last?.id {
                                    Divider()
                                }
                            }
                            Text("↑ 点击候选车站后生效")
                                .font(.system(size: 10))
                                .foregroundStyle(.secondary)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                        }
                        .background(Color(nsColor: .windowBackgroundColor))
                        .clipShape(RoundedRectangle(cornerRadius: 6))
                        .shadow(color: .black.opacity(0.15), radius: 4, x: 0, y: 2)
                        .offset(y: 22)
                        .frame(width: 220)
                        .zIndex(10)
                        .transition(.opacity.combined(with: .scale(scale: 0.95, anchor: .topLeading)))
                    }
                }
        }
    }

    @ViewBuilder
    private var resultsArea: some View {
        if results.isEmpty {
            EmptyStateView(icon: "arrow.left.arrow.right", title: "输入出发站和到达站进行查询")
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else {
            resultsList
        }
    }

    private var resultsList: some View {
        ScrollView {
            VStack(spacing: 8) {
                ForEach(results) { info in
                    trainRunRow(info)
                }
            }
            .padding(16)
        }
    }

    private func trainRunRow(_ info: TrainRunInfo) -> some View {
        VStack(spacing: 8) {
            HStack(spacing: 12) {
                Text(info.number ?? "")
                    .font(.system(size: 16, weight: .bold))
                Text(info.type ?? "")
                    .font(.system(size: 11, weight: .semibold))
                    .padding(.horizontal, 6).padding(.vertical, 2)
                    .background(Color(.sRGB, red: 17/255, green: 69/255, blue: 152/255).opacity(0.15), in: Capsule())
                    .foregroundStyle(Color(.sRGB, red: 17/255, green: 69/255, blue: 152/255))
                Spacer()
                Text(info.bureauName ?? "")
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
            }
            HStack(spacing: 0) {
                stationInfo(name: info.fromStationName.isEmpty ? (info.fromStationTelecode ?? "") : info.fromStationName,
                           time: info.fromDepart ?? "--", alignment: .leading)
                Spacer()
                VStack(spacing: 4) {
                    Image(systemName: "arrow.right")
                        .font(.system(size: 14))
                        .foregroundStyle(.secondary)
                    Text(info.passTime ?? "")
                        .font(.system(size: 11))
                        .foregroundStyle(.secondary)
                }
                Spacer()
                stationInfo(name: info.toStationName.isEmpty ? (info.toStationTelecode ?? "") : info.toStationName,
                           time: info.toArrive ?? "--", alignment: .trailing)
            }
        }
        .padding(14)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 10))
        .overlay(RoundedRectangle(cornerRadius: 10).stroke(Color(.sRGB, red: 17/255, green: 69/255, blue: 152/255).opacity(0.3), lineWidth: 0.5))
        .onTapGesture(count: 2) {
            if let number = info.number {
                appState.navigateToTrainDetail(trainNumber: number)
            }
        }
        .onHover { isHovering in
            if isHovering {
                NSCursor.pointingHand.push()
            } else {
                NSCursor.pop()
            }
        }
    }

    private func stationInfo(name: String, time: String, alignment: Alignment) -> some View {
        VStack(alignment: alignment == .leading ? .leading : .trailing, spacing: 2) {
            Text(name)
                .font(.system(size: 14, weight: .semibold))
            Text(time)
                .font(.system(size: 16, weight: .medium))
        }
        .frame(maxWidth: .infinity, alignment: alignment)
    }

    // MARK: - 搜索逻辑

    private func searchStations(query: String, field: StationQueryValidator.Field) {
        let workItem = DispatchWorkItem {
            Task {
                do {
                    let stations: [StationPreselectResult]
                    if DataSourceManager.shared.mode == .offline {
                        stations = await DataSourceManager.shared.offlineStationPreselect(keyword: query)
                    } else {
                        stations = try await OnlineApiService.stationPreselect(keyword: query)
                    }
                    await MainActor.run {
                        if field == .from {
                            fromSuggestions = stations
                            if !stations.isEmpty { showFromSuggestions = true }
                        } else {
                            toSuggestions = stations
                            if !stations.isEmpty { showToSuggestions = true }
                        }
                    }
                } catch {
                    // silently ignore autocomplete errors
                }
            }
        }

        if field == .from {
            searchTaskFrom?.cancel()
            searchTaskFrom = workItem
        } else {
            searchTaskTo?.cancel()
            searchTaskTo = workItem
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3, execute: workItem)
    }

    /// 弹出提示弹窗
    private func presentAlert(title: String, message: String) {
        validationAlert = StationValidationAlert(title: title, message: message)
    }

    private func search() async {
        let fromName = fromStationName.trimmingCharacters(in: .whitespaces)
        let toName = toStationName.trimmingCharacters(in: .whitespaces)

        // 1. 输入校验：未填写 / 未从候选列表中选中车站，都不允许发起查询
        if let issue = StationQueryValidator.issue(
            fromName: fromStationName,
            fromTelecode: fromStationTelecode,
            toName: toStationName,
            toTelecode: toStationTelecode
        ) {
            invalidField = issue.field
            switch issue.field {
            case .from: showFromSuggestions = true
            case .to: showToSuggestions = true
            }
            presentAlert(title: issue.title, message: issue.message)
            return
        }

        invalidField = nil

        // 2. 取车站电报码（从候选列表选中的优先，其次是直接输入的电报码）
        guard let fromCode = StationQueryValidator.telecode(text: fromName, selected: fromStationTelecode) else {
            appState.showError("找不到出发站：\(fromName)")
            return
        }
        guard let toCode = StationQueryValidator.telecode(text: toName, selected: toStationTelecode) else {
            appState.showError("找不到到达站：\(toName)")
            return
        }

        appState.showLoading()
        if DataSourceManager.shared.mode == .offline {
            // 离线模式：使用 SQLite 查询
            let dateStr = dateStringForAPI
            let offlineResults = await DataSourceManager.shared.offlineStationToStation(
                fromStation: fromName, toStation: toName, date: dateStr)
            // 将离线结果转换为 TrainRunInfo
            results = offlineResults.map { r in
                TrainRunInfo(
                    bureauName: r.bureauName,
                    car: r.car,
                    carOwner: "",
                    dayDiff: nil,
                    fromDepart: r.fromTime,
                    fromPos: 0,
                    fromStationTelecode: r.fromStationTelecode,
                    number: r.trainNumber,
                    numberFull: [r.trainNumber],
                    numberKind: r.trainNumberKind,
                    passTime: r.duration,
                    rundays: nil,
                    runner: "",
                    timetable: nil,
                    toArrive: r.toTime,
                    toPos: 0,
                    toStationTelecode: r.toStationTelecode,
                    type: r.typeName,
                    fromStationNameOverride: r.fromStationName,
                    toStationNameOverride: r.toStationName
                )
            }
            if results.isEmpty {
                appState.showError("离线数据库中未找到相关车次")
            }
            appState.hideLoading()
        } else {
            do {
                results = try await OnlineApiService.stationToStationQuery(from: fromCode, to: toCode, date: dateStringForAPI, city: false)
                if results.isEmpty {
                    appState.showError("未找到该车次信息")
                }
            } catch {
                appState.showError(error.localizedDescription)
                results = []
            }
            appState.hideLoading()
        }
    }
}
