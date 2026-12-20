//  ApiService.swift
//  API 服务层（依据根目录《新版API接口.txt》与《列车图鉴API.txt》重构）
//  Copyright © 2026 AZ Studio. All rights reserved.

import Foundation

// MARK: - 默认 API URL
enum DefaultApiUrls {
    // ===== 新版接口（新版API接口.txt）=====
    /// 车次主数据
    static let trainMain = "https://rg-api.zenglingkun.cn/api/v2/getTrainMain"
    /// 车次检票口、停台及出站口
    static let trainExit = "https://rg-api.zenglingkun.cn/api/v2/getExit"
    /// 车次正晚点
    static let trainDelayAll = "https://rg-api.zenglingkun.cn/api/v2/getTrainDelayAll"
    /// 列车车厢图
    static let coachPic = "https://rg-api.zenglingkun.cn/api/v2/getCoachPic"
    /// 动车组交路信息查询
    static let emuQuery = "https://emu.railgo.zenglingkun.cn/api/query"

    /// 纪念车票（服务端渲染 PNG）
    static let memorialTicket = "https://next.railgo.zenglingkun.cn/api/v2/ticket"

    // ===== 鸣谢名单相关接口 =====
    /// 动车组图片贡献者 QQ 号列表
    static let picgiveUsers = "https://tp.railgo.zenglingkun.cn/api/user"
    /// 赞助平台赞助者名单
    static let sponsorUsers = "https://zz.railgo.dev/api/sponsors"
    /// 反馈平台用户名单
    static let feedbackUsers = "https://feedback.railgo.dev/api/get_users"

    // ===== 列车图鉴（列车图鉴API.txt）=====
    /// 车型搜索
    static let gallerySearch = "https://train.idcmoss.cn/api/model_search.php"

    // ===== 新版文档未提供替代接口、继续沿用的辅助接口 =====
    static let trainPreselect = "https://data.railgo.zenglingkun.cn/api/train/preselect"
    static let stationToStationQuery = "https://data.railgo.zenglingkun.cn/api/train/sts_query"
    static let stationPreselect = "https://data.railgo.zenglingkun.cn/api/station/preselect"
    static let stationQuery = "https://data.railgo.zenglingkun.cn/api/station/query"
    static let bigScreen = "https://rg-api.zenglingkun.cn/api/v2/getStationBigScreen"
    static let bannerImages = "https://api.state.railgo.zenglingkun.cn/pic"
}

// MARK: - 通用响应包装
// 后端有三种返回格式：
//   1) 直接返回对象/数组
//   2) V2 包装: { "success": true, "msg": "...", "data": ... }
//   3) Generic 包装: { "code": 0, "data": ..., "message": "..." }

struct V2ApiResponse<T: Decodable>: Decodable {
    let data: T?
    let msg: String?
    let success: Bool?
}

struct GenericDataResponse<T: Decodable>: Decodable {
    let code: Int?
    let data: T?
    let message: String?
}

/// 携带查询日期的车次主数据结果
struct TrainQueryResult {
    let train: Train
    /// 实际命中数据的查询日期（yyyyMMdd）
    let date: String
}

// MARK: - API 服务
enum OnlineApiService {
    private static let session: URLSession = {
        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = 15
        config.timeoutIntervalForResource = 30
        config.waitsForConnectivity = true
        config.httpMaximumConnectionsPerHost = 8
        return URLSession(configuration: config)
    }()

    private static let decoder: JSONDecoder = {
        let d = JSONDecoder()
        d.dateDecodingStrategy = .iso8601
        return d
    }()

    // MARK: 通用 GET 请求
    private static func getAsync(_ urlString: String) async throws -> Data {
        guard let url = URL(string: urlString) else {
            throw URLError(.badURL)
        }
        let (data, response) = try await session.data(from: url)
        guard let http = response as? HTTPURLResponse else {
            throw URLError(.badServerResponse)
        }
        guard (200...299).contains(http.statusCode) else {
            throw URLError(URLError.Code(rawValue: http.statusCode))
        }
        return data
    }

    /// 构造带查询参数的 URL
    private static func makeURL(_ base: String, _ params: [String: String]) -> String {
        var comps = URLComponents(string: base)
        var items = comps?.queryItems ?? []
        for (k, v) in params where !v.isEmpty {
            items.append(URLQueryItem(name: k, value: v))
        }
        comps?.queryItems = items
        return comps?.string ?? base
    }

