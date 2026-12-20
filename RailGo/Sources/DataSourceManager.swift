//  DataSourceManager.swift
//  数据源管理（在线/离线模式切换，SQLite 本地查询）
//  Copyright © 2026 AZ Studio. All rights reserved.

import Foundation
import Combine
import SQLite3
import AppKit

// MARK: - 数据源模式
enum DataSourceMode: String, CaseIterable, Identifiable {
    case online
    case offline

    var id: String { rawValue }

    var label: String {
        switch self {
        case .online: return "在线模式"
        case .offline: return "离线模式"
        }
    }
}

// MARK: - 数据源管理器
final class DataSourceManager: ObservableObject {
    static let shared = DataSourceManager()

    @Published var mode: DataSourceMode {
        didSet {
            UserDefaults.standard.set(mode.rawValue, forKey: "dataSourceMode")
        }
    }

    @Published var databasePath: String? {
        didSet {
            if let path = databasePath {
                UserDefaults.standard.set(path, forKey: "railgoDatabasePath")
            } else {
                UserDefaults.standard.removeObject(forKey: "railgoDatabasePath")
            }
        }
    }

    /// 当前数据库是否可用
    var isDatabaseAvailable: Bool {
        guard let path = databasePath else { return false }
        return FileManager.default.fileExists(atPath: path)
    }

    private init() {
        let saved = UserDefaults.standard.string(forKey: "dataSourceMode") ?? "online"
        self.mode = DataSourceMode(rawValue: saved) ?? .online
        self.databasePath = UserDefaults.standard.string(forKey: "railgoDatabasePath")
    }

