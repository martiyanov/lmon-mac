import Foundation
import AppKit
import Combine
import SwiftUI

final class MonitorStore: ObservableObject {
    @Published private(set) var snapshot: LmonSnapshot?
    @Published private(set) var errorMessage: String?
    @Published private(set) var missingBinary = false
    @Published private(set) var updating = false
    @Published private(set) var history: [String: [Double]] = [:]

    @Published var items: String {
        didSet { defaults.set(items, forKey: "lmon.items"); refresh() }
    }
    @Published var columns: String {
        didSet { defaults.set(columns, forKey: "lmon.columns"); history = [:]; refresh() }
    }
    @Published var interval: Int {
        didSet { defaults.set(max(1, min(60, interval)), forKey: "lmon.interval"); schedule() }
    }

    static let historyLimit = 30
    static let historyIDs = ["C", "G", "N"]
    static let cpuGroup: Set<String> = ["C", "T", "L", "I"]
    static let storageGroup: Set<String> = ["M", "S", "U"]
    static let networkGroup: Set<String> = ["N", "G"]
    private static let knownGroups = cpuGroup.union(storageGroup).union(networkGroup)

    private let defaults = UserDefaults.standard
    private var timer: Timer?

    init() {
        let sandboxed = ProcessInfo.processInfo.environment["APP_SANDBOX_CONTAINER_ID"] != nil
        // Omarchy plugin v1.6.1 defaults: CMNTU / NGCLMITUS. On macOS I (iowait) is
        // Linux-only and the App Store sandbox blocks T (CPU temperature), so
        // the macOS defaults use the columns macOS can actually measure.
        items = defaults.string(forKey: "lmon.items") ?? (sandboxed ? "CMNU" : "CMNTU")
        columns = defaults.string(forKey: "lmon.columns") ?? (sandboxed ? "NGCLMUS" : "NGCLMTUS")
        let savedInterval = defaults.integer(forKey: "lmon.interval")
        interval = savedInterval > 0 ? max(1, min(60, savedInterval)) : 5
        schedule()
        refresh()
    }

    deinit { timer?.invalidate() }

    private func schedule() {
        timer?.invalidate()
        let next = Timer(timeInterval: TimeInterval(max(1, interval)), repeats: true) { [weak self] _ in
            self?.refresh()
        }
        RunLoop.main.add(next, forMode: .common)
        timer = next
    }

    var barIds: [String] {
        let parsed = tokens(items)
        return parsed.isEmpty ? ["C", "M"] : parsed
    }

    var barMetrics: [LmonMetric] {
        barIds.map { id in
            snapshot?.columns.first { $0.id.uppercased() == id.uppercased() } ?? .placeholder(id)
        }
    }

    func metric(_ id: String) -> LmonMetric? {
        rows.first { $0.id.uppercased() == id.uppercased() }
    }

    var rows: [LmonMetric] {
        let ids = tokens(columns)
        guard let snapshot else { return [] }
        guard !ids.isEmpty else { return snapshot.columns }
        return ids.compactMap { id in snapshot.columns.first { $0.id.uppercased() == id.uppercased() } }
    }

    var cpuRows: [LmonMetric] { rows.filter { Self.cpuGroup.contains($0.id.uppercased()) } }
    var storageRows: [LmonMetric] { rows.filter { Self.storageGroup.contains($0.id.uppercased()) } }
    var networkRows: [LmonMetric] { rows.filter { Self.networkGroup.contains($0.id.uppercased()) } }
    var otherRows: [LmonMetric] { rows.filter { !Self.knownGroups.contains($0.id.uppercased()) } }

    var warningCount: Int { rows.filter { $0.normalizedState == "warning" }.count }
    var criticalCount: Int { rows.filter { $0.severity >= 3 }.count }
    var okCount: Int { rows.filter { $0.normalizedState == "ok" }.count }
    var naCount: Int { rows.filter { $0.isNA }.count }
    var issueCount: Int { warningCount + criticalCount }

