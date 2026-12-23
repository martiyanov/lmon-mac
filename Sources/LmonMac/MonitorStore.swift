import Foundation
import AppKit
import Combine
import SwiftUI

final class MonitorStore: ObservableObject {
    @Published private(set) var snapshot: LmonSnapshot?
    @Published private(set) var errorMessage: String?
    @Published private(set) var missingBinary = false
    @Published private(set) var updating = false

    @Published var items: String {
        didSet { defaults.set(items, forKey: "lmon.items"); refresh() }
    }
    @Published var columns: String {
        didSet { defaults.set(columns, forKey: "lmon.columns"); refresh() }
    }
    @Published var interval: Int {
        didSet { defaults.set(max(1, min(60, interval)), forKey: "lmon.interval"); schedule() }
    }

    private let defaults = UserDefaults.standard
    private var timer: Timer?

    init() {
        items = defaults.string(forKey: "lmon.items") ?? "CM"
        // CPU temperature needs SMC; App Sandbox blocks it, so leave it out
        // of the default column set in the Mac App Store build.
        let sandboxed = ProcessInfo.processInfo.environment["APP_SANDBOX_CONTAINER_ID"] != nil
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

    var rows: [LmonMetric] {
        let ids = tokens(columns)
        guard let snapshot else { return [] }
        guard !ids.isEmpty else { return snapshot.columns }
        return ids.compactMap { id in snapshot.columns.first { $0.id.uppercased() == id.uppercased() } }
    }

    var warningCount: Int { rows.filter { $0.normalizedState == "warning" }.count }
    var criticalCount: Int { rows.filter { ["critical", "no_reply"].contains($0.normalizedState) }.count }

    var summaryText: String {
        if criticalCount > 0 { return "critical: \(criticalCount)" }
        if warningCount > 0 { return "warnings: \(warningCount)" }
        return "all good"
    }

    var summaryGlyph: String { criticalCount > 0 ? "▲" : warningCount > 0 ? "◆" : "●" }
    var summaryColor: Color {
        if criticalCount > 0 { return .red }
        if warningCount > 0 { return .yellow }
        return .green
    }

    private func tooltipPart(_ id: String) -> String {
        guard let metric = snapshot?.columns.first(where: { $0.id.uppercased() == id.uppercased() }) else {
            return "\(id): no data"
        }
        if metric.normalizedState == "no_sensor" || metric.normalizedState == "blank" {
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
                case .missing:
                    self.snapshot = nil
                    self.missingBinary = true
                    self.errorMessage = nil
                case .failure(let message):
                    self.snapshot = nil
                    self.missingBinary = false
                    self.errorMessage = message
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
        let fm = FileManager.default
        let support = fm.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("lmon-mac", isDirectory: true)
        try? fm.createDirectory(at: support, withIntermediateDirectories: true)
        let script = support.appendingPathComponent("lmon.command")
        if !fm.fileExists(atPath: script.path) {
            let body = "#!/bin/zsh\nexec /usr/bin/env lmon\n"
            try? body.write(to: script, atomically: true, encoding: .utf8)
            try? fm.setAttributes([.posixPermissions: 0o755], ofItemAtPath: script.path)
        }
        NSWorkspace.shared.open(script)
    }
}