    // MARK: 解析器
    private static func decode<T: Decodable>(_ type: T.Type, from data: Data) -> T? {
        try? decoder.decode(type, from: data)
    }

    /// 依次尝试 直接/V2/Generic 三种解析方式
    private static func resolve<T: Decodable>(_ type: T.Type, from data: Data) -> T? {
        if let direct = decode(type, from: data) { return direct }
        if let v2 = decode(V2ApiResponse<T>.self, from: data), let d = v2.data { return d }
        if let generic = decode(GenericDataResponse<T>.self, from: data), let d = generic.data { return d }
        return nil
    }

    /// 解析 V2 包装：返回 data，失败时抛出带后端提示的错误
    private static func resolveV2<T: Decodable>(_ type: T.Type, from data: Data) throws -> T {
        if let v2 = decode(V2ApiResponse<T>.self, from: data) {
            if let d = v2.data { return d }
            let msg = v2.msg ?? "接口未返回数据"
            throw NSError(domain: "RailGoAPI", code: -1,
                          userInfo: [NSLocalizedDescriptionKey: msg])
        }
        if let generic = decode(GenericDataResponse<T>.self, from: data) {
            if let d = generic.data { return d }
            let msg = generic.message ?? "接口未返回数据"
            throw NSError(domain: "RailGoAPI", code: -1,
                          userInfo: [NSLocalizedDescriptionKey: msg])
        }
        if let direct = decode(type, from: data) { return direct }
        throw URLError(.cannotParseResponse)
    }

    // MARK: - 车次主数据（新版）

    /// 车次主数据: /api/v2/getTrainMain?trainNum=&date=
    /// date 为车首站发车日期（yyyyMMdd）。
    static func trainQuery(trainNumber: String, date: String? = nil) async throws -> Train {
        try await trainQueryResult(trainNumber: trainNumber, date: date).train
    }

    /// 车次主数据（带命中日期），当天无数据时自动向前/向后回退一天。
    static func trainQueryResult(trainNumber: String, date: String? = nil) async throws -> TrainQueryResult {
        let tn = trainNumber.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        guard !tn.isEmpty else { throw URLError(.badURL) }

        let base = date ?? todayCompactString()
        var candidates: [String] = [base]
        if date == nil {
            candidates.append(shiftDay(base, by: -1))
            candidates.append(shiftDay(base, by: 1))
        }

        var lastError: Error?
        for d in candidates {
            do {
                let url = makeURL(DefaultApiUrls.trainMain, ["trainNum": tn, "date": d])
                let data = try await getAsync(url)
                if let v2 = decode(V2ApiResponse<Train>.self, from: data) {
                    if v2.success == false {
                        lastError = NSError(domain: "RailGoAPI", code: -1,
                                            userInfo: [NSLocalizedDescriptionKey: v2.msg ?? "查询失败"])
                        continue
                    }
                    if let train = v2.data, !train.isEmpty {
                        return TrainQueryResult(train: train, date: d)
                    }
                    continue
                }
                if let train = decode(Train.self, from: data), !train.isEmpty {
                    return TrainQueryResult(train: train, date: d)
                }
            } catch {
                lastError = error
            }
        }
        if let lastError { throw lastError }
        throw NSError(domain: "RailGoAPI", code: -1,
                      userInfo: [NSLocalizedDescriptionKey: "未查询到该车次信息"])
    }

    // MARK: - 车次检票口、停台及出站口（新版）

    /// /api/v2/getExit?trainNum=&stationTelecode=&date=&kind=
    static func trainExit(trainNumber: String, stationTelecode: String,
                          date: String, kind: String = "departure") async throws -> TrainExitInfo {
        let url = makeURL(DefaultApiUrls.trainExit, [
            "trainNum": trainNumber,
            "stationTelecode": stationTelecode,
            "date": date,
            "kind": kind
        ])
        let data = try await getAsync(url)
        return try resolveV2(TrainExitInfo.self, from: data)
    }

    // MARK: - 车次正晚点（新版）

    /// /api/v2/getTrainDelayAll?trainNum=&date=
    static func trainDelayAll(trainNumber: String, date: String) async throws -> [TrainDelayRecord] {
        let url = makeURL(DefaultApiUrls.trainDelayAll, ["trainNum": trainNumber, "date": date])
        let data = try await getAsync(url)
        if let list = resolve([TrainDelayRecord].self, from: data) { return list }
        return []
    }

    // MARK: - 列车车厢图（新版）

