//  Models.swift
//  数据模型（镜像 RailGo.Core.Models.QueryDatas）
//  Copyright © 2026 AZ Studio. All rights reserved.

import Foundation

// MARK: - 车次预搜索结果
struct TrainPreselectResult: Identifiable, Codable, Hashable {
    let fullNumber: String

    var id: String { fullNumber }

    var number: String {
        guard !fullNumber.isEmpty else { return "" }
        let parts = fullNumber.split(separator: "/")
        return parts.first.map(String.init) ?? fullNumber
    }

    var prefix: String {
        guard let first = fullNumber.first, first.isLetter else { return "" }
        return String(first)
    }

    var numberPart: String {
        if fullNumber.contains("/") {
            let parts = fullNumber.split(separator: "/")
            if parts.count == 2, parts[0].first?.isLetter == true, parts[1].first?.isLetter == true,
               parts[0].first == parts[1].first {
                let p0 = parts[0].dropFirst()
                let p1 = parts[1].dropFirst()
                return "\(p0)/\(p1)"
            }
        }
        if let first = fullNumber.first, first.isLetter {
            return String(fullNumber.dropFirst())
        }
        return fullNumber
    }

    var prefixColor: String {
        guard !prefix.isEmpty else { return "#000000" }
        switch prefix.uppercased() {
        case "G": return "#DC2626"
        case "D": return "#2563EB"
        case "C": return "#16A34A"
        case "Z": return "#7C3AED"
        case "T": return "#EA580C"
        case "K": return "#854D0E"
        case "S": return "#0891B2"
        case "L": return "#CA8A04"
        default: return "#000000"
        }
    }

    enum CodingKeys: String, CodingKey { case fullNumber }
}

// MARK: - 车次基本信息
struct Train: Codable {
    var numberFull: [String]?
    var numberKind: String?
    var type: String?
    var timetable: [TimetableItem]?
    var bureauName: String?
    /// 新版接口返回的局简称（如：上局）
    var bureauShortName: String?
    var runner: String?
    var carOwner: String?
    var car: String?
    var rundays: [String]?
    var diagram: [TrainDiagram]?

    var number: String? {
        guard let nf = numberFull, !nf.isEmpty else { return nil }
        return nf.joined(separator: "/")
    }

    /// 是否为空数据（接口成功但无该车次）
    var isEmpty: Bool {
        if let nf = numberFull, !nf.isEmpty { return false }
        if let tt = timetable, !tt.isEmpty { return false }
        if let kind = numberKind, !kind.isEmpty { return false }
        return true
    }

    /// 车次号首字母（如 G / D / K），用于 2026 版车次分类
    var kindPrefix: String {
        if let kind = numberKind, !kind.isEmpty { return String(kind.prefix(1)).uppercased() }
        if let n = number, let f = n.first, f.isLetter { return String(f).uppercased() }
        return ""
    }
}

// MARK: - 2026 版铁路列车车次分类
// 依据《2026版全国铁路列车车次编排规定（旅客列车）》
enum TrainClass {
    /// 车次字母 -> 显示徽标
    static func badge(for prefix: String) -> String {
        switch prefix.uppercased() {
        case "G": return "高"
        case "X": return "新"
        case "T": return "特"
        case "K": return "快"
        case "D": return "动"
        case "C": return "城"
        case "S": return "市郊"
        case "Z": return "读英文Z"
        case "N": return "读英文N"
        case "V": return "读英文V"
        case "Y": return "游"
        case "L": return "临时"
        default: return "普通"
        }
    }

    /// 列车类别
    static func category(for prefix: String) -> String {
        switch prefix.uppercased() {
        case "G", "X": return "高速旅客列车"
        case "T", "K": return "动车组列车"
        case "D": return "动集旅客列车"
        case "C": return "城际旅客列车"
        case "S": return "市郊(域)旅客列车"
        case "Z", "N", "V": return "普速旅客列车"
        case "Y": return "普速旅游列车"
        case "L": return "临时旅客列车"
        default: return "旅客列车"
        }
    }

