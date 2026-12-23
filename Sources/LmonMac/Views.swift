import SwiftUI
import AppKit

struct GaugeView: View {
    let metric: LmonMetric

    var body: some View {
        VStack(spacing: 1.5) {
            ForEach((0..<5).reversed(), id: \.self) { index in
                RoundedRectangle(cornerRadius: 1)
                    .fill(index < metric.filledSegments ? metric.stateColor : Color.primary.opacity(0.20))
                    .frame(width: 5, height: 3)
            }
        }
        .frame(height: 20)
        .accessibilityHidden(true)
    }
}

struct GaugeLabelView: View {
    @ObservedObject var store: MonitorStore

    var body: some View {
        Image(nsImage: GaugeLabelView.statusImage(store.barMetrics))
            .interpolation(.none)
            .renderingMode(.original)
            .fixedSize()
            .help(store.tooltip)
            .accessibilityLabel(Text(store.tooltip))
    }

    private static func statusImage(_ metrics: [LmonMetric]) -> NSImage {
        let segmentWidth: CGFloat = 5
        let segmentHeight: CGFloat = 3
        let segmentGap: CGFloat = 1.5
        let groupGap: CGFloat = 4
        let width = max(1, CGFloat(metrics.count) * segmentWidth + CGFloat(max(0, metrics.count - 1)) * groupGap)
        let height: CGFloat = 20
        let image = NSImage(size: NSSize(width: width, height: height))
        image.lockFocus()
        defer { image.unlockFocus() }
        image.isTemplate = false
        for (i, metric) in metrics.enumerated() {
            let x = CGFloat(i) * (segmentWidth + groupGap)
            let filled = metric.filledSegments5
            for j in 0..<5 {
                let y = CGFloat(j) * (segmentHeight + segmentGap)
                let rect = NSRect(x: x, y: y, width: segmentWidth, height: segmentHeight)
                let color = j < filled ? metric.nsStateColor : NSColor.labelColor.withAlphaComponent(0.22)
                color.setFill()
                NSBezierPath(roundedRect: rect, xRadius: 1, yRadius: 1).fill()
            }
        }
        return image
    }
}

struct SegmentBarView: View {
    let metric: LmonMetric

    var body: some View {
        HStack(spacing: 2) {
            ForEach(0..<8, id: \.self) { index in
                RoundedRectangle(cornerRadius: 1.5)
                    .fill(index < metric.filledSegments ? metric.stateColor : Color.primary.opacity(0.14))
                    .frame(maxWidth: .infinity)
                    .frame(height: 11)
            }
        }
    }
}

struct MetricRowView: View {
    let metric: LmonMetric

    var body: some View {
        HStack(spacing: 7) {
            Text(metric.stateGlyph)
                .font(.system(size: 9, design: .monospaced))
                .foregroundStyle(metric.stateColor)
                .frame(width: 9,alignment: .leading)
            Text(metric.head)
                .font(.system(size: 11, weight: .semibold, design: .monospaced))
                .frame(width: 34, alignment: .leading)
            SegmentBarView(metric: metric)
                .frame(maxWidth: .infinity)
            Text(metric.displayValue)
                .font(.system(size: 11, design: .monospaced))
                .foregroundStyle(metric.normalizedState == "ok" ? Color.primary.opacity(0.88) : metric.stateColor)
                .frame(width: 42, alignment: .trailing)
                .monospacedDigit()
        }
        .padding(.horizontal, 7)
        .frame(height: 29)
        .background(Color.primary.opacity(0.045), in: RoundedRectangle(cornerRadius: 6))
    }
}

struct PopupView: View {
    @ObservedObject var store: MonitorStore
    @Environment(\.openSettings) private var openSettings
    @State private var escapeMonitor: Any?

    var body: some View {
        VStack(spacing: 8) {
            HStack(spacing: 6) {
                Text("lmon")
                    .font(.system(size: 16, weight: .semibold, design: .monospaced))
                Text("system snapshot")
                    .font(.system(size: 9, design: .monospaced))
                    .foregroundStyle(.secondary)
                Spacer()
            }

            Divider()

            if store.rows.isEmpty {
                Text(errorText)
                    .font(.system(size: 12))
                    .foregroundStyle(store.errorMessage == nil ? Color.secondary : Color.red)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.vertical, 2)
            } else {
                HStack(spacing: 5) {
                    Text(store.summaryGlyph)
                        .font(.system(size: 9, design: .monospaced))
                    Text(store.summaryText)
                        .font(.system(size: 10, design: .monospaced))
                    Spacer()
                    Text("current sample")
                        .font(.system(size: 9, design: .monospaced))
                        .foregroundStyle(.tertiary)
                }
                .foregroundStyle(store.summaryColor)

                VStack(spacing: 1) {
                    ForEach(store.rows) { metric in
                        MetricRowView(metric: metric)
                    }
                }
            }

            Divider()

            HStack(spacing: 8) {
                Text("Esc · close")
                    .font(.system(size: 9, design: .monospaced))
                    .foregroundStyle(.tertiary)
                Spacer()
                Button("Settings…") {
                    NSApp.activate(ignoringOtherApps: true)
                    openSettings()
                }
                .buttonStyle(.plain)
                .font(.system(size: 10, design: .monospaced))
                Button("Quit") { NSApp.terminate(nil) }
                    .buttonStyle(.plain)
                    .font(.system(size: 10, design: .monospaced))
                Button(store.missingBinary ? "Install guide →" : "lmon →") {
                    store.openTerminal()
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.small)
            }
        }
        .padding(14)
        .frame(width: 360)
        .onAppear {
            guard escapeMonitor == nil else { return }
            escapeMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { event in
                guard event.keyCode == 53 else { return event }
                guard let window = NSApp.keyWindow, window.title.isEmpty, window.frame.width == 360 else { return event }
                window.close()
                return nil
            }
        }
        .onDisappear {
            if let monitor = escapeMonitor {
                NSEvent.removeMonitor(monitor)
                escapeMonitor = nil
            }
        }
    }

    private var errorText: String {
        if store.missingBinary { return "lmon CLI is not installed. Install it with Homebrew, then click again." }
        if let error = store.errorMessage { return "lmon: \(error)" }
        return "lmon: waiting for sample"
    }
}

struct SettingsView: View {
    @ObservedObject var store: MonitorStore

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            VStack(alignment: .leading, spacing: 5) {
                Text("Bar").font(.headline)
                Text("Indicators (items)")
                TextField("CM", text: $store.items)
                    .font(.system(.body, design: .monospaced))
                    .textFieldStyle(.roundedBorder)
                Text("One column letter per indicator: CM, CLM, NGCLMTUS.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            VStack(alignment: .leading, spacing: 5) {
                Text("Popup").font(.headline)
                Text("Columns (cols)")
                TextField("NGCLMTUS", text: $store.columns)
                    .font(.system(.body, design: .monospaced))
                    .textFieldStyle(.roundedBorder)
                Text("Order of the popup rows. NGCLMTUS shows all eight standard metrics.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            VStack(alignment: .leading, spacing: 5) {
                Text("Refresh").font(.headline)
                Stepper(value: $store.interval, in: 1...60) {
                    Text("Every \(store.interval) seconds")
                }
            }
        }
        .padding(20)
        .frame(width: 430)
    }
}
