//  MemorialTicketView.swift
//  纪念车票：填写信息后由服务端渲染专属车票（需联网）
//  Copyright © 2026 AZ Studio. All rights reserved.

import SwiftUI
import AppKit

// MARK: - 纪念车票页面

struct MemorialTicketView: View {
    @EnvironmentObject var appState: AppState
    /// 数据源管理器：离线模式下该功能不可用
    @ObservedObject private var dataSource = DataSourceManager.shared

    @State private var fromZh = ""
    @State private var fromEn = ""
    @State private var toZh = ""
    @State private var toEn = ""
    @State private var checkGate = ""
    @State private var train = ""
    @State private var amountText = ""
    @State private var seatClass = "二等座"
    @State private var coach = ""
    @State private var seat = ""
    @State private var berth = "无"
    @State private var ticketNo = ""
    @State private var date = Date()
    @State private var timeText = ""
    @State private var passenger = ""
    @State private var documentId = ""

    /// 服务端生成的车票图片
    @State private var generatedImage: NSImage?
    @State private var generatedData: Data?
    @State private var isGenerating = false
    /// 本地预览与服务器成图之间切换
    @State private var showLocalPreview = false

    private let berthOptions = ["上铺", "中铺", "下铺", "无"]

    private var isOffline: Bool { dataSource.mode == .offline }