    /// 车型与速度说明
    static func detail(for prefix: String) -> String {
        switch prefix.uppercased() {
        case "G": return "复兴号动车组列车 · 最高350km/h"
        case "X": return "复兴号动车组列车 · 350km/h以上"
        case "T": return "动车组列车 · 最高300km/h"
        case "K": return "动车组列车 · 200~250km/h"
        case "D": return "动力集中动车组列车 · 200km/h及以下"
        case "C": return "城际铁路动车组列车 · 200km/h及以下"
        case "S": return "市域范围内旅客列车 · 160km/h及以下"
        case "Z": return "快速旅客列车 · 最高160km/h"
        case "N": return "快速旅客列车 · 最高140km/h"
        case "V": return "普速旅客列车 · 最高120km/h"
        case "Y": return "普通旅客列车 · 旅游专线"
        case "L": return "临时开行旅客列车"
        default: return "旅客列车"
        }
    }

    /// 徽标颜色
    static func color(for prefix: String) -> String {
        switch prefix.uppercased() {
        case "G": return "#DC2626"
        case "X": return "#E11D48"
        case "D": return "#2563EB"
        case "C": return "#16A34A"
        case "Z": return "#7C3AED"
        case "N": return "#9333EA"
        case "V": return "#4F46E5"
        case "T": return "#EA580C"
        case "K": return "#854D0E"
        case "S": return "#0891B2"
        case "Y": return "#0D9488"
        case "L": return "#CA8A04"
        default: return "#64748B"
        }
    }
}

// MARK: - 时刻表项
struct TimetableItem: Codable, Hashable, Identifiable {
    var station: String?
    var stationTelecode: String?
    var trainCode: String?
    var arrive: String?
    var depart: String?
    var distance: Int?
    var speed: Double?
    var day: Int?
    var stopTime: Int?
    /// 区间运行时间（分钟）
    var runTime: Int?
    var delayInfo: DelayInfo?

    var id: String { (station ?? "") + (stationTelecode ?? "") }

    var delayDisplay: String {
        guard let info = delayInfo else { return "--" }
        if let text = info.statusText, !text.isEmpty {
            if let m = info.delayMinutes, m != 0, text.contains("晚点") || text.contains("早点") {
                return "\(text)\(m)分"
            }
            return text
        }
        guard let m = info.delayMinutes else { return "--" }
        if m == 0 { return "正点" }
        return m > 0 ? "晚点\(m)分钟" : "提前\(-m)分钟"
    }

    var delayColor: String {
        guard let info = delayInfo else { return "#64748B" }
        if let text = info.statusText, !text.isEmpty {
            if text.contains("晚点") { return "#c0392b" }
            if text.contains("早点") { return "#27ae60" }
            if text.contains("未维护") { return "#94a3b8" }
            return "#64748B"
        }
        guard let m = info.delayMinutes else { return "#64748B" }
        if m == 0 { return "#64748B" }
        return m > 0 ? "#c0392b" : "#27ae60"
    }

    var distanceDisplay: String {
        guard let d = distance else { return "--" }
        return "\(d)公里"
    }

    /// 区间运行时间显示
    var runTimeDisplay: String {
        guard let r = runTime, r > 0 else { return "--" }
        return "\(r)分"
    }

    enum CodingKeys: String, CodingKey {
        case station, stationTelecode, trainCode, arrive, depart, distance, speed, day, stopTime, runTime, delayInfo
    }
}

// MARK: - 车次交路信息
struct TrainDiagram: Codable, Identifiable {
    var number: String?
    var from: [String]?
    var to: [String]?

    var id: String { number ?? UUID().uuidString }

    var fromStation: String? { from?.first }
    var fromTime: String? { (from?.count ?? 0) > 1 ? from?[1] : nil }
    var toStation: String? { to?.first }
    var toTime: String? { (to?.count ?? 0) > 1 ? to?[1] : nil }
}

