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
    }

    private var searchBar: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("站到站车次查询")
                .font(.system(size: 18, weight: .bold))
                .foregroundStyle(.white)
            HStack(spacing: 12) {
                stationField(
                    label: "出发站",
                    text: $fromStationName,
                    telecode: $fromStationTelecode,
                    suggestions: fromSuggestions,
                    showSuggestions: $showFromSuggestions,
                    onSearch: { query in searchStations(query: query, field: .from) },
                    onSelect: { station in
                        fromStationName = station.name ?? ""
                        fromStationTelecode = station.telecode
                        showFromSuggestions = false
                    }
                )
                Image(systemName: "arrow.right")
                    .foregroundStyle(.white.opacity(0.8))
                stationField(
                    label: "到达站",
                    text: $toStationName,
                    telecode: $toStationTelecode,
                    suggestions: toSuggestions,
                    showSuggestions: $showToSuggestions,
                    onSearch: { query in searchStations(query: query, field: .to) },
                    onSelect: { station in
                        toStationName = station.name ?? ""
                        toStationTelecode = station.telecode
                        showToSuggestions = false
                    }
                )
                DatePicker("", selection: $date, displayedComponents: .date)
                    .datePickerStyle(.field)
                    .frame(width: 130)
                Button {
                    Task { await search() }
                } label: {
                    Label("查询", systemImage: "magnifyingglass")
                }
                .buttonStyle(.borderedProminent)
                .tint(.white)
            }
        }
        .padding(16)
        .background(Color(.sRGB, red: 17/255, green: 69/255, blue: 152/255))
    }

    private func stationField(
        label: String,
        text: Binding<String>,
        telecode: Binding<String?>,
        suggestions: [StationPreselectResult],
        showSuggestions: Binding<Bool>,
        onSearch: @escaping (String) -> Void,
        onSelect: @escaping (StationPreselectResult) -> Void
    ) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label)
                .font(.system(size: 10))
                .foregroundStyle(.white.opacity(0.85))
            TextField("如：北京南", text: text)
                .textFieldStyle(.roundedBorder)
                .frame(width: 160)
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
                    showSuggestions.wrappedValue = false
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

    private enum StationField { case from, to }

    private func searchStations(query: String, field: StationField) {
        let workItem = DispatchWorkItem {
            Task {
                do {
                    let stations = try await OnlineApiService.stationPreselect(keyword: query)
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

    private func resolveTelecode(for stationName: String) async -> String? {
        let trimmed = stationName.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else { return nil }
        if trimmed == trimmed.uppercased() && trimmed.count >= 3 {
            return trimmed
        }
        do {
            let stations = try await OnlineApiService.stationPreselect(keyword: trimmed)
            if let match = stations.first(where: { $0.name == trimmed }) {
                return match.telecode
            }
            if let match = stations.first(where: { ($0.name ?? "").contains(trimmed) }) {
                return match.telecode
            }
            return stations.first?.telecode
        } catch {
            return nil
        }
    }

    private func search() async {
        let fromName = fromStationName.trimmingCharacters(in: .whitespaces)
        let toName = toStationName.trimmingCharacters(in: .whitespaces)
        guard !fromName.isEmpty, !toName.isEmpty else {
            appState.showError("请输入出发站和到达站")
            return
        }

        var fromCode = fromStationTelecode
        var toCode = toStationTelecode

        if fromCode == nil {
            fromCode = await resolveTelecode(for: fromName)
        }
        if toCode == nil {
            toCode = await resolveTelecode(for: toName)
        }

        guard let fromCode = fromCode else {
            appState.showError("找不到出发站：\(fromName)")
            return
        }
        guard let toCode = toCode else {
            appState.showError("找不到到达站：\(toName)")
            return
        }

        appState.showLoading()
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