    /// /api/v2/getCoachPic?train=
    static func coachPic(train: String) async throws -> CoachPicResponse {
        let url = makeURL(DefaultApiUrls.coachPic, ["train": train])
        let data = try await getAsync(url)
        return try resolveV2(CoachPicResponse.self, from: data)
    }

    // MARK: - 车次预搜索

    /// 车次预搜索: /api/train/preselect?keyword=xxx
    static func trainPreselect(keyword: String) async throws -> [String] {
        let encoded = keyword.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? keyword
        let url = "\(DefaultApiUrls.trainPreselect)?keyword=\(encoded)"
        let data = try await getAsync(url)
        if let list = resolve([String].self, from: data) { return list }
        throw URLError(.cannotParseResponse)
    }

    // MARK: - 站到站查询接口

    /// 站到站查询: /api/train/sts_query?from=&to=&date=&city=
    static func stationToStationQuery(from: String, to: String, date: String, city: Bool) async throws -> [TrainRunInfo] {
        let f = from.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? from
        let t = to.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? to
        let cityStr = city ? "true" : "false"
        let url = "\(DefaultApiUrls.stationToStationQuery)?from=\(f)&to=\(t)&date=\(date)&city=\(cityStr)"
        let data = try await getAsync(url)
        if let list = resolve([TrainRunInfo].self, from: data) { return list }
        throw URLError(.cannotParseResponse)
    }

    // MARK: - 车站查询接口

    /// 车站预搜索: /api/station/preselect?keyword=xxx
    static func stationPreselect(keyword: String) async throws -> [StationPreselectResult] {
        let encoded = keyword.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? keyword
        let url = "\(DefaultApiUrls.stationPreselect)?keyword=\(encoded)"
        let data = try await getAsync(url)
        if let list = resolve([StationPreselectResult].self, from: data) { return list }
        throw URLError(.cannotParseResponse)
    }

    /// 车站详情查询: /api/station/query?telecode=xxx
    static func stationQuery(telecode: String) async throws -> StationQueryResponse {
        let url = "\(DefaultApiUrls.stationQuery)?telecode=\(telecode)"
        let data = try await getAsync(url)
        // 尝试解析成 StationQueryResponse (data + trains)
        if let resp = decode(StationQueryResponse.self, from: data), resp.data != nil || resp.trains != nil {
            return resp
        }
        // V2 包装 StationQueryResponse
        if let v2 = decode(V2ApiResponse<StationQueryResponse>.self, from: data), let resp = v2.data {
            return resp
        }
        // Generic 包装 StationQueryResponse
        if let generic = decode(GenericDataResponse<StationQueryResponse>.self, from: data), let resp = generic.data {
            return resp
        }
        // 直接返回 Station
        if let station = decode(Station.self, from: data) {
            return StationQueryResponse(data: station, trains: [])
        }
        // V2 包装 Station
        if let v2 = decode(V2ApiResponse<Station>.self, from: data), let station = v2.data {
            return StationQueryResponse(data: station, trains: [])
        }
        throw URLError(.cannotParseResponse)
    }

    /// 车站大屏数据: V2 API: /api/v2/getStationBigScreen?stationTelecode=&kind=
    static func getBigScreenData(stationTelecode: String, kind: String = "departure") async throws -> BigScreenData {
        let url = makeURL(DefaultApiUrls.bigScreen, ["stationTelecode": stationTelecode, "kind": kind])
        let data = try await getAsync(url)
        if let screen = decode(BigScreenData.self, from: data) { return screen }
        if let v2 = decode(V2ApiResponse<[StationScreenItem]>.self, from: data), let list = v2.data {
            return BigScreenData(data: list, msg: v2.msg, success: v2.success)
        }
        if let v2 = decode(V2ApiResponse<BigScreenData>.self, from: data), let screen = v2.data {
            return screen
        }
        if let list = decode([StationScreenItem].self, from: data) {
            return BigScreenData(data: list, msg: nil, success: true)
        }
        throw URLError(.cannotParseResponse)
    }

    // MARK: - 动车组交路查询（新版接口）

    /// 动车组运行交路查询: https://emu.railgo.zenglingkun.cn/api/query?keyword=xxx
    static func emuQuery(keyword: String) async throws -> [EmuRunRecord] {
        let encoded = keyword.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? keyword
        let url = makeURL(DefaultApiUrls.emuQuery, ["keyword": encoded])
        let data = try await getAsync(url)
        if let list = resolve([EmuRunRecord].self, from: data) { return list }
        throw URLError(.cannotParseResponse)
    }

