//  ApiService.swift
//  API 服务层（镜像 RailGo.Core.Query.Online.OnlineApiService）
//  Copyright © 2026 AZ Studio. All rights reserved.

import Foundation

// MARK: - 默认 API URL（镜像 DefaultApiUrls.cs）
enum DefaultApiUrls {
    static let trainPreselect = "https://data.railgo.zenglingkun.cn/api/train/preselect"
    static let trainQuery = "https://data.railgo.zenglingkun.cn/api/train/query"
    static let stationToStationQuery = "https://data.railgo.zenglingkun.cn/api/train/sts_query"
    static let stationPreselect = "https://data.railgo.zenglingkun.cn/api/station/preselect"
    static let stationQuery = "https://data.railgo.zenglingkun.cn/api/station/query"
    static let emuQuery = "https://api.rail.re/emu"
    static let trainDelay = "https://rg-api.zenglingkun.cn/api/v2/getTrainDelay"
    static let bigScreen = "https://rg-api.zenglingkun.cn/api/v2/getStationBigScreen"
    static let platformInfo = "https://mobile.12306.cn/wxxcx/wechat/bigScreen/getExit"
    static let emuImage = "https://tp.railgo.zenglingkun.cn/api"
    static let bannerImages = "https://api.state.railgo.zenglingkun.cn/pic"
}

// MARK: - 通用响应包装（对应 C# V2ApiResponse<T>）
// 后端有三种返回格式：
//   1) 直接返回对象/数组
//   2) V2 包装: { "data": ..., "msg": "...", "success": true }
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

// MARK: - API 服务
enum OnlineApiService {
    private static let session: URLSession = {
        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = 15
        config.timeoutIntervalForResource = 30
        config.waitsForConnectivity = true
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

    // MARK: 解析器
    private static func decode<T: Decodable>(_ type: T.Type, from data: Data) -> T? {
        try? decoder.decode(type, from: data)
    }

    // 依次尝试 直接/V2/Generic 三种解析方式
    private static func resolve<T: Decodable>(_ type: T.Type, from data: Data) -> T? {
        if let direct = decode(type, from: data) { return direct }
        if let v2 = decode(V2ApiResponse<T>.self, from: data), let d = v2.data { return d }
        if let generic = decode(GenericDataResponse<T>.self, from: data), let d = generic.data { return d }
        return nil
    }

    // MARK: - 车次查询接口

    /// 车次预搜索: /api/train/preselect?keyword=xxx
    static func trainPreselect(keyword: String) async throws -> [String] {
        let encoded = keyword.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? keyword
        let url = "\(DefaultApiUrls.trainPreselect)?keyword=\(encoded)"
        let data = try await getAsync(url)
        if let list = resolve([String].self, from: data) { return list }
        throw URLError(.cannotParseResponse)
    }

    /// 车次详情查询: /api/train/query?train=xxx
    static func trainQuery(trainNumber: String) async throws -> Train {
        let encoded = trainNumber.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? trainNumber
        let url = "\(DefaultApiUrls.trainQuery)?train=\(encoded)"
        let data = try await getAsync(url)
        if let train = resolve(Train.self, from: data) { return train }
        throw URLError(.cannotParseResponse)
    }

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
    /// 后端可能返回 Station 对象，或 StationQueryResponse 包装，或 V2 包装。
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
        let url = "\(DefaultApiUrls.bigScreen)?stationTelecode=\(stationTelecode)&kind=\(kind)"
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

    // MARK: - 动车组查询接口

    /// 动车组运行交路查询: /api/{keyword}
    static func emuQuery(keyword: String) async throws -> [EmuOperation] {
        let encoded = keyword.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? keyword
        let url = "\(DefaultApiUrls.emuQuery)/\(encoded)"
        let data = try await getAsync(url)
        if let list = resolve([EmuOperation].self, from: data) { return list }
        throw URLError(.cannotParseResponse)
    }

    // MARK: - 实时数据接口

    /// 正晚点查询 (V2 API): /api/v2/getTrainDelay?trainNum=&stationTelecode=&date=
    static func trainDelay(date: String, trainNumber: String, stationTelecode: String) async throws -> [DelayInfo] {
        let tn = trainNumber.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? trainNumber
        let stc = stationTelecode.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? stationTelecode
        let url = "\(DefaultApiUrls.trainDelay)?trainNum=\(tn)&stationTelecode=\(stc)&date=\(date)"
        let data = try await getAsync(url)
        if let list = resolve([DelayInfo].self, from: data) { return list }
        throw URLError(.cannotParseResponse)
    }

    // MARK: - Banner 图片
    static func fetchBannerImages() async throws -> [String] {
        let data = try await getAsync(DefaultApiUrls.bannerImages)
        if let list = resolve([String].self, from: data) { return list }
        return []
    }

    // MARK: - 辅助方法

    static func todayString() -> String {
        let df = DateFormatter()
        df.dateFormat = "yyyy-MM-dd"
        return df.string(from: Date())
    }
}
