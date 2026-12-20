//  StationQueryValidator.swift
//  站到站查询输入校验（纯逻辑，便于单元测试）
//  Copyright © 2026 AZ Studio. All rights reserved.

import Foundation

/// 站到站查询的输入校验规则
///
/// 背景：站到站查询必须拿到车站电报码才能调用接口。
/// 用户如果在输入框里输入了站名、却没有从下方候选列表中选中车站，
/// 旧版本会以空参数请求接口，导致「点了查询却没有任何结果」。
/// 这里把校验规则独立出来，保证「未选中就不允许查询」。
enum StationQueryValidator {

    /// 需要校验的车站字段
    enum Field: String, CaseIterable {
        case from
        case to

        /// 中文名称（用于提示语）
        var label: String {
            switch self {
            case .from: return "出发站"
            case .to: return "到达站"
            }
        }
    }

    /// 校验发现的问题
    enum Issue: Equatable {
        /// 未填写
        case empty(Field)
        /// 已输入但没有从候选列表中选中
        case notSelected(Field, name: String)

        /// 需要高亮的字段
        var field: Field {
            switch self {
            case .empty(let f): return f
            case .notSelected(let f, _): return f
            }
        }

        /// 弹窗标题
        var title: String {
            switch self {
            case .empty(let f): return "请填写\(f.label)"
            case .notSelected(let f, _): return "请选择\(f.label)"
            }
        }

        /// 弹窗内容
        var message: String {
            switch self {
            case .empty(let f):
                return "请先在「\(f.label)」输入框中输入站名（如：上海虹桥），再从下方弹出的候选列表中选择车站。"
            case .notSelected(let f, let name):
                return "「\(name)」还没有被选定。请在「\(f.label)」输入框下方弹出的候选列表中点击选择「\(name)」，选中之后才能发起查询。"
            }
        }
    }

    /// 判断输入内容是否已经是车站电报码（例如 AOH、IOH），这类输入无需再从候选列表中选择
    static func isTelecodeInput(_ text: String) -> Bool {
        let trimmed = text.trimmingCharacters(in: .whitespaces)
        guard trimmed.count >= 3 else { return false }
        return trimmed == trimmed.uppercased() && trimmed.allSatisfy { $0.isASCII && $0.isLetter }
    }

    /// 校验出发站与到达站
    /// - Parameters:
    ///   - fromName: 出发站输入框内容
    ///   - fromTelecode: 出发站电报码（从候选列表选中后才有值）
    ///   - toName: 到达站输入框内容
    ///   - toTelecode: 到达站电报码
    /// - Returns: 校验不通过时返回具体问题，通过时返回 nil
    static func issue(fromName: String,
                      fromTelecode: String?,
                      toName: String,
                      toTelecode: String?) -> Issue? {
        let from = fromName.trimmingCharacters(in: .whitespaces)
        let to = toName.trimmingCharacters(in: .whitespaces)

        // 1. 必填校验
        if from.isEmpty { return .empty(.from) }
        if to.isEmpty { return .empty(.to) }

        // 2. 必须从候选列表中选定车站（或直接输入电报码），避免空参数查询
        if fromTelecode == nil && !isTelecodeInput(from) {
            return .notSelected(.from, name: from)
        }
        if toTelecode == nil && !isTelecodeInput(to) {
            return .notSelected(.to, name: to)
        }
        return nil
    }

    /// 取出可用于请求接口的车站电报码
    static func telecode(text: String, selected: String?) -> String? {
        if let selected = selected, !selected.isEmpty { return selected }
        let trimmed = text.trimmingCharacters(in: .whitespaces)
        return isTelecodeInput(trimmed) ? trimmed : nil
    }
}