// MARK: - 正晚点信息
struct DelayInfo: Codable, Hashable {
    var stationName: String?
    var stationTelegramCode: String?
    var delayMinutes: Int?
    var status: Int?
    var arrivalTime: String?
    var departureTime: String?
    var stopMinutes: Int?
    var arrivalDate: String?
    /// 新版接口返回的文本状态（正点 / 晚点 / 早点 / 预计正点 / 未维护 …）
    var statusText: String?
}

// MARK: - 车次正晚点（新版 getTrainDelayAll）
struct TrainDelayRecord: Identifiable, Codable, Hashable {
    var stationName: String?
    var stationTelecode: String?
    var planArriveTime: String?
    var planDepartTime: String?
    var delayStatus: String?
    var delayStatusCode: String?
    var delayTime: Int?

    var id: String {
        (stationTelecode ?? stationName ?? "") + "|" + (planArriveTime ?? "")
    }

    /// 转换为通用的晚点信息，供时刻表展示
    func toDelayInfo() -> DelayInfo {
        DelayInfo(stationName: stationName,
                  stationTelegramCode: stationTelecode,
                  delayMinutes: delayTime,
                  status: nil,
                  arrivalTime: planArriveTime,
                  departureTime: planDepartTime,
                  stopMinutes: nil,
                  arrivalDate: nil,
                  statusText: delayStatus)
    }
}

// MARK: - 车次检票口、停台及出站口（新版 getExit）
struct TrainExitInfo: Codable, Hashable {
    var entrance: [String]?
    var platform: String?
    var exit: [String]?

    /// 检票口（多个时用「 / 」连接）
    var entranceText: String {
        let items = (entrance ?? []).filter { !$0.trimmingCharacters(in: .whitespaces).isEmpty }
        return items.isEmpty ? "--" : items.joined(separator: " / ")
    }

    /// 停台
    var platformText: String {
        let p = (platform ?? "").trimmingCharacters(in: .whitespaces)
        return p.isEmpty ? "--" : "\(p)站台"
    }

    /// 出站口
    var exitText: String {
        let items = (exit ?? []).filter { !$0.trimmingCharacters(in: .whitespaces).isEmpty }
        return items.isEmpty ? "--" : items.joined(separator: " / ")
    }

    var isEmpty: Bool {
        entranceText == "--" && platformText == "--" && exitText == "--"
    }
}

// MARK: - 列车车厢图（新版 getCoachPic）
struct CoachPicResponse: Codable {
    var carType: String?
    var carCode: String?
    var coachPicList: [CoachPicture]?
    var coachDetailPicList: [CoachDetailPicture]?
    var trainStyle: String?
    var carInfo: [CoachCarInfo]?
    var carPic: String?

    var isEmpty: Bool {
        (coachPicList?.isEmpty ?? true)
            && (coachDetailPicList?.isEmpty ?? true)
            && (carInfo?.isEmpty ?? true)
    }
}

struct CoachPicture: Identifiable, Codable, Hashable {
    var picOrder: Int?
    var pictureUrl: String?
    var pictureName: String?

    var id: String { "\(picOrder ?? 0)-\(pictureUrl ?? UUID().uuidString)" }
}

struct CoachDetailPicture: Identifiable, Codable, Hashable {
    var picOrder: Int?
    var pictureUrl: String?
    var pictureName: String?

    var id: String { "\(picOrder ?? 0)-\(pictureUrl ?? UUID().uuidString)" }
}

struct CoachCarInfo: Identifiable, Codable, Hashable {
    var pictureValue: String?
    var picOrder: Int?
    var pictureUrl: String?
    var pictureName: String?

    var id: String { "\(picOrder ?? 0)-\(pictureName ?? UUID().uuidString)" }
}

// MARK: - 车站预搜索结果
struct StationPreselectResult: Identifiable, Codable, Hashable {
    var name: String?
    var telecode: String?
    var pinyin: String?
    var pinyinTriple: String?
    var type: [String]?
    var bureau: String?
    var belong: String?
    var city: String?
    var level: String?
    var lines: [String]?
    var province: String?
    var tmism: String?
    var trainList: [String]?