    /// Highest-severity issue; ties keep the first one in display order
    /// (same rule as the Omarchy popup).
    var primaryIssue: LmonMetric? {
        var best: LmonMetric?
        var bestRank = 0
        for row in rows where row.severity > bestRank {
            best = row
            bestRank = row.severity
        }
        return best
    }

    var cpuAlertShown: Bool {
        guard let issue = primaryIssue else { return false }
        return Self.cpuGroup.contains(issue.id.uppercased())
    }

    /// A non-CPU issue promoted to the generic attention card.
    var genericIssue: LmonMetric? {
        guard let issue = primaryIssue, !Self.cpuGroup.contains(issue.id.uppercased()) else { return nil }
        return issue
    }

    var summaryGlyph: String {
        if rows.isEmpty { return "○" }
        if criticalCount > 0 { return "▲" }
        if warningCount > 0 { return "◆" }
        return "●"
    }

    var summaryTitle: String {
        if rows.isEmpty { return "" }
        if primaryIssue == nil { return "All clear" }
        return "Needs attention"
    }

    var summaryDetail: String {
        if rows.isEmpty { return "" }
        if primaryIssue != nil {
            return issueCount > 1 ? "\(issueCount) issues" : ""
        }
        var text = "\(okCount) in normal range"
        if naCount > 0 { text += " · \(naCount) N/A" }
        return text
    }

    func history(for id: String) -> [Double] {
        history[id.uppercased()] ?? []
    }

    var sampleTime: String {
        guard let raw = snapshot?.time else { return "--:--" }
        let parser = ISO8601DateFormatter()
        guard let date = parser.date(from: raw) else { return "--:--" }
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm"
        return formatter.string(from: date)
    }

    private func recordHistory(_ snapshot: LmonSnapshot) {
        var next = history
        for id in Self.historyIDs {
            guard let metric = snapshot.columns.first(where: { $0.id.uppercased() == id }),
                  !metric.isNA, let value = metric.value else { continue }
            var values = next[id] ?? []
            values.append(max(0, value))
            if values.count > Self.historyLimit {
                values.removeFirst(values.count - Self.historyLimit)
            }
            next[id] = values
        }
        history = next
    }

    private func tooltipPart(_ id: String) -> String {
        guard let metric = snapshot?.columns.first(where: { $0.id.uppercased() == id.uppercased() }) else {
            return "\(id): no data"
        }
        if metric.isNA {
            return "\(metric.head): no sensor"
        }
        return "\(metric.head): \(metric.displayValue) (\(metric.normalizedState))"
    }

    var tooltip: String {
        if missingBinary { return "lmon CLI is not installed — install it, then click for details" }
        if let errorMessage { return "lmon: \(errorMessage)" }
        guard snapshot != nil else { return "lmon: waiting for first sample" }
        return barIds.map(tooltipPart).joined(separator: " · ") + " — click for details"
    }

    private func queryColumns() -> String {
        var seen = Set<String>()
        var out: [String] = []
        for id in tokens(items) + tokens(columns) where !seen.contains(id) {
            seen.insert(id)
            out.append(id)
        }
        return out.joined(separator: ",")
    }

    func refresh() {
        guard !updating else { return }
        updating = true
        let cols = queryColumns()
        DispatchQueue.global(qos: .utility).async { [weak self] in
            let result = Self.readSnapshot(cols: cols)
            DispatchQueue.main.async {
                guard let self else { return }
                self.updating = false
                switch result {
                case .success(let snapshot):
                    self.snapshot = snapshot
                    self.errorMessage = nil
                    self.missingBinary = false
                    self.recordHistory(snapshot)
                case .missing:
                    self.snapshot = nil
                    self.missingBinary = true
                    self.errorMessage = nil
                    self.history = [:]
                case .failure(let message):
                    self.snapshot = nil
                    self.missingBinary = false
                    self.errorMessage = message
                    self.history = [:]
                }
            }
        }
    }