    // MARK: - 列车图鉴（车型搜索）

    /// 车型搜索: /api/model_search.php?q=&page=&per_page=
    static func gallerySearch(keyword: String, page: Int = 1, perPage: Int = 24) async throws -> CTModelSearchResponse {
        let encoded = keyword.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? keyword
        let url = makeURL(DefaultApiUrls.gallerySearch, [
            "q": encoded,
            "page": String(page),
            "per_page": String(perPage)
        ])
        let data = try await getAsync(url)
        if let resp = decode(CTModelSearchResponse.self, from: data) { return resp }
        if let v2 = decode(V2ApiResponse<CTModelSearchResponse>.self, from: data), let r = v2.data { return r }
        throw URLError(.cannotParseResponse)
    }

    // MARK: - Banner 图片
    static func fetchBannerImages() async throws -> [String] {
        let data = try await getAsync(DefaultApiUrls.bannerImages)
        if let list = resolve([String].self, from: data) { return list }
        return []
    }

    // MARK: - 纪念车票（服务端渲染）

    /// 生成纪念车票 PNG。
    /// 接口：GET https://next.railgo.zenglingkun.cn/api/v2/ticket?ticket=<JSON>
    /// 成功时返回 image/png 原始数据；失败时返回 JSON（含 msg 提示）。
    static func memorialTicket(payload: MemorialTicketPayload) async throws -> Data {
        let jsonData = try JSONSerialization.data(withJSONObject: payload.jsonObject(),
                                                 options: [.sortedKeys])
        guard let jsonString = String(data: jsonData, encoding: .utf8) else {
            throw URLError(.cannotParseResponse)
        }
        let url = makeURL(DefaultApiUrls.memorialTicket, ["ticket": jsonString])
        let data = try await getAsync(url)
        // 接口出错时返回 JSON 而不是图片
        if let resp = decode(TicketApiResponse.self, from: data), resp.success == false {
            throw NSError(domain: "RailGoAPI", code: -1,
                          userInfo: [NSLocalizedDescriptionKey: resp.msg ?? "纪念车票生成失败"])
        }
        return data
    }

    // MARK: - 鸣谢名单相关接口

    /// 动车组图片贡献者 QQ 号列表
    static func picgiveUsers() async throws -> [String] {
        let data = try await getAsync(DefaultApiUrls.picgiveUsers)
        if let resp = decode(TicketApiResponse.self, from: data), let list = resp.data {
            return list.map { String($0) }
        }
        if let list = resolve([String].self, from: data) { return list.map { String($0) } }
        return []
    }

    /// 赞助平台赞助者 QQ 号列表（接口不可用时返回空数组）
    static func sponsorUsers() async throws -> [String] {
        let data = try await getAsync(DefaultApiUrls.sponsorUsers)
        if let list = resolve([String].self, from: data) { return list.map { String($0) } }
        return []
    }

    /// 反馈平台用户 QQ 号列表（接口不可用时返回空数组）
    static func feedbackUsers() async throws -> [String] {
        let data = try await getAsync(DefaultApiUrls.feedbackUsers)
        struct FeedbackResponse: Decodable {
            let users: [String]?
        }
        if let resp = decode(FeedbackResponse.self, from: data), let users = resp.users {
            return users.map { String($0) }
        }
        if let resp = decode(TicketApiResponse.self, from: data), let users = resp.data {
            return users.map { String($0) }
        }
        return []
    }

    // MARK: - 辅助方法

    static func todayString() -> String {
        let df = DateFormatter()
        df.dateFormat = "yyyy-MM-dd"
        return df.string(from: Date())
    }

    /// 紧凑日期（yyyyMMdd），新版接口使用
    static func todayCompactString() -> String {
        let df = DateFormatter()
        df.dateFormat = "yyyyMMdd"
        df.locale = Locale(identifier: "en_US_POSIX")
        return df.string(from: Date())
    }

    /// 日期偏移（yyyyMMdd）
    static func shiftDay(_ compactDate: String, by days: Int) -> String {
        let df = DateFormatter()
        df.dateFormat = "yyyyMMdd"
        df.locale = Locale(identifier: "en_US_POSIX")
        guard let d = df.date(from: compactDate) else { return compactDate }
        let shifted = Calendar.current.date(byAdding: .day, value: days, to: d) ?? d
        return df.string(from: shifted)
    }
}