    var id: String { telecode ?? name ?? UUID().uuidString }
}

// MARK: - 车站查询响应
struct StationQueryResponse: Codable {
    var data: Station?
    var trains: [StationTrain]?
}

// MARK: - 车站基本信息
struct Station: Codable, Hashable {
    var name: String?
    var telecode: String?
    var pinyin: String?
    var pinyinTriple: String?
    var type: [String]?
    var bureau: String?
    var belong: String?
    var trainList: [String]?
    var city: String?
    var level: String?
    var province: String?
    var lines: [String]?
    var tmism: String?
}

// MARK: - 途径车次
struct StationTrain: Identifiable, Codable, Hashable {
    var arrive: String?
    var depart: String?
    var fromStation: StationTrainStationInfo?
    var indexStopThere: Int?
    var number: String?
    var numberFull: [String]?
    var numberKind: String?
    var stopTime: Int?
    var toStation: StationTrainStationInfo?
    var type: String?

    var id: String { number ?? UUID().uuidString }

    var displayFullNumber: String {
        if let nf = numberFull, !nf.isEmpty { return nf.joined(separator: "/") }
        return number ?? ""
    }
}

struct StationTrainStationInfo: Codable, Hashable {
    var station: String?
    var stationTelecode: String?
}

// MARK: - 车站大屏数据
struct BigScreenData: Codable {
    var data: [StationScreenItem]?
    var msg: String?
    var success: Bool?
}

struct StationScreenItem: Identifiable, Codable, Hashable {
    var bigScreenPort: [String]?
    var bigScreenStatusCode: String?
    var bigScreenStatus: String?
    var trainNum: String?
    var time: String?
    var timeDelay: Int?
    var trainStartStation: String?
    var trainEndStation: String?

    var id: String { (trainNum ?? "") + (time ?? "") + UUID().uuidString }

    var displayTime: String {
        guard let t = time else { return "" }
        let df = DateFormatter()
        df.dateFormat = "yyyy-MM-dd HH:mm:ss"
        if let d = df.date(from: t) {
            df.dateFormat = "HH:mm"
            return df.string(from: d)
        }
        return t
    }

    var displayWaitingRoom: String { bigScreenPort?.first ?? "" }
    var displayTicketGate: String {
        guard let ports = bigScreenPort, ports.count > 1 else { return "" }
        return ports[1]
    }

    var status: String { bigScreenStatus ?? bigScreenStatusCode ?? "" }
    var waitingArea: String { bigScreenPort?.joined(separator: "/") ?? "" }
}

// MARK: - 动车组运行交路（新版 emu 接口）
struct EmuRunRecord: Identifiable, Codable, Hashable {
    /// 是否联挂
    var coupling: Bool?
    /// 运行日期
    var runDate: String?
    /// 车组号（可多个）
    var trainCode: [String]?
    /// 车次号
    var trainNum: String?

    var id: String {
        (runDate ?? "") + "|" + (trainNum ?? "") + "|" + ((trainCode ?? []).joined(separator: ","))
    }

    var emuNoFull: String? {
        let codes = trainCode ?? []
        if codes.isEmpty { return nil }
        return codes.joined(separator: " / ")
    }

    var emuNoModel: String? {
        guard let first = trainCode?.first, first.count > 4 else { return trainCode?.first }
        return String(first.dropLast(4))
    }

    var emuNoCode: String? {
        guard let first = trainCode?.first, first.count >= 4 else { return trainCode?.first }
        return String(first.suffix(4))
    }
}

// MARK: - 站到站查询
struct TrainRunInfo: Identifiable, Codable, Hashable {
    var bureauName: String?
    var car: String?
    var carOwner: String?
    var dayDiff: Int?
    var fromDepart: String?
    var fromPos: Int?
    var fromStationTelecode: String?
    var number: String?
    var numberFull: [String]?
    var numberKind: String?
    var passTime: String?
    var rundays: [String]?
    var runner: String?
    var timetable: [TimetableItem]?
    var toArrive: String?
    var toPos: Int?
    var toStationTelecode: String?
    var type: String?
    var fromStationNameOverride: String?
    var toStationNameOverride: String?