    /// 用户选择本地数据库文件
    func pickDatabaseFile() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.data]
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false
        panel.canChooseFiles = true
        panel.title = "选择 railgo.sqlite 数据库文件"
        panel.nameFieldStringValue = "railgo.sqlite"
        if panel.runModal() == .OK, let url = panel.url {
            let didStartAccessing = url.startAccessingSecurityScopedResource()
            if FileManager.default.fileExists(atPath: url.path) {
                // 更新路径会触发 @Published，界面状态立即刷新
                databasePath = url.path
                if didStartAccessing {
                    // 保持访问权限
                }
            } else {
                databasePath = nil
            }
        }
    }

    /// 清除数据库路径
    func clearDatabaseFile() {
        databasePath = nil
    }

    // MARK: - SQLite 辅助方法
    /// 从 SQLite 列获取字符串
    private static func columnText(_ stmt: OpaquePointer?, _ col: Int32) -> String {
        guard let rawPtr = sqlite3_column_text(stmt, col) else { return "" }
        return String(cString: rawPtr)
    }

    /// 绑定文本参数到 SQLite
    private static func bindText(_ stmt: OpaquePointer?, _ col: Int32, _ text: String) {
        text.withCString { cStr in
            _ = sqlite3_bind_text(stmt, col, cStr, -1, unsafeBitCast(-1, to: sqlite3_destructor_type.self))
        }
    }

    // MARK: - 车次预查询（离线）
    func offlineTrainPreselect(keyword: String) async -> [String] {
        guard let dbPath = databasePath, isDatabaseAvailable else { return [] }
        let kw = keyword.trimmingCharacters(in: .whitespaces).uppercased()
        guard !kw.isEmpty else { return [] }

        var results: [String] = []
        var db: OpaquePointer?

        if sqlite3_open(dbPath, &db) == SQLITE_OK {
            let sql = "SELECT number, numberFull FROM trains WHERE number LIKE ? OR numberFull LIKE ? LIMIT 50;"
            var stmt: OpaquePointer?
            if sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK {
                let pattern = "%\(kw)%"
                Self.bindText(stmt, 1, pattern)
                Self.bindText(stmt, 2, pattern)
                while sqlite3_step(stmt) == SQLITE_ROW {
                    results.append(Self.columnText(stmt, 0))
                }
                sqlite3_finalize(stmt)
            }
            sqlite3_close(db)
        }
        return results
    }

    // MARK: - 车站预查询（离线）
    func offlineStationPreselect(keyword: String) async -> [StationPreselectResult] {
        guard let dbPath = databasePath, isDatabaseAvailable else { return [] }
        let kw = keyword.trimmingCharacters(in: .whitespaces)
        guard !kw.isEmpty else { return [] }

        var results: [StationPreselectResult] = []
        var db: OpaquePointer?

        if sqlite3_open(dbPath, &db) == SQLITE_OK {
            let sql = "SELECT telecode, name, pinyin, pinyinTriple, level, city, province, bureau, lines FROM stations WHERE name LIKE ? OR pinyin LIKE ? LIMIT 30;"
            var stmt: OpaquePointer?
            if sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK {
                let pattern = "%\(kw)%"
                Self.bindText(stmt, 1, pattern)
                Self.bindText(stmt, 2, pattern)
                while sqlite3_step(stmt) == SQLITE_ROW {
                    let telecode = Self.columnText(stmt, 0)
                    let name = Self.columnText(stmt, 1)
                    let pinyin = Self.columnText(stmt, 2)
                    let pinyinTriple = Self.columnText(stmt, 3)
                    let level = Self.columnText(stmt, 4)
                    let city = Self.columnText(stmt, 5)
                    let province = Self.columnText(stmt, 6)
                    let bureau = Self.columnText(stmt, 7)
                    let linesStr = Self.columnText(stmt, 8)
                    let lines = linesStr.isEmpty ? [] : linesStr.components(separatedBy: ",")

                    if !name.isEmpty && !telecode.isEmpty {
                        results.append(StationPreselectResult(
                            name: name,
                            telecode: telecode,
                            pinyin: pinyin,
                            pinyinTriple: pinyinTriple,
                            type: nil,
                            bureau: bureau,
                            belong: nil,
                            city: city,
                            level: level,
                            lines: lines,
                            province: province,
                            tmism: nil,
                            trainList: nil
                        ))
                    }
                }
                sqlite3_finalize(stmt)
            }
            sqlite3_close(db)
        }
        return results
    }

    // MARK: - 车次详情查询（离线）
    func offlineTrainDetail(trainNumber: String) async -> Train? {
        guard let dbPath = databasePath, isDatabaseAvailable else { return nil }
        let trainNo = trainNumber.trimmingCharacters(in: .whitespaces).uppercased()
        guard !trainNo.isEmpty else { return nil }

        var db: OpaquePointer?
        var train: Train?

        if sqlite3_open(dbPath, &db) == SQLITE_OK {
            let sql = "SELECT code, number, numberFull, numberKind, bureau, bureauName, type, diagramType, runner, car, carOwner, diagram, timetable, spend, rundays, route, isFuxing FROM trains WHERE number = ?;"
            var stmt: OpaquePointer?
            if sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK {
                Self.bindText(stmt, 1, trainNo)
                if sqlite3_step(stmt) == SQLITE_ROW {
                    train = buildTrain(from: stmt)
                }
                sqlite3_finalize(stmt)
            }
            sqlite3_close(db)
        }
        return train
    }

    // MARK: - 站到站查询（离线）
    func offlineStationToStation(fromStation: String, toStation: String, date: String) async -> [StationToStationResult] {
        guard let dbPath = databasePath, isDatabaseAvailable else { return [] }
        guard !fromStation.isEmpty && !toStation.isEmpty else { return [] }

        var results: [StationToStationResult] = []
        var db: OpaquePointer?

        if sqlite3_open(dbPath, &db) == SQLITE_OK {
            // 先获取车站电报码
            let fromTC = resolveTelecode(db: db, stationName: fromStation) ?? fromStation
            let toTC = resolveTelecode(db: db, stationName: toStation) ?? toStation

            let sql = "SELECT number, numberKind, bureauName, type, car, spend, timetable FROM trains WHERE timetable LIKE ? AND timetable LIKE ? LIMIT 200;"
            var stmt: OpaquePointer?
            if sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK {
                let fromPattern = "%\"\(fromTC)\"%"
                let toPattern = "%\"\(toTC)\"%"
                Self.bindText(stmt, 1, fromPattern)
                Self.bindText(stmt, 2, toPattern)

                while sqlite3_step(stmt) == SQLITE_ROW {
                    if let row = buildStationToStationRow(from: stmt, fromTC: fromTC, toTC: toTC) {
                        results.append(row)
                    }
                }
                sqlite3_finalize(stmt)
            }
            sqlite3_close(db)
        }
        return results
    }

    // MARK: - 辅助方法
    private func resolveTelecode(db: OpaquePointer?, stationName: String) -> String? {
        let sql = "SELECT telecode FROM stations WHERE name = ? LIMIT 1;"
        var stmt: OpaquePointer?
        guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK else { return nil }
        Self.bindText(stmt, 1, stationName)
        var result: String?
        if sqlite3_step(stmt) == SQLITE_ROW {
            result = Self.columnText(stmt, 0)
        }
        sqlite3_finalize(stmt)
        return result
    }

    private func buildTrain(from stmt: OpaquePointer?) -> Train {
        // 列索引: 0=code, 1=number, 2=numberFull, 3=numberKind, 4=bureau, 5=bureauName,
        //         6=type, 7=diagramType, 8=runner, 9=car, 10=carOwner, 11=diagram,
        //         12=timetable, 13=spend, 14=rundays, 15=route, 16=isFuxing
        let numberFullStr = Self.columnText(stmt, 2)
        let numberKind = Self.columnText(stmt, 3)
        let typeName = Self.columnText(stmt, 6)
        let bureauName = Self.columnText(stmt, 5)
        let runner = Self.columnText(stmt, 8)
        let carOwner = Self.columnText(stmt, 10)
        let car = Self.columnText(stmt, 9)
        let rundaysStr = Self.columnText(stmt, 14)
        let diagramStr = Self.columnText(stmt, 11)
        let timetableStr = Self.columnText(stmt, 12)

        // 解析 timetable JSON
        var timetable: [TimetableItem]? = nil
        if let data = timetableStr.data(using: .utf8) {
            timetable = (try? JSONDecoder().decode([TimetableItem].self, from: data))
        }

        // 解析 diagram JSON
        var diagrams: [TrainDiagram]? = nil
        if let diagramData = diagramStr.data(using: .utf8) {
            diagrams = (try? JSONDecoder().decode([TrainDiagram].self, from: diagramData))
        }

        // 解析 numberFull JSON
        var numberFull: [String]? = nil
        if let data = numberFullStr.data(using: .utf8) {
            numberFull = (try? JSONDecoder().decode([String].self, from: data))
        } else if !numberFullStr.isEmpty {
            numberFull = [numberFullStr]
        }

        // 解析 rundays JSON
        var rundays: [String]? = nil
        if let data = rundaysStr.data(using: .utf8) {
            rundays = (try? JSONDecoder().decode([String].self, from: data))
        } else if !rundaysStr.isEmpty {
            rundays = [rundaysStr]
        }

        return Train(
            numberFull: numberFull,
            numberKind: numberKind,
            type: typeName,
            timetable: timetable,
            bureauName: bureauName,
            runner: runner,
            carOwner: carOwner,
            car: car,
            rundays: rundays,
            diagram: diagrams
        )
    }

    private func buildStationToStationRow(from stmt: OpaquePointer?, fromTC: String, toTC: String) -> StationToStationResult? {
        let number = Self.columnText(stmt, 0)
        let numberKind = Self.columnText(stmt, 1)
        let bureauName = Self.columnText(stmt, 2)
        let typeName = Self.columnText(stmt, 3)
        let car = Self.columnText(stmt, 4)
        let spend = Int(sqlite3_column_int(stmt, 5))
        let timetableStr = Self.columnText(stmt, 6)

        // 解析 timetable JSON 以获取起始站和终到站
        guard let data = timetableStr.data(using: .utf8),
              let timetable = try? JSONDecoder().decode([TimetableItem].self, from: data) else {
            return nil
        }

        guard let fromStation = timetable.first, let toStation = timetable.last else { return nil }

        let fromTime = fromStation.depart ?? "--:--"
        let toTime = toStation.arrive ?? "--:--"

        // 计算时长
        var durationStr = ""
        if let fTime = fromStation.depart, let tTime = toStation.arrive {
            durationStr = computeDurationStr(from: fTime, to: tTime,
                                              dayDiff: (toStation.day ?? 0) - (fromStation.day ?? 0))
        }

        // 生成车次类型和颜色
        let kindColor = Self.kindColor(for: numberKind)
        let kindDisplayName = Self.kindDisplayName(for: numberKind)

        return StationToStationResult(
            trainNumber: number,
            trainNumberKind: numberKind,
            trainNumberKindDisplay: kindDisplayName,
            trainNumberKindColor: kindColor,
            fromStationName: fromStation.station ?? "",
            fromStationTelecode: fromTC,
            fromTime: fromTime,
            toStationName: toStation.station ?? "",
            toStationTelecode: toTC,
            toTime: toTime,
            duration: durationStr,
            spendMinutes: spend,
            typeName: typeName,
            bureauName: bureauName,
            car: car
        )
    }

    private func computeDurationStr(from: String, to: String, dayDiff: Int) -> String {
        let f = DateFormatter()
        f.dateFormat = "HH:mm"
        guard let startT = f.date(from: from), let endT = f.date(from: to) else { return "--:--" }
        var end = endT
        if dayDiff > 0 {
            end = end.addingTimeInterval(TimeInterval(dayDiff * 86400))
        }
        let dur = end.timeIntervalSince(startT)
        let hours = Int(dur) / 3600
        let minutes = (Int(dur) % 3600) / 60
        return String(format: "%d时%02d分", hours, minutes)
    }

    static func kindColor(for kind: String) -> String {
        switch kind.uppercased() {
        case "G": return "#e74c3c"
        case "D": return "#3498db"
        case "C": return "#27ae60"
        case "Z": return "#34495e"
        case "T": return "#9b59b6"
        case "K": return "#7f8c8d"
        default: return "#95a5a6"
        }
    }

    static func kindDisplayName(for kind: String) -> String {
        switch kind.uppercased() {
        case "G": return "高速"
        case "D": return "动车"
        case "C": return "城际"
        case "Z": return "直达"
        case "T": return "特快"
        case "K": return "快速"
        default: return "普通"
        }
    }
}