    var body: some View {
        VStack(spacing: 0) {
            headerSection
            Divider()
            HStack(spacing: 0) {
                formPane
                    .frame(width: 340)
                    .background(Color(nsColor: .controlBackgroundColor).opacity(0.35))
                Rectangle()
                    .fill(Color(nsColor: .separatorColor).opacity(0.5))
                    .frame(width: 1)
                previewPane
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .navigationTitle("纪念车票")
        .onAppear(perform: fillDefaults)
    }

    // MARK: 顶部说明
    private var headerSection: some View {
        HStack(alignment: .top, spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text("纪念车票")
                    .font(.system(size: 16, weight: .bold))
                Text("填写车次与乘车信息，生成属于自己的铁路纪念车票。")
                    .font(.system(size: 12))
                    .foregroundStyle(.secondary)
            }
            Spacer()
            if isOffline {
                HStack(spacing: 6) {
                    Image(systemName: "wifi.slash")
                        .font(.system(size: 11))
                    Text("离线模式不可用，请切换到在线模式")
                        .font(.system(size: 11))
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(Color.orange.opacity(0.15), in: Capsule())
                .foregroundStyle(.orange)
            }
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 12)
    }

    // MARK: 表单
    private var formPane: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                groupTitle("车次与区间")
                field("出发站（中文）", text: $fromZh, placeholder: "北京南")
                field("出发站（英文）", text: $fromEn, placeholder: "BEIJINGNAN")
                field("到达站（中文）", text: $toZh, placeholder: "上海虹桥")
                field("到达站（英文）", text: $toEn, placeholder: "SHANGHAIHONGQIAO")
                field("车次", text: trainBinding, placeholder: "G1")
                field("检票口", text: $checkGate, placeholder: "A1")

                Divider().opacity(0.4)

                groupTitle("席位与票价")
                field("席别", text: $seatClass, placeholder: "二等座")
                field("车厢", text: $coach, placeholder: "05")
                field("座位", text: $seat, placeholder: "12A")
                HStack(spacing: 8) {
                    Text("铺位")
                        .font(.system(size: 11))
                        .foregroundStyle(.secondary)
                        .frame(width: 70, alignment: .leading)
                    Picker("", selection: $berth) {
                        ForEach(berthOptions, id: \.self) { Text($0).tag($0) }
                    }
                    .labelsHidden()
                    .frame(height: 24)
                }
                field("票价（元）", text: $amountText, placeholder: "553.5")

                Divider().opacity(0.4)

                groupTitle("乘车信息")
                DatePicker("乘车日期", selection: $date, displayedComponents: .date)
                    .datePickerStyle(.field)
                    .font(.system(size: 11))
                    .controlSize(.small)
                field("开车时间", text: $timeText, placeholder: "09:00")
                field("票号", text: $ticketNo, placeholder: "E123456")
                field("乘车人", text: $passenger, placeholder: "张三")
                field("证件号", text: $documentId, placeholder: "1234567890")

                actionButtons
                    .padding(.top, 4)
            }
            .padding(16)
        }
    }

    private func groupTitle(_ title: String) -> some View {
        Text(title)
            .font(.system(size: 12, weight: .bold))
            .foregroundStyle(RailGoTheme.accent)
            .padding(.top, 2)
    }

    private func field(_ label: String, text: Binding<String>, placeholder: String) -> some View {
        HStack(spacing: 8) {
            Text(label)
                .font(.system(size: 11))
                .foregroundStyle(.secondary)
                .frame(width: 92, alignment: .leading)
                .lineLimit(1)
            TextField(placeholder, text: text)
                .textFieldStyle(.roundedBorder)
                .controlSize(.small)
        }
    }

    /// 车次输入自动转大写
    private var trainBinding: Binding<String> {
        Binding(get: { train },
                set: { train = $0.uppercased() })
    }

    private var actionButtons: some View {
        VStack(spacing: 8) {
            Button {
                Task { await generate() }
            } label: {
                HStack {
                    if isGenerating {
                        ProgressView().controlSize(.small)
                    } else {
                        Image(systemName: "wand.and.stars")
                    }
                    Text(isGenerating ? "正在生成…" : "生成纪念车票")
                    Spacer()
                }
                .font(.system(size: 13, weight: .semibold))
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .frame(maxWidth: .infinity)
            }
            .buttonStyle(.plain)
            .foregroundStyle(.white)
            .background(RailGoTheme.accent.opacity(isOffline ? 0.4 : 1),
                        in: RoundedRectangle(cornerRadius: 8))
            .disabled(isOffline || isGenerating)

            HStack(spacing: 8) {
                Button {
                    Task { await generate() }
                } label: {
                    Text("重新生成")
                        .font(.system(size: 12))
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
                .disabled(isOffline || isGenerating)

                Button {
                    saveImage()
                } label: {
                    Text("保存图片")
                        .font(.system(size: 12))
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
                .disabled(generatedData == nil)
            }
        }
    }

    // MARK: 预览区
    private var previewPane: some View {
        ScrollView {
            VStack(spacing: 14) {
                if isOffline {
                    EmptyStateView(icon: "wifi.slash", title: "离线模式下无法生成纪念车票")
                        .padding(.top, 60)
                } else if let generatedImage, !showLocalPreview {
                    VStack(spacing: 10) {
                        Image(nsImage: generatedImage)
                            .resizable()
                            .interpolation(.high)
                            .scaledToFit()
                            .frame(maxWidth: 520)
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                            .overlay(RoundedRectangle(cornerRadius: 12)
                                .stroke(Color(nsColor: .separatorColor).opacity(0.6), lineWidth: 0.8))
                            .shadow(color: .black.opacity(0.12), radius: 10, y: 4)
                        Button {
                            showLocalPreview = true
                        } label: {
                            Label("查看本地预览", systemImage: "eye")
                                .font(.system(size: 11))
                        }
                        .buttonStyle(.plain)
                        .foregroundStyle(RailGoTheme.accent)
                    }
                    .padding(20)
                } else {
                    TicketPreviewCard(
                        fromZh: fromZh, fromEn: fromEn, toZh: toZh, toEn: toEn,
                        train: train, checkGate: checkGate, date: dateText,
                        time: timeText, coach: coach, seat: seat,
                        seatClass: seatClass, berth: berthText,
                        passenger: passenger, documentId: documentId,
                        amount: amountText, ticketNo: ticketNo
                    )
                    .frame(maxWidth: 520)
                    .padding(20)
                    if generatedImage != nil {
                        Button {
                            showLocalPreview = false
                        } label: {
                            Label("查看生成的车票", systemImage: "photo")
                                .font(.system(size: 11))
                        }
                        .buttonStyle(.plain)
                        .foregroundStyle(RailGoTheme.accent)
                    }
                }
            }
            .frame(maxWidth: .infinity)
            .padding(.bottom, 20)
        }
    }

    // MARK: 派生文本
    private var dateText: String {
        let df = DateFormatter()
        df.dateFormat = "yyyy-MM-dd"
        return df.string(from: date)
    }

    private var berthText: String {
        berth == "无" ? "—" : berth
    }

    // MARK: 逻辑
    private func fillDefaults() {
        if train.isEmpty { train = "G1" }
        if seatClass.isEmpty { seatClass = "二等座" }
        if berth.isEmpty { berth = "无" }
        if timeText.isEmpty {
            let df = DateFormatter()
            df.dateFormat = "HH:mm"
            timeText = df.string(from: Date())
        }
        if ticketNo.isEmpty {
            let suffix = Int.random(in: 100000...999999)
            ticketNo = "E\(suffix)"
        }
        if amountText.isEmpty { amountText = "553.5" }
    }

    private func makePayload() -> MemorialTicketPayload {
        var payload = MemorialTicketPayload()
        payload.fromZh = fromZh.trimmingCharacters(in: .whitespaces)
        payload.fromEn = fromEn.trimmingCharacters(in: .whitespaces).uppercased()
        payload.toZh = toZh.trimmingCharacters(in: .whitespaces)
        payload.toEn = toEn.trimmingCharacters(in: .whitespaces).uppercased()
        payload.checkGate = checkGate.trimmingCharacters(in: .whitespaces)
        payload.train = train.trimmingCharacters(in: .whitespaces).uppercased()
        payload.amount = Double(amountText.trimmingCharacters(in: .whitespaces)) ?? 0
        payload.seatClass = seatClass.trimmingCharacters(in: .whitespaces)
        payload.coach = coach.trimmingCharacters(in: .whitespaces)
        payload.seat = seat.trimmingCharacters(in: .whitespaces)
        payload.berth = berth == "无" ? "" : berth
        payload.ticketNo = ticketNo.trimmingCharacters(in: .whitespaces)
        payload.date = dateText
        payload.time = timeText.trimmingCharacters(in: .whitespaces)
        payload.passenger = passenger.trimmingCharacters(in: .whitespaces)
        payload.documentId = documentId.trimmingCharacters(in: .whitespaces)
        return payload
    }

    @MainActor
    private func generate() async {
        guard !isOffline else { return }
        let payload = makePayload()
        if let missing = payload.firstMissingField {
            appState.showError("请填写「\(missing)」后再生成车票")
            return
        }
        isGenerating = true
        appState.showLoading()
        defer {
            isGenerating = false
            appState.hideLoading()
        }
        do {
            let data = try await OnlineApiService.memorialTicket(payload: payload)
            guard let image = NSImage(data: data) else {
                appState.showError("车票图片解析失败")
                return
            }
            generatedData = data
            generatedImage = image
            showLocalPreview = false
        } catch {
            appState.showError(error.localizedDescription)
        }
    }

    private func saveImage() {
        guard let data = generatedData else { return }
        let panel = NSSavePanel()
        panel.allowedContentTypes = [.png]
        panel.canCreateDirectories = true
        panel.nameFieldStringValue = "\(train.isEmpty ? "RailGo" : train)纪念车票.png"
        panel.title = "保存纪念车票"
        guard panel.runModal() == .OK, let url = panel.url else { return }
        do {
            try data.write(to: url, options: .atomic)
        } catch {
            appState.showError("保存失败：\(error.localizedDescription)")
        }
    }
}

// MARK: - 本地预览车票卡片

struct TicketPreviewCard: View {
    let fromZh: String
    let fromEn: String
    let toZh: String
    let toEn: String
    let train: String
    let checkGate: String
    let date: String
    let time: String
    let coach: String
    let seat: String
    let seatClass: String
    let berth: String
    let passenger: String
    let documentId: String
    let amount: String
    let ticketNo: String

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // 顶部：出发站 → 车次 → 到达站
            HStack(alignment: .top, spacing: 10) {
                stationBlock(zh: fromZh, en: fromEn)
                Spacer(minLength: 4)
                VStack(spacing: 4) {
                    Text(train.isEmpty ? "G—" : train)
                        .font(.system(size: 15, weight: .bold))
                        .foregroundStyle(RailGoTheme.accent)
                    Image(systemName: "arrow.right")
                        .font(.system(size: 12))
                        .foregroundStyle(.secondary)
                }
                .frame(width: 62)
                Spacer(minLength: 4)
                stationBlock(zh: toZh, en: toEn)
                    .multilineTextAlignment(.trailing)
                VStack(alignment: .trailing, spacing: 2) {
                    Text("检票：\(checkGate.isEmpty ? "—" : checkGate)")
                        .font(.system(size: 12, weight: .semibold))
                    Text("￥\(amount.isEmpty ? "0.0" : amount) 元")
                        .font(.system(size: 12))
                        .foregroundStyle(.secondary)
                }
                .frame(width: 96, alignment: .trailing)
            }
            .padding(.horizontal, 18)
            .padding(.top, 16)
            .padding(.bottom, 12)

            // 中部：日期 / 时间 / 车厢座位 / 席别 / 铺位
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())],
                      alignment: .leading, spacing: 10) {
                infoPair("日期", date.isEmpty ? "—" : date)
                infoPair("开车时间", time.isEmpty ? "—" : time)
                infoPair("车厢", coach.isEmpty ? "—" : coach)
                infoPair("座位", seat.isEmpty ? "—" : seat)
                infoPair("席别", seatClass.isEmpty ? "—" : seatClass)
                infoPair("铺位", berth.isEmpty ? "—" : berth)
            }
            .padding(.horizontal, 18)
            .padding(.bottom, 14)

            // 撕线
            VStack(spacing: 0) {
                Rectangle()
                    .fill(Color(nsColor: .separatorColor).opacity(0.6))
                    .frame(height: 1)
                    .mask(
                        HStack(spacing: 3) {
                            ForEach(0..<60, id: \.self) { _ in
                                Rectangle().frame(width: 6)
                            }
                        }
                    )
            }
            .padding(.horizontal, 18)

            // 底部：乘车人 / 证件号 / 票号
            HStack(alignment: .bottom) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(passenger.isEmpty ? "乘车人" : passenger)
                        .font(.system(size: 14, weight: .bold))
                    Text(documentId.isEmpty ? "证件号码" : documentId)
                        .font(.system(size: 11))
                        .foregroundStyle(.secondary)
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 3) {
                    Text("￥\(amount.isEmpty ? "0.0" : amount)")
                        .font(.system(size: 17, weight: .heavy))
                        .foregroundStyle(RailGoTheme.accent)
                    Text(ticketNo.isEmpty ? "票号" : ticketNo)
                        .font(.system(size: 11))
                        .foregroundStyle(.secondary)
                }
            }
            .padding(.horizontal, 18)
            .padding(.top, 14)
            .padding(.bottom, 14)

            // 底部条
            Text("RailGo · MEMORIAL TICKET · FOR SOUVENIR ONLY")
                .font(.system(size: 10, weight: .semibold))
                .tracking(2)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 7)
                .background(
                    LinearGradient(colors: [RailGoTheme.accent,
                                            Color(.sRGB, red: 26/255, green: 90/255, blue: 200/255)],
                                   startPoint: .leading, endPoint: .trailing)
                )
                .foregroundStyle(.white.opacity(0.92))
        }
        .background(
            LinearGradient(colors: [Color.white, Color(.sRGB, red: 253/255, green: 240/255, blue: 242/255)],
                           startPoint: .topLeading, endPoint: .bottomTrailing)
        )
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .overlay(RoundedRectangle(cornerRadius: 14)
            .stroke(Color(.sRGB, red: 226/255, green: 232/255, blue: 240/255), lineWidth: 1))
        .shadow(color: .black.opacity(0.12), radius: 12, y: 4)
    }

    private func stationBlock(zh: String, en: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(zh.isEmpty ? "出发站" : zh)
                .font(.system(size: 18, weight: .heavy))
                .lineLimit(1)
                .minimumScaleFactor(0.6)
            Text(en.isEmpty ? "DEPARTURE" : en)
                .font(.system(size: 10))
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func infoPair(_ label: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label)
                .font(.system(size: 10))
                .foregroundStyle(.secondary)
            Text(value)
                .font(.system(size: 13, weight: .semibold))
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
    }
}
