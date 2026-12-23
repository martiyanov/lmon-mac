import Foundation
import SwiftUI
import AppKit

struct LmonMetric: Identifiable, Decodable {
    let id: String
    let head: String
    let value: Double?
    let state: String

    private static let percentIds: Set<String> = ["C", "M", "S", "U", "I", "P", "B", "F"]

    var normalizedState: String { state.lowercased() }
    var isPercent: Bool { Self.percentIds.contains(id.uppercased()) }

    var displayValue: String {
        if normalizedState == "no_reply" { return "..." }
        if normalizedState == "no_sensor" || normalizedState == "blank" { return "·" }
        guard let value else { return "·" }
        let number = value.rounded() == value ? String(format: "%.0f", value) : String(format: "%.1f", value)
        if isPercent { return number + "%" }
        switch id.uppercased() {
        case "N", "G", "A": return number + "ms"
        default: return number
        }
    }

    var fraction: Double {
        if normalizedState == "no_sensor" || normalizedState == "blank" { return 0 }
        if normalizedState == "no_reply" { return 1 }
        if isPercent, let value { return max(0, min(1, value / 100)) }
        if normalizedState == "critical" { return 1 }
        if normalizedState == "warning" { return 0.66 }
        return 0.33
    }

    var filledSegments: Int { max(0, min(8, Int((fraction * 8).rounded()))) }

    var stateColor: Color {
        if normalizedState == "critical" || normalizedState == "no_reply" { return .red }
        if normalizedState == "warning" { return .yellow }
        if normalizedState == "no_sensor" || normalizedState == "blank" { return .secondary }
        return .green
    }

    var stateGlyph: String {
        if normalizedState == "critical" || normalizedState == "no_reply" { return "▲" }
        if normalizedState == "warning" { return "◆" }
        if normalizedState == "no_sensor" || normalizedState == "blank" { return "○" }
        return "●"
    }

    static func placeholder(_ id: String) -> LmonMetric {
        LmonMetric(id: id, head: id, value: nil, state: "blank")
    }
}

struct LmonSnapshot: Decodable {
    let time: String
    let exitCode: Int
    let columns: [LmonMetric]

    enum CodingKeys: String, CodingKey {
        case time
        case exitCode = "exit_code"
        case columns
    }
}

func tokens(_ raw: String) -> [String] {
    raw.uppercased().filter { $0.isLetter || $0.isNumber }.map(String.init)
}


extension LmonMetric {
    var nsStateColor: NSColor {
        if normalizedState == "critical" || normalizedState == "no_reply" { return .systemRed }
        if normalizedState == "warning" { return .systemYellow }
        if normalizedState == "no_sensor" || normalizedState == "blank" { return .tertiaryLabelColor }
        return .systemGreen
    }

    var filledSegments5: Int { max(0, min(5, Int((fraction * 5).rounded()))) }
}
