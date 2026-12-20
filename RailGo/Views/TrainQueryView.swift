//  TrainQueryView.swift
//  车次查询：搜索 + 详情（车厢图 / 检票口 / 停台 / 出站口 / 正晚点）
//  Copyright © 2026 AZ Studio. All rights reserved.

import SwiftUI

struct TrainQueryView: View {
    @EnvironmentObject var appState: AppState
    @State private var keyword = ""
    @State private var results: [TrainPreselectResult] = []
    @State private var selectedTrain: TrainPreselectResult?
    @State private var detail: TrainDetailModel?

    /// 各站检票口 / 停台 / 出站口（key = 车站电报码）
    @State private var exitInfos: [String: TrainExitInfo] = [:]
    @State private var exitLoading = false

    /// 车厢图
    @State private var showCoachSheet = false
    @State private var coachData: CoachPicResponse?
    @State private var coachLoading = false

    var body: some View {
        HStack(spacing: 0) {
            // 左侧：搜索面板，固定宽度 280
            searchPane
                .frame(width: 280)
                .background(Color(nsColor: .controlBackgroundColor).opacity(0.4))

            // 中间：分隔线
            Rectangle()
                .fill(Color(nsColor: .separatorColor).opacity(0.5))
                .frame(width: 1)

            // 右侧：详情面板
            detailPane
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .navigationTitle("车次查询")
        .sheet(isPresented: $showCoachSheet) {
            if let coachData {
                CoachPicSheet(trainNumber: selectedTrain?.number ?? keyword, data: coachData)
            } else {
                ProgressView("正在加载车厢图…")
                    .frame(width: 420, height: 260)
            }
        }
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
            Text("搜索车次")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(.primary)
            HStack(spacing: 6) {
                TextField("如：G1", text: $keyword)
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
                        TrainNumberRow(item: item)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(
                                RoundedRectangle(cornerRadius: 6)
                                    .fill(selectedTrain?.id == item.id ? RailGoTheme.accent.opacity(0.15) : Color.clear)
                            )
                            .contentShape(Rectangle())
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

    // MARK: 车厢图按钮（位于车次信息卡片右上角）

    /// 车厢图按钮（在车次详情卡片右上角显示）
    private func coachPicButton(enabled: Bool, loading: Bool) -> some View {
        Button {
            Task { await loadCoachPic() }
        } label: {
            HStack(spacing: 5) {
                Image(systemName: "tram.fill")
                    .font(.system(size: 11, weight: .semibold))
                Text("查看车厢图")
                    .font(.system(size: 12, weight: .semibold))
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(RailGoTheme.accent.opacity(enabled ? 0.14 : 0.06),
                        in: RoundedRectangle(cornerRadius: 7))
            .foregroundStyle(enabled ? RailGoTheme.accent : Color.secondary)
            .overlay(
                RoundedRectangle(cornerRadius: 7)
                    .stroke(RailGoTheme.accent.opacity(enabled ? 0.35 : 0.12), lineWidth: 0.8)
            )
        }
        .buttonStyle(.plain)
        .disabled(!enabled || loading)
        .overlay(alignment: .trailing) {
            if loading {
                ProgressView()
                    .controlSize(.small)
                    .padding(.trailing, 6)
            }
        }
    }

    // MARK: 详情面板（使用 @ViewBuilder 避免 AnyView 包装，提升性能）
    @ViewBuilder
    private var detailPane: some View {
        if let detail {
            TrainDetailView(detail: detail,
                            exitInfos: exitInfos,
                            exitLoading: exitLoading,
                            coachButton: { AnyView(coachPicButton(enabled: selectedTrain != nil, loading: coachLoading)) })
                .padding(20)
        } else if selectedTrain != nil {
            ProgressView("正在加载车次详情…").frame(maxWidth: .infinity, maxHeight: .infinity)
        } else {
            EmptyStateView(icon: "magnifyingglass", title: "选择左侧车次查看详情")
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    // MARK: 逻辑
    private func search() async {
        guard !keyword.trimmingCharacters(in: .whitespaces).isEmpty else { return }
        appState.showLoading()
        do {
            let strings: [String]
            if DataSourceManager.shared.mode == .offline {
                strings = await DataSourceManager.shared.offlineTrainPreselect(keyword: keyword)
            } else {
                strings = try await OnlineApiService.trainPreselect(keyword: keyword)
            }
            results = strings.map { TrainPreselectResult(fullNumber: $0) }
            selectedTrain = nil
            detail = nil
            exitInfos = [:]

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
        exitInfos = [:]
        exitLoading = false

        if DataSourceManager.shared.mode == .offline {
            // 离线模式：仅从 SQLite 查询基本车次信息
            guard let train = await DataSourceManager.shared.offlineTrainDetail(trainNumber: trainNo) else {
                appState.hideLoading()
                appState.showError("离线数据库中未找到该车次信息")
                return
            }

            var model = TrainDetailModel(train: train, emuInfos: [])
            if let tt = train.timetable, let first = tt.first, let last = tt.last {
                model.beginStation = first.station ?? ""
                model.fromTime = first.depart ?? ""
                model.endStation = last.station ?? ""
                model.arrivalTime = last.arrive ?? ""
                model.alongTime = computeDuration(first: first, last: last)
            }
            model.bureauName = train.bureauName ?? ""
            model.trainModel = train.car ?? ""
            model.trainName = train.number ?? ""
            model.crType = TrainClass.badge(for: train.kindPrefix)
            model.classDetail = TrainClass.detail(for: train.kindPrefix)
            detail = model
            appState.hideLoading()
            return
        }

        async let trainTask = try? OnlineApiService.trainQueryResult(trainNumber: trainNo)
        async let emuTask = try? OnlineApiService.emuQuery(keyword: trainNo)
        let trainResult = await trainTask
        let emuInfos = (await emuTask) ?? []
        guard let trainResult = trainResult else {
            appState.hideLoading()
            appState.showError("未找到该车次信息")
            return
        }
        let train = trainResult.train

        var model = TrainDetailModel(train: train, emuInfos: emuInfos)
        if let tt = train.timetable, let first = tt.first, let last = tt.last {
            model.beginStation = first.station ?? ""
            model.fromTime = first.depart ?? ""
            model.endStation = last.station ?? ""
            model.arrivalTime = last.arrive ?? ""
            model.alongTime = computeDuration(first: first, last: last)
        }
        model.bureauName = [train.bureauShortName ?? train.bureauName ?? "", train.carOwner ?? ""]
            .filter { !$0.isEmpty }
            .joined(separator: " · ")
        model.trainModel = train.car ?? ""
        model.trainName = train.number ?? ""
        model.crType = TrainClass.badge(for: train.kindPrefix)
        model.classDetail = TrainClass.detail(for: train.kindPrefix)
        model.classCategory = TrainClass.category(for: train.kindPrefix)

        // 正晚点查询（新版 getTrainDelayAll）
        var stations = train.timetable ?? []
        let delays = (try? await OnlineApiService.trainDelayAll(trainNumber: trainNo, date: trainResult.date)) ?? []
        if !delays.isEmpty {
            let dict = Dictionary(uniqueKeysWithValues: delays.compactMap { d -> (String, DelayInfo)? in
                if let code = d.stationTelecode, !code.isEmpty { return (code, d.toDelayInfo()) }
                if let name = d.stationName, !name.isEmpty { return (name, d.toDelayInfo()) }
                return nil
            })
            for i in stations.indices {
                if let code = stations[i].stationTelecode, let d = dict[code] {
                    stations[i].delayInfo = d
                } else if let stationName = stations[i].station, let d = dict[stationName] {
                    stations[i].delayInfo = d
                }
            }
        }
        model.viaStations = stations

        detail = model
        appState.hideLoading()

        // 检票口 / 停台 / 出站口（后台渐进加载，不阻塞界面）
        exitLoading = true
        await loadExitInfos(trainNumber: trainNo, date: trainResult.date, stations: stations)
        exitLoading = false
    }

    /// 逐站获取检票口、停台及出站口（分批并发，结果渐进刷新）
    private func loadExitInfos(trainNumber: String, date: String, stations: [TimetableItem]) async {
        let chunkSize = 5
        var index = 0
        while index < stations.count {
            let end = min(index + chunkSize, stations.count)
            let chunk = Array(stations[index..<end])
            let batch: [(String, TrainExitInfo?)] = await withTaskGroup(
                of: (String, TrainExitInfo?).self,
                returning: [(String, TrainExitInfo?)].self
            ) { group in
                for s in chunk {
                    group.addTask {
                        guard let code = s.stationTelecode, !code.isEmpty else { return ("", nil) }
                        let info = try? await OnlineApiService.trainExit(
                            trainNumber: trainNumber,
                            stationTelecode: code,
                            date: date
                        )
                        return (code, info)
                    }
                }
                var out: [(String, TrainExitInfo?)] = []
                for await value in group { out.append(value) }
                return out
            }
            await MainActor.run {
                for (code, info) in batch {
                    if let info { exitInfos[code] = info }
                }
            }
            index = end
        }
    }

    /// 加载车厢图
    private func loadCoachPic() async {
        guard let trainNo = selectedTrain?.number, !trainNo.isEmpty else { return }
        coachLoading = true
        coachData = nil
        do {
            let resp = try await OnlineApiService.coachPic(train: trainNo)
            if resp.isEmpty {
                appState.showError("该车次暂未提供车厢图信息")
            } else {
                coachData = resp
                showCoachSheet = true
            }
        } catch {
            appState.showError(error.localizedDescription)
        }
        coachLoading = false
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
    var emuInfos: [EmuRunRecord]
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
    /// 2026 版车次读法徽标
    var crType: String = "--"
    /// 2026 版车次说明
    var classDetail: String = ""
    /// 2026 版车次类别
    var classCategory: String = ""

    init(train: Train, emuInfos: [EmuRunRecord]) {
        self.train = train
        self.emuInfos = emuInfos
        self.viaStations = train.timetable ?? []
        self.routing = train.diagram ?? []
    }

    var classColor: String {
        TrainClass.color(for: train.kindPrefix)
    }
}

// MARK: - 车次详情视图
struct TrainDetailView: View {
    let detail: TrainDetailModel
    let exitInfos: [String: TrainExitInfo]
    let exitLoading: Bool
    /// 车次信息卡片右上角的「查看车厢图」按钮
    var coachButton: (() -> AnyView)?

    @State private var modelPhotos: [CTPhoto] = []
    @State private var photosLoading = false
    @State private var viewerPhoto: CTPhoto?

    private let tableWidth: CGFloat = 900

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                topInfoCard
                if !modelPhotos.isEmpty || photosLoading {
                    modelPhotoCard
                }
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
        .task {
            await loadModelPhotos()
        }
        .sheet(item: $viewerPhoto) { photo in
            PhotoViewerSheet(photo: photo)
        }
    }

    // MARK: 车型图片（列车图鉴接口）
    private func loadModelPhotos() async {
        let modelName = detail.trainModel.trimmingCharacters(in: .whitespaces)
        guard !modelName.isEmpty else { return }
        photosLoading = true
        defer { photosLoading = false }
        // 去掉车型中的附加信息（如 CR400BF-A-5058 -> CR400BF-A）
        let code = modelName.split(separator: "-").prefix(2).joined(separator: "-")
        let query = code.isEmpty ? modelName : code
        guard let resp = try? await OnlineApiService.gallerySearch(keyword: query, page: 1, perPage: 12) else {
            return
        }
        let all = resp.models ?? []
        let exact = all.first { ($0.modelCode ?? "").uppercased() == query.uppercased() }
        let picked = exact ?? all.first(where: { !$0.photos.isEmpty })
        modelPhotos = Array((picked?.photos ?? []).prefix(8))
    }

    @ViewBuilder
    private var modelPhotoCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Image(systemName: "photo.fill")
                    .font(.system(size: 13))
                    .foregroundStyle(RailGoTheme.accent)
                Text("车型图片")
                    .font(.system(size: 14, weight: .bold))
                Text(detail.trainModel)
                    .font(.system(size: 12))
                    .foregroundStyle(.secondary)
                Spacer()
                if photosLoading { ProgressView().controlSize(.small) }
            }
            if modelPhotos.isEmpty && !photosLoading {
                Text("暂无该车型图片")
                    .font(.system(size: 12))
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, minHeight: 60)
            } else {
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 4), spacing: 10) {
                    ForEach(modelPhotos) { photo in
                        ZStack {
                            if let urlStr = photo.thumbnailUrl ?? photo.bestImageUrl, let url = URL(string: urlStr) {
                                AsyncImage(url: url) { phase in
                                    if case .success(let image) = phase {
                                        image.resizable().scaledToFill()
                                    } else {
                                        Color.secondary.opacity(0.1)
                                    }
                                }
                            } else {
                                Color.secondary.opacity(0.1)
                            }
                        }
                        .aspectRatio(4/3, contentMode: .fit)
                        .clipped()
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                        .contentShape(Rectangle())
                        .onTapGesture { viewerPhoto = photo }
                    }
                }
            }
        }
        .padding(16)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12))
    }

    private var topInfoCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                Text(detail.trainName)
                    .font(.system(size: 22, weight: .bold))
                Text(detail.crType)
                    .font(.system(size: 12, weight: .semibold))
                    .padding(.horizontal, 10).padding(.vertical, 4)
                    .background(Color(hex: detail.classColor).opacity(0.14),
                                in: RoundedRectangle(cornerRadius: 6))
                    .foregroundStyle(Color(hex: detail.classColor))
                    .overlay(RoundedRectangle(cornerRadius: 6)
                        .stroke(Color(hex: detail.classColor).opacity(0.5), lineWidth: 1))
                if !detail.classCategory.isEmpty {
                    Text(detail.classCategory)
                        .font(.system(size: 11))
                        .foregroundStyle(.secondary)
                }
                Spacer()
                // 「查看车厢图」按钮置于车次信息卡片右上角的空白处
                if let coachButton {
                    coachButton()
                }
            }
            if !detail.classDetail.isEmpty {
                Text(detail.classDetail)
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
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

    // MARK: 时刻表（可左右滑动查看完整信息，纵向紧凑排布）
    private var viaStationsTable: some View {
        ScrollViewReader { proxy in
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 8) {
                    Image(systemName: "tablecells")
                        .font(.system(size: 12))
                        .foregroundStyle(RailGoTheme.accent)
                    Text("共 \(detail.viaStations.count) 站")
                        .font(.system(size: 11))
                        .foregroundStyle(.secondary)
                    if exitLoading {
                        HStack(spacing: 4) {
                            ProgressView().controlSize(.mini)
                            Text("正在获取检票口信息…")
                                .font(.system(size: 10))
                                .foregroundStyle(.secondary)
                        }
                    }
                    Spacer()
                    Text("可左右滑动查看完整信息")
                        .font(.system(size: 10))
                        .foregroundStyle(.tertiary)
                    scrollButton(icon: "arrow.left") {
                        withAnimation(.easeInOut(duration: 0.2)) {
                            proxy.scrollTo("tableHeader", anchor: .leading)
                        }
                    }
                    scrollButton(icon: "arrow.right") {
                        withAnimation(.easeInOut(duration: 0.2)) {
                            proxy.scrollTo("tableEnd", anchor: .trailing)
                        }
                    }
                }

                // 只做横向滚动：表格高度随内容自适应，避免出现大片留白
                ScrollView(.horizontal, showsIndicators: true) {
                    VStack(spacing: 0) {
                        viaTableHeader
                            .id("tableHeader")
                        Divider()
                        ForEach(Array(detail.viaStations.enumerated()), id: \.offset) { idx, s in
                            viaTableRow(idx: idx, s: s)
                                .id(idx == detail.viaStations.count - 1 ? "tableEnd" : "row\(idx)")
                            Divider().opacity(0.5)
                        }
                    }
                    .frame(width: tableWidth, alignment: .leading)
                    .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }

    private func scrollButton(icon: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.system(size: 11, weight: .bold))
                .frame(width: 22, height: 22)
                .background(.regularMaterial, in: Circle())
        }
        .buttonStyle(.plain)
    }

    private var viaTableHeader: some View {
        HStack(spacing: 0) {
            viaCell("站序", width: 44)
            viaCell("站名", width: 110)
            viaCell("到", width: 56)
            viaCell("发", width: 56)
            viaCell("停时", width: 52)
            viaCell("区间", width: 60)
            viaCell("检票口", width: 168)
            viaCell("停台", width: 56)
            viaCell("出站口", width: 130)
            viaCell("正晚点", width: 110)
        }
        .font(.system(size: 11, weight: .semibold))
        .foregroundStyle(.secondary)
        .padding(.vertical, 6)
        .background(Color(nsColor: .controlBackgroundColor).opacity(0.35))
    }

    /// 表格单元格：宽度固定，内容过长时自动换行，保证每个字都能完整显示
    private func viaCell(_ text: String, width: CGFloat, wraps: Bool = false) -> some View {
        Text(text)
            .font(.system(size: 11))
            .lineLimit(wraps ? nil : 1)
            .multilineTextAlignment(.leading)
            .fixedSize(horizontal: false, vertical: wraps)
            .frame(width: width, alignment: .leading)
    }

    private func viaTableRow(idx: Int, s: TimetableItem) -> some View {
        let exitInfo = s.stationTelecode.flatMap { exitInfos[$0] }
        return HStack(spacing: 0) {
            viaCell("\(idx + 1)", width: 44)
            viaCell(s.station ?? "", width: 110, wraps: true)
            viaCell(s.arrive ?? "--", width: 56)
            viaCell(s.depart ?? "--", width: 56)
            viaCell(s.stopTime.map { "\($0)分" } ?? "--", width: 52)
            viaCell(s.runTimeDisplay, width: 60)
            viaCell(exitInfo?.entranceText ?? "--", width: 168, wraps: true)
            viaCell(exitInfo?.platformText ?? "--", width: 56, wraps: true)
            viaCell(exitInfo?.exitText ?? "--", width: 130, wraps: true)
            Text(s.delayDisplay)
                .font(.system(size: 11))
                .foregroundStyle(Color(hex: s.delayColor))
                .lineLimit(1)
                .frame(width: 110, alignment: .leading)
        }
        .padding(.vertical, 5)
    }

    private var routingList: some View {
        VStack(spacing: 0) {
            ForEach(detail.routing) { d in
                HStack(spacing: 8) {
                    Image(systemName: "train.side.front.car")
                        .foregroundStyle(RailGoTheme.accent)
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
                    Text(e.emuNoFull ?? "--")
                        .font(.system(size: 13, weight: .semibold))
                    Spacer()
                    Text(e.runDate ?? "")
                        .font(.system(size: 12))
                        .foregroundStyle(.secondary)
                    Text(e.trainNum ?? "")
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
                .lineLimit(1)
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