    var id: String { number ?? UUID().uuidString }

    var fromStationName: String {
        if let override = fromStationNameOverride, !override.isEmpty { return override }
        guard let code = fromStationTelecode, let tt = timetable else { return "" }
        return tt.first(where: { $0.stationTelecode == code })?.station ?? ""
    }

    var toStationName: String {
        if let override = toStationNameOverride, !override.isEmpty { return override }
        guard let code = toStationTelecode, let tt = timetable else { return "" }
        return tt.first(where: { $0.stationTelecode == code })?.station ?? ""
    }

    var toArriveTime: String {
        guard let fd = fromDepart, let pt = passTime else { return "" }
        let df = DateFormatter()
        df.dateFormat = "HH:mm"
        guard let fromTime = df.date(from: fd) else { return "" }
        let regex = try? NSRegularExpression(pattern: #"(\d+)时(\d+)分"#)
        let range = NSRange(pt.startIndex..<pt.endIndex, in: pt)
        guard let match = regex?.firstMatch(in: pt, range: range) else { return "" }
        guard let hRange = Range(match.range(at: 1), in: pt),
              let mRange = Range(match.range(at: 2), in: pt),
              let h = Int(pt[hRange]), let m = Int(pt[mRange]) else { return "" }
        let arrive = fromTime.addingTimeInterval(TimeInterval(h * 3600 + m * 60))
        let cal = Calendar.current
        let dayDiff = cal.dateComponents([.day], from: fromTime, to: arrive).day ?? 0
        df.dateFormat = "HH:mm"
        let timeStr = df.string(from: arrive)
        return dayDiff > 0 ? "\(timeStr)(+\(dayDiff))" : timeStr
    }
}

// MARK: - 通用 API 响应（success / msg / data）
struct TicketApiResponse: Decodable {
    var success: Bool?
    var msg: String?
    var message: String?
    var count: Int?
    var data: [String]?
}

// MARK: - 纪念车票参数
/// 对应服务端纪念车票渲染接口的入参
struct MemorialTicketPayload {
    var fromZh: String = ""
    var fromEn: String = ""
    var toZh: String = ""
    var toEn: String = ""
    var checkGate: String = ""
    var train: String = ""
    var amount: Double = 0
    var seatClass: String = ""
    var coach: String = ""
    var seat: String = ""
    var berth: String = ""
    var ticketNo: String = ""
    var date: String = ""
    var time: String = ""
    var passenger: String = ""
    var documentId: String = ""

    /// 转换为服务端期望的 JSON 结构
    func jsonObject() -> [String: Any] {
        [
            "from": ["zh": fromZh, "en": fromEn],
            "to": ["zh": toZh, "en": toEn],
            "checkGate": checkGate,
            "train": train,
            "amount": amount,
            "seatClass": seatClass,
            "coach": coach,
            "seat": seat,
            "berth": berth,
            "ticketNo": ticketNo,
            "date": date,
            "time": time,
            "passenger": passenger,
            "documentId": documentId
        ]
    }

