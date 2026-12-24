import Foundation
import SwiftUI
import AppKit

struct LmonMetric: Identifiable, Decodable {
    let id: String
    let head: String
    let value: Double?
    let state: String

    private static let percentIds: Set<String> = ["C", "M", "S", "U", "I", "P", "B", "F", "K", "E"]

    // lmon 1.57.4's three-level defaults. They are only used for limit
    // captions; the health state always comes from lmon's JSON.
    private static let thresholdMap: [String: [Double]] = [
        "N": [50, 150, 300], "G": [10, 50, 100], "C": [50, 80, 100],
        "T": [60, 75, 90], "M": [60, 85, 97], "U": [80, 90, 100],
        "S": [30, 70, 100], "I": [5, 20, 50], "K": [60, 85, 100],
        "P": [50, 85, 100], "H": [60, 80, 90], "F": [60, 85, 100],
        "A": [10, 50, 100], "B": [50, 20, 0]
    ]

    var normalizedState: String { state.lowercased() }
    var isPercent: Bool { Self.percentIds.contains(id.uppercased()) }

    var severity: Int {
        if normalizedState == "critical" || normalizedState == "no_reply" { return 3 }
        if normalizedState == "warning" { return 2 }
        return 0
    }

    var isNA: Bool { normalizedState == "no_sensor" || normalizedState == "blank" }

    var displayValue: String {
        if normalizedState == "no_reply" { return "..." }
        if isNA { return "·" }
        guard let value else { return "·" }
        let number = value.rounded() == value ? String(format: "%.0f", value) : String(format: "%.1f", value)
        if isPercent { return number + "%" }
        switch id.uppercased() {
        case "N", "G", "A": return number + "ms"
        case "T", "H": return number + "°"
        default: return number
        }
    }

    var fraction: Double {
        if isNA { return 0 }
        if normalizedState == "no_reply" { return 1 }
        if isPercent, let value { return max(0, min(1, value / 100)) }
        if normalizedState == "critical" { return 1 }
        if normalizedState == "warning" { return 0.66 }
        return 0.33
    }

    var filledSegments: Int { max(0, min(8, Int((fraction * 8).rounded()))) }
    var filledSegments5: Int { max(0, min(5, Int((fraction * 5).rounded()))) }

    var stateColor: Color {
        if normalizedState == "critical" || normalizedState == "no_reply" { return .red }
        if normalizedState == "warning" { return .orange }
        if isNA { return .secondary }
        return .green
    }

    var stateGlyph: String {
        if normalizedState == "critical" || normalizedState == "no_reply" { return "▲" }
        if normalizedState == "warning" { return "◆" }
        if isNA { return "○" }
        return "●"
    }

    var labelText: String {
        switch id.uppercased() {
        case "N": return "Internet"
        case "G": return "Gateway"
        case "C": return "CPU"
        case "L": return "Load"
        case "M": return "Memory"
        case "T": return "CPU temp"
        case "U": return "Disk"
        case "S": return "Swap"
        case "I": return "I/O wait"
        case "P": return "GPU"
        case "B": return "Battery"
        case "F": return "Fan"
        case "H": return "GPU temp"
        case "A": return "Disk latency"
        case "K": return "Disk busy"
        case "Q": return "Disk queue"
        case "R": return "RX"
        case "J": return "TX"
        case "E": return "Net err"
        case "W": return "GPU power"
        case "V": return "NVMe temp"
        case "Z": return "Memory pressure"
        case "O": return "Failed units"
        case "X": return "Reboot needed"
        case "PW": return "CPU power"
        case "WR": return "NVMe wear"
        default: return head.isEmpty ? id : head
        }
    }

    var readableName: String {
        switch id.uppercased() {
        case "N": return "Internet latency"
        case "G": return "Gateway latency"
        case "C": return "CPU usage"
        case "L": return "Load average"
        case "M": return "Memory usage"
        case "T": return "CPU temperature"
        case "U": return "Disk usage"
        case "S": return "Swap usage"
        case "I": return "CPU I/O wait"
        case "P": return "GPU usage"
        case "H": return "GPU temperature"
        case "B": return "Battery"
        default: return labelText
        }
    }

    var alertHeadline: String {
        let id = id.uppercased()
        if normalizedState == "no_reply" {
            if id == "N" { return "Internet is not responding" }
            if id == "G" { return "Gateway is not responding" }
            return readableName + " has no reply"
        }
        if id == "B" { return "Battery is low" }
        return readableName + " is high"
    }

    var cpuPhrase: String {
        switch id.uppercased() {
        case "T": return "CPU is getting hot"
        case "C": return "CPU is working hard"
        case "I": return "CPU is waiting on input/output"
        case "L": return "CPU queue is long"
        default: return alertHeadline
        }
    }

    private func numberWithUnit(_ value: Double) -> String {
        let s = value.rounded() == value ? String(format: "%.0f", value) : String(format: "%.1f", value)
        switch id.uppercased() {
        case "N", "G", "A": return s + " ms"
        case "T", "H": return s + "°"
        default: return isPercent ? s + "%" : s
        }
    }

    var limitTextForState: String {
        guard let pair = Self.thresholdMap[id.uppercased()] else { return "" }
        let idx = normalizedState == "warning" ? 1 : (severity >= 3 ? 2 : 0)
        guard idx < pair.count else { return "" }
        return numberWithUnit(pair[idx])
    }

    var alertSentence: String {
        if normalizedState == "no_reply" { return "No reply from the probe." }
        let lim = limitTextForState
        if !lim.isEmpty {
            let grade = severity >= 3 ? "critical" : "warning"
            return "At or above the \(lim) \(grade) threshold."
        }
        return "Out of range."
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
        if normalizedState == "warning" { return .systemOrange }
        if isNA { return .tertiaryLabelColor }
        return .systemGreen
    }
}
