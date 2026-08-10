//  TrainQueryView.swift
//  车次查询：搜索 + 详情
//  Copyright © 2026 AZ Studio. All rights reserved.

import SwiftUI

struct TrainQueryView: View {
    @EnvironmentObject var appState: AppState
    @State private var keyword = ""
    @State private var results: [TrainPreselectResult] = []
    @State private var selectedTrain: TrainPreselectResult?
    @State private var detail: TrainDetailModel?

    var body: some View {
        VStack(spacing: 0) {
            HSplitView {
                searchPane
                    .frame(minWidth: 260, idealWidth: 300, maxWidth: 380)
                detailPane
                    .frame(minWidth: 320)
            }
        }
        .navigationTitle("车次查询")
        .onAppear {
            if let trainNo = appState.selectedTrainNumber, !trainNo.isEmpty {
                keyword = trainNo
                Task { await search() }
                appState.selectedTrainNumber = nil
            }
        }
        .onChange(of: appState.selectedTrainNumber) { oldValue, newValue in
            if let newValue, !newValue.isEmpty {
                keyword = newValue
                Task { await search() }
                appState.selectedTrainNumber = nil
            }
        }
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
            Text("车次查询")
                .font(.system(size: 18, weight: .bold))
                .foregroundStyle(.white)
            Text("输入车次号或关键字进行搜索")
                .font(.system(size: 12))
                .foregroundStyle(.white.opacity(0.8))
            HStack {
                TextField("如：G1", text: $keyword)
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
                        TrainNumberRow(item: item)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(
                                RoundedRectangle(cornerRadius: 6)
                                    .fill(selectedTrain?.id == item.id ? Color.accentColor.opacity(0.15) : Color.clear)
                            )
                            .onTapGesture {
                                selectedTrain = item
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
        if let detail {
            return AnyView(TrainDetailView(detail: detail).padding(20))
        } else if selectedTrain != nil {
            return AnyView(ProgressView("正在加载车次详情…").frame(maxWidth: .infinity, maxHeight: .infinity))
        } else {
            return AnyView(EmptyStateView(icon: "magnifyingglass", title: "选择左侧车次查看详情")
                .frame(maxWidth: .infinity, maxHeight: .infinity))
        }
    }

    // MARK: 逻辑
    private func search() async {
        guard !keyword.trimmingCharacters(in: .whitespaces).isEmpty else { return }
        appState.showLoading()
        do {
            let strings = try await OnlineApiService.trainPreselect(keyword: keyword)
            results = strings.map { TrainPreselectResult(fullNumber: $0) }
            selectedTrain = nil
            detail = nil

            // Auto-select and load the first matching result
            if let exactMatch = results.first(where: { $0.number == keyword.trimmingCharacters(in: .whitespaces) }) {
                selectedTrain = exactMatch
                await loadDetail(for: exactMatch)
            } else if let first = results.first {
                selectedTrain = first
                await loadDetail(for: first)
            }
        } catch {
            appState.showError(error.localizedDescription)
            results = []
        }
        appState.hideLoading()
    }

    private func loadDetail(for item: TrainPreselectResult) async {
        appState.showLoading()
        let trainNo = item.number
        let date = OnlineApiService.todayString()
        async let trainTask = try? OnlineApiService.trainQuery(trainNumber: trainNo)
        async let emuTask = try? OnlineApiService.emuQuery(keyword: trainNo)
        let train = await trainTask
        let emuInfos = await emuTask ?? []
        guard let train = train else {
            appState.hideLoading()
            appState.showError("未找到该车次信息")
            return
        }

        var model = TrainDetailModel(train: train, emuInfos: emuInfos)
        if let tt = train.timetable, let first = tt.first, let last = tt.last {
            model.beginStation = first.station ?? ""
            model.fromTime = first.depart ?? ""
            model.endStation = last.station ?? ""
            model.arrivalTime = last.arrive ?? ""
            model.alongTime = computeDuration(first: first, last: last)
        }
        model.bureauName = (train.bureauName ?? "") + (train.carOwner ?? "")
        model.trainModel = train.car ?? ""
        model.trainName = train.number ?? ""
        model.crType = train.type ?? " -- "

        // 正晚点查询
        if let first = train.timetable?.first, let beginStation = first.station {
            let delays = (try? await OnlineApiService.trainDelay(date: date, trainNumber: trainNo, stationTelecode: beginStation)) ?? []
            if !delays.isEmpty {
                let dict = Dictionary(uniqueKeysWithValues: delays.compactMap { d -> (String, DelayInfo)? in
                    if let code = d.stationTelegramCode, !code.isEmpty { return (code, d) }
                    if let name = d.stationName, !name.isEmpty { return (name, d) }
                    return nil
                })
                var stations = train.timetable ?? []
                for i in stations.indices {
                    if let code = stations[i].stationTelecode, let d = dict[code] {
                        stations[i].delayInfo = d
                    } else if let stationName = stations[i].station, let d = dict[stationName] {
                        stations[i].delayInfo = d
                    }
                }
                model.viaStations = stations
            }
        }

        detail = model
        appState.hideLoading()
    }

    private func computeDuration(first: TimetableItem, last: TimetableItem) -> String {
        guard let f = first.depart, let l = last.arrive,
              let startT = parseTime(f), let endT = parseTime(l) else { return "" }
        var end = endT
        if let dayDiff = last.day, let firstDay = first.day, dayDiff > firstDay {
            end = end.addingTimeInterval(TimeInterval((dayDiff - firstDay) * 86400))
        }
        let dur = end.timeIntervalSince(startT)
        let hours = Int(dur) / 3600
        let minutes = (Int(dur) % 3600) / 60
        return "约\(hours)时\(minutes)分"
    }

    private func parseTime(_ s: String) -> Date? {
        let f = DateFormatter()
        f.dateFormat = "HH:mm"
        return f.date(from: s)
    }
}

// MARK: - 车次行
struct TrainNumberRow: View {
    let item: TrainPreselectResult
    var body: some View {
        HStack(spacing: 8) {
            Text(item.prefix.isEmpty ? "·" : item.prefix)
                .font(.system(size: 12, weight: .bold))
                .foregroundStyle(.white)
                .frame(width: 22, height: 22)
                .background(Color(hex: item.prefixColor), in: RoundedRectangle(cornerRadius: 5))
            Text(item.fullNumber)
                .font(.system(size: 13, weight: .medium))
            Spacer()
        }
    }
}

// MARK: - 详情模型
struct TrainDetailModel {
    var train: Train
    var emuInfos: [EmuOperation]
    var viaStations: [TimetableItem]
    var routing: [TrainDiagram]
    var beginStation: String = ""
    var fromTime: String = ""
    var endStation: String = ""
    var arrivalTime: String = ""
    var alongTime: String = ""
    var bureauName: String = ""
    var trainModel: String = ""
    var trainName: String = ""
    var crType: String = " -- "

    init(train: Train, emuInfos: [EmuOperation]) {
        self.train = train
        self.emuInfos = emuInfos
        self.viaStations = train.timetable ?? []
        self.routing = train.diagram ?? []
    }

    var crTypeBorderColor: String {
        switch crType {
        case "高速": return "#f09b7d"
        case "动车": return "#718bdc"
        case "新空调快速": return "#a8d9e9"
        default: return "#cccccc"
        }
    }

    var crTypeBackground: String {
        switch crType {
        case "高速": return "#fdefeb"
        case "动车": return "#e9edfa"
        case "新空调快速": return "#e9f5fa"
        default: return "#f5f5f5"
        }
    }
}

// MARK: - 车次详情视图
struct TrainDetailView: View {
    let detail: TrainDetailModel

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                topInfoCard
                if !detail.viaStations.isEmpty {
                    sectionCard(title: "停靠站时刻表") { viaStationsTable }
                }
                if !detail.routing.isEmpty {
                    sectionCard(title: "运行交路") { routingList }
                }
                if !detail.emuInfos.isEmpty {
                    sectionCard(title: "动车组交路") { emuList }
                }
            }
        }
    }

    private var topInfoCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                Text(detail.trainName)
                    .font(.system(size: 22, weight: .bold))
                Text(detail.crType)
                    .font(.system(size: 12, weight: .semibold))
                    .padding(.horizontal, 10).padding(.vertical, 4)
                    .background(Color(hex: detail.crTypeBackground), in: RoundedRectangle(cornerRadius: 6))
                    .overlay(RoundedRectangle(cornerRadius: 6).stroke(Color(hex: detail.crTypeBorderColor), lineWidth: 1))
            }
            HStack(spacing: 16) {
                InfoChip(label: "始发", value: "\(detail.beginStation) \(detail.fromTime)")
                Image(systemName: "arrow.right")
                    .foregroundStyle(.secondary)
                InfoChip(label: "终到", value: "\(detail.endStation) \(detail.arrivalTime)")
                Spacer()
                InfoChip(label: "全程", value: detail.alongTime)
            }
            HStack(spacing: 16) {
                InfoChip(label: "担当局", value: detail.bureauName)
                InfoChip(label: "车型", value: detail.trainModel)
            }
        }
        .padding(16)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12))
    }

    private var viaStationsTable: some View {
        VStack(spacing: 0) {
            viaTableHeader
            Divider()
            ForEach(Array(detail.viaStations.enumerated()), id: \.offset) { idx, s in
                viaTableRow(idx: idx, s: s)
                Divider().opacity(0.5)
            }
        }
    }

    private var viaTableHeader: some View {
        HStack {
            viaCell("站序", width: 50)
            viaCell("站名", width: 120)
            viaCell("到", width: 80)
            viaCell("发", width: 80)
            viaCell("停时", width: 70)
            viaCell("里程", width: 80)
            Text("正晚点").frame(maxWidth: .infinity, alignment: .trailing)
        }
        .font(.system(size: 11, weight: .semibold))
        .foregroundStyle(.secondary)
        .padding(.vertical, 6)
    }

    private func viaCell(_ text: String, width: CGFloat) -> some View {
        Text(text).frame(width: width, alignment: .leading)
    }

    private func viaTableRow(idx: Int, s: TimetableItem) -> some View {
        HStack {
            viaCell("\(idx + 1)", width: 50)
            viaCell(s.station ?? "", width: 120)
            viaCell(s.arrive ?? "--", width: 80)
            viaCell(s.depart ?? "--", width: 80)
            viaCell(s.stopTime.map { "\($0)分" } ?? "--", width: 70)
            viaCell(s.distanceDisplay, width: 80)
            Text(s.delayDisplay)
                .font(.system(size: 11))
                .foregroundStyle(Color(hex: s.delayColor))
                .frame(maxWidth: .infinity, alignment: .trailing)
        }
        .padding(.vertical, 5)
    }

    private var routingList: some View {
        VStack(spacing: 0) {
            ForEach(detail.routing) { d in
                HStack(spacing: 8) {
                    Image(systemName: "train.side.front.car")
                        .foregroundStyle(Color(.sRGB, red: 17/255, green: 69/255, blue: 152/255))
                    Text(d.number ?? "")
                        .font(.system(size: 13, weight: .semibold))
                    Spacer()
                    Text("\(d.fromStation ?? "") \(d.fromTime ?? "")")
                        .font(.system(size: 12))
                        .foregroundStyle(.secondary)
                    Image(systemName: "arrow.right")
                        .foregroundStyle(.secondary)
                    Text("\(d.toStation ?? "") \(d.toTime ?? "")")
                        .font(.system(size: 12))
                        .foregroundStyle(.secondary)
                }
                .padding(.vertical, 6)
                Divider()
            }
        }
    }

    private var emuList: some View {
        VStack(spacing: 0) {
            ForEach(detail.emuInfos) { e in
                HStack {
                    Text(e.emuNoFull ?? e.emu_no ?? "")
                        .font(.system(size: 13, weight: .semibold))
                    Spacer()
                    Text(e.date ?? "")
                        .font(.system(size: 12))
                        .foregroundStyle(.secondary)
                    Text(e.train_no ?? "")
                        .font(.system(size: 12))
                        .foregroundStyle(.secondary)
                }
                .padding(.vertical, 4)
                Divider().opacity(0.5)
            }
        }
    }

    private func sectionCard<Content: View>(title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.system(size: 14, weight: .bold))
            content()
        }
        .padding(16)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12))
    }
}

// MARK: - 信息芯片
struct InfoChip: View {
    let label: String
    let value: String
    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label)
                .font(.system(size: 10))
                .foregroundStyle(.secondary)
            Text(value)
                .font(.system(size: 13, weight: .medium))
        }
    }
}

// MARK: - 空状态视图
struct EmptyStateView: View {
    let icon: String
    let title: String
    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 40))
                .foregroundStyle(.secondary)
            Text(title)
                .font(.system(size: 14))
                .foregroundStyle(.secondary)
        }
    }
}

// MARK: - Color 扩展
extension Color {
    init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let r, g, b: UInt64
        switch hex.count {
        case 3:
            (r, g, b) = ((int >> 8) * 17, (int >> 4 & 0xF) * 17, (int & 0xF) * 17)
        case 6:
            (r, g, b) = (int >> 16, int >> 8 & 0xFF, int & 0xFF)
        default:
            (r, g, b) = (0, 0, 0)
        }
        self.init(
            .sRGB,
            red: Double(r) / 255,
            green: Double(g) / 255,
            blue: Double(b) / 255,
            opacity: 1
        )
    }
}
