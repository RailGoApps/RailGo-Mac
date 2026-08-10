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
    var runner: String?
    var carOwner: String?
    var car: String?
    var rundays: [String]?
    var diagram: [TrainDiagram]?

    var number: String? {
        guard let nf = numberFull, !nf.isEmpty else { return nil }
        return nf.joined(separator: "/")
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
    var delayInfo: DelayInfo?

    var id: String { (station ?? "") + (stationTelecode ?? "") }

    var delayDisplay: String {
        guard let m = delayInfo?.delayMinutes else { return "--" }
        if m == 0 { return "正点" }
        return m > 0 ? "晚点\(m)分钟" : "提前\(-m)分钟"
    }

    var delayColor: String {
        guard let m = delayInfo?.delayMinutes else { return "#000000" }
        if m == 0 { return "#000000" }
        return m > 0 ? "#c0392b" : "#27ae60"
    }

    var distanceDisplay: String {
        guard let d = distance else { return "--" }
        return "\(d)公里"
    }

    enum CodingKeys: String, CodingKey {
        case station, stationTelecode, trainCode, arrive, depart, distance, speed, day, stopTime, delayInfo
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

// MARK: - 动车组运行交路
struct EmuOperation: Identifiable, Codable, Hashable {
    var date: String?
    var train_no: String?
    var emu_no: String?

    var id: String { (emu_no ?? "") + (train_no ?? "") + (date ?? "") }

    var emuNoModel: String? {
        guard let no = emu_no, no.count > 4 else { return emu_no }
        return String(no.dropLast(4))
    }

    var emuNoCode: String? {
        guard let no = emu_no, no.count >= 4 else { return emu_no }
        return String(no.suffix(4))
    }

    var emuNoFull: String? {
        guard let model = emuNoModel, let code = emuNoCode else { return nil }
        return "\(model)-\(code)"
    }
}

// MARK: - 动车组配属信息
struct EmuAssignmentResponse: Codable {
    var code: Int?
    var data: EmuAssignmentPagedData?
    var message: String?
}

struct EmuAssignmentPagedData: Codable {
    var cursor: Int?
    var count: Int?
    var hasMore: Bool?
    var totalCount: Int?
    var data: [EmuAssignment]?
}

struct EmuAssignment: Identifiable, Codable, Hashable {
    var trainModel: String?
    var trainSerialNumber: String?
    var bureau: String?
    var department: String?
    var manufacturer: String?
    var comment: String?

    var id: String { trainSerialNumber ?? UUID().uuidString }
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

    var id: String { number ?? UUID().uuidString }

    var fromStationName: String {
        guard let code = fromStationTelecode, let tt = timetable else { return "" }
        return tt.first(where: { $0.stationTelecode == code })?.station ?? ""
    }

    var toStationName: String {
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

// MARK: - 停台检票口信息
struct PlatformInfo: Codable {
    var status: Bool?
    var data: PlatformData?
    var errorMsg: String?
}

struct PlatformData: Codable {
    var platform: String?
    var wicket: String?
}