    private enum ReadResult {
        case success(LmonSnapshot)
        case missing
        case failure(String)
    }

    private static func findLmon() -> URL? {
        let env = ProcessInfo.processInfo.environment
        var candidates: [String] = []
        if let helper = Bundle.main.url(forResource: "lmon", withExtension: "app") {
            let helperExe = helper.appendingPathComponent("Contents/MacOS/lmon").path
            if FileManager.default.isExecutableFile(atPath: helperExe) { candidates.append(helperExe) }
        }
        if let bundled = Bundle.main.url(forResource: "lmon", withExtension: nil),
           FileManager.default.isExecutableFile(atPath: bundled.path) {
            candidates.append(bundled.path)
        }
        if let custom = env["LMON_BIN"], !custom.isEmpty { candidates.append(custom) }
        candidates += ["/opt/homebrew/bin/lmon", "/usr/local/bin/lmon", "/usr/bin/lmon"]
        let home = FileManager.default.homeDirectoryForCurrentUser.path
        candidates.append(home + "/.local/bin/lmon")
        for path in candidates where FileManager.default.isExecutableFile(atPath: path) {
            return URL(fileURLWithPath: path)
        }
        return nil
    }

    private static func readSnapshot(cols: String) -> ReadResult {
        guard let executable = findLmon() else { return .missing }
        NSLog("[lmon] sampling with %@", executable.path)
        let process = Process()
        process.executableURL = executable
        process.arguments = ["--once", "--json", "--no-hints", "--no-config", "--cols", cols]
        var env = ProcessInfo.processInfo.environment
        if let resources = Bundle.main.resourceURL {
            env["PATH"] = resources.path + ":" + (env["PATH"] ?? "/usr/bin:/bin:/usr/sbin:/sbin")
        }
        process.environment = env
        let out = Pipe()
        let err = Pipe()
        process.standardOutput = out
        process.standardError = err
        do {
            try process.run()
        } catch {
            return .failure("could not start lmon: \(error.localizedDescription)")
        }
        process.waitUntilExit()
        let data = out.fileHandleForReading.readDataToEndOfFile()
        let stderr = String(data: err.fileHandleForReading.readDataToEndOfFile(), encoding: .utf8) ?? ""
        if let snapshot = try? JSONDecoder().decode(LmonSnapshot.self, from: data) {
            return .success(snapshot)
        }
        if process.terminationStatus == 127 { return .missing }
        let detail = stderr.trimmingCharacters(in: .whitespacesAndNewlines)
        return .failure(detail.isEmpty ? "lmon exited with \(process.terminationStatus)" : detail)
    }

    func openTerminal() {
        if missingBinary {
            NSWorkspace.shared.open(URL(string: "https://github.com/martiyanov/lmon#install")!)
            return
        }
        guard let executable = Self.findLmon() else {
            NSWorkspace.shared.open(URL(string: "https://github.com/martiyanov/lmon#install")!)
            return
        }
        let fm = FileManager.default
        let support = fm.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("lmon-mac", isDirectory: true)
        try? fm.createDirectory(at: support, withIntermediateDirectories: true)
        let script = support.appendingPathComponent("lmon.command")
        // Use the bundled helper, not lmon from PATH: the app is self-contained.
        // The App Store helper runs sandboxed, so avoid reading the real config path.
        let quoted = "'" + executable.path.replacingOccurrences(of: "'", with: "'\\''") + "'"
        let sandboxed = ProcessInfo.processInfo.environment["APP_SANDBOX_CONTAINER_ID"] != nil
        let args = sandboxed ? " --no-config" : ""
        let body = "#!/bin/zsh\nexec \(quoted)\(args)\n"
        try? body.write(to: script, atomically: true, encoding: .utf8)
        try? fm.setAttributes([.posixPermissions: 0o755], ofItemAtPath: script.path)
        NSWorkspace.shared.open(script)
    }
}