    /// 必填项校验（服务端要求除 berth 外均为非空字符串 / 有效数字）
    /// 返回第一个缺失项的中文名称，全部填写时返回 nil
    var firstMissingField: String? {
        if fromZh.trimmingCharacters(in: .whitespaces).isEmpty { return "出发站（中文）" }
        if fromEn.trimmingCharacters(in: .whitespaces).isEmpty { return "出发站（英文）" }
        if toZh.trimmingCharacters(in: .whitespaces).isEmpty { return "到达站（中文）" }
        if toEn.trimmingCharacters(in: .whitespaces).isEmpty { return "到达站（英文）" }
        if checkGate.trimmingCharacters(in: .whitespaces).isEmpty { return "检票口" }
        if train.trimmingCharacters(in: .whitespaces).isEmpty { return "车次" }
        if amount <= 0 { return "票价" }
        if seatClass.trimmingCharacters(in: .whitespaces).isEmpty { return "席别" }
        if coach.trimmingCharacters(in: .whitespaces).isEmpty { return "车厢" }
        if seat.trimmingCharacters(in: .whitespaces).isEmpty { return "座位" }
        if ticketNo.trimmingCharacters(in: .whitespaces).isEmpty { return "票号" }
        if date.trimmingCharacters(in: .whitespaces).isEmpty { return "日期" }
        if time.trimmingCharacters(in: .whitespaces).isEmpty { return "开车时间" }
        if passenger.trimmingCharacters(in: .whitespaces).isEmpty { return "乘车人" }
        if documentId.trimmingCharacters(in: .whitespaces).isEmpty { return "证件号" }
        return nil
    }
}

// MARK: - 列车图鉴（CT Photos 车型搜索）
struct CTModelSearchResponse: Codable {
    var success: Bool?
    var keyword: String?
    var total: Int?
    var page: Int?
    var pages: Int?
    var models: [CTModel]?
}

struct CTModel: Identifiable, Codable, Hashable {
    var id: Int?
    var modelCode: String?
    var modelName: String?
    var modelType: String?
    var manufacturer: String?
    var modelDescription: String?
    var totalPhotos: Int?
    var interiorPhotos: Int?
    var exteriorPhotos: Int?
    var referencePhotos: [CTPhoto]?

    enum CodingKeys: String, CodingKey {
        case id
        case modelCode = "model_code"
        case modelName = "model_name"
        case modelType = "model_type"
        case manufacturer
        case modelDescription = "description"
        case totalPhotos = "total_photos"
        case interiorPhotos = "interior_photos"
        case exteriorPhotos = "exterior_photos"
        case referencePhotos = "reference_photos"
    }

    var photos: [CTPhoto] { referencePhotos ?? [] }
    var displayName: String { modelName ?? modelCode ?? "未知车型" }
}

struct CTPhoto: Identifiable, Codable, Hashable {
    var photoId: Int?
    var title: String?
    var thumbnailUrl: String?
    var imageUrl: String?
    var watermarkedUrl: String?
    var author: CTAuthor?
    var trainNumber: String?
    var stationName: String?
    var railwayBureau: String?
    var shootDate: String?
    var category: String?
    var likesCount: Int?
    var viewsCount: Int?
    var shareUrl: String?
    var createdAt: String?

    enum CodingKeys: String, CodingKey {
        case photoId = "photo_id"
        case title
        case thumbnailUrl = "thumbnail_url"
        case imageUrl = "image_url"
        case watermarkedUrl = "watermarked_url"
        case author
        case trainNumber = "train_number"
        case stationName = "station_name"
        case railwayBureau = "railway_bureau"
        case shootDate = "shoot_date"
        case category
        case likesCount = "likes_count"
        case viewsCount = "views_count"
        case shareUrl = "share_url"
        case createdAt = "created_at"
    }

    var id: Int { photoId ?? (title ?? "").utf8.reduce(0) { $0 &+ Int($1) } }

    var bestImageUrl: String? {
        if let u = imageUrl, !u.isEmpty { return u }
        if let u = watermarkedUrl, !u.isEmpty { return u }
        return thumbnailUrl
    }
}

struct CTAuthor: Codable, Hashable {
    var id: Int?
    var nickname: String?
    var avatar: String?
}

// MARK: - 离线站到站查询结果
struct StationToStationResult: Identifiable, Hashable {
    let id = UUID()
    let trainNumber: String
    let trainNumberKind: String
    let trainNumberKindDisplay: String
    let trainNumberKindColor: String
    let fromStationName: String
    let fromStationTelecode: String
    let fromTime: String
    let toStationName: String
    let toStationTelecode: String
    let toTime: String
    let duration: String
    let spendMinutes: Int
    let typeName: String
    let bureauName: String
    let car: String
}
