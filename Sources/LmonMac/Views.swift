import SwiftUI
import AppKit

// MARK: - Palette

struct LmonPalette {
    let dark: Bool

    // Native macOS surfaces and Apple's semantic colours. Normal values stay
    // quiet; only state changes introduce green / orange / red.
    var background: Color { Color(nsColor: .windowBackgroundColor) }
    var card: Color { Color(nsColor: .controlBackgroundColor) }
    var text: Color { Color(nsColor: .labelColor) }
    var muted: Color { Color(nsColor: .labelColor).opacity(0.78) }
    var faint: Color { Color(nsColor: .labelColor).opacity(0.68) }
    var axis: Color { Color(nsColor: .labelColor).opacity(0.75) }
    var grid: Color { Color(nsColor: .separatorColor).opacity(0.65) }
    var separator: Color { Color(nsColor: .separatorColor) }
    var quietOk: Color { Color(hex: dark ? 0x30DB5B : 0x248A3D) }
    var ok: Color { Color(hex: dark ? 0x30D158 : 0x34C759) }
    var warn: Color { Color(hex: dark ? 0xFF9F0A : 0x9A4A00) }
    var crit: Color { Color(hex: dark ? 0xFF453A : 0xD70015) }
    var idle: Color { Color(nsColor: .tertiaryLabelColor) }

    func stateColor(_ state: String, quiet: Bool = false) -> Color {
        let s = state.lowercased()
        if s == "critical" || s == "no_reply" { return crit }
        if s == "warning" { return warn }
        if s == "no_sensor" || s == "blank" { return idle }
        return quiet ? quietOk : ok
    }

    func attentionBackground(_ state: String) -> Color {
        stateColor(state).opacity(dark ? 0.20 : 0.10)
    }

    func attentionBorder(_ state: String) -> Color {
        stateColor(state).opacity(dark ? 0.45 : 0.30)
    }
}

extension Color {
    init(hex: UInt32) {
        self.init(.sRGB,
                  red: Double((hex >> 16) & 0xFF) / 255,
                  green: Double((hex >> 8) & 0xFF) / 255,
                  blue: Double(hex & 0xFF) / 255,
                  opacity: 1)
    }
}

private struct PopupHeightKey: PreferenceKey {
    static var defaultValue: CGFloat = 0
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
        value = max(value, nextValue())
    }
}

/// Captures the NSWindow hosting the popup so its height can follow the
/// content. MenuBarExtra does not shrink its window when a card disappears,
/// which otherwise leaves white bands around the compact "All clear" view.
private struct WindowAccessor: NSViewRepresentable {
    let onWindow: (NSWindow?) -> Void

    func makeNSView(context: Context) -> NSView {
        let view = NSView()
        DispatchQueue.main.async { self.onWindow(view.window) }
        return view
    }

    func updateNSView(_ nsView: NSView, context: Context) {
        DispatchQueue.main.async { self.onWindow(nsView.window) }
    }
}

// MARK: - Menu bar label

struct GaugeView: View {
    let metric: LmonMetric

    var body: some View {
        VStack(spacing: 1.5) {
            ForEach((0..<5).reversed(), id: \.self) { index in
                RoundedRectangle(cornerRadius: 1)
                    .fill(index < metric.filledSegments5 ? metric.stateColor : Color.primary.opacity(0.20))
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

// MARK: - Small pieces

struct SegmentBarView: View {
    let metric: LmonMetric
    let palette: LmonPalette

    var body: some View {
        HStack(spacing: 2) {
            ForEach(0..<8, id: \.self) { index in
                RoundedRectangle(cornerRadius: 1.2)
                    .fill(index < metric.filledSegments ? palette.stateColor(metric.state) : palette.text.opacity(0.12))
                    .frame(maxWidth: .infinity)
                    .frame(height: 5)
            }
        }
    }
}

struct SectionHeader: View {
    let title: String
    let detail: String
    let palette: LmonPalette

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Text(title)
                .font(.system(size: 11, weight: .bold))
                .tracking(1.2)
                .foregroundStyle(palette.muted)
            Text(detail)
                .font(.system(size: 11))
                .foregroundStyle(palette.faint)
            Spacer(minLength: 0)
        }
    }
}

func historyCaption(_ count: Int, noun: String) -> String {
    count < 2 ? "history · collecting…" : "last \(count) \(noun)"
}

func spacedValue(_ metric: LmonMetric) -> String {
    metric.displayValue.replacingOccurrences(of: "ms", with: " ms")
}

// MARK: - Histograms

struct CPUHistogramView: View {
    let samples: [Double]
    let palette: LmonPalette
    let barColor: Color
    let axisColor: Color
    let gridColor: Color
    var height: CGFloat = 84

    var body: some View {
        Canvas { context, size in
            let axisWidth: CGFloat = 40
            let padTop: CGFloat = 5
            let padBottom: CGFloat = 5
            let plotWidth = max(10, size.width - axisWidth)
            let plotHeight = max(10, size.height - padTop - padBottom)

            func y(_ value: Double) -> CGFloat {
                let clamped = max(0, min(100, value)) / 100
                return padTop + plotHeight * CGFloat(1 - clamped)
            }

            for tick in [0.0, 50.0, 100.0] {
                var path = Path()
                path.move(to: CGPoint(x: axisWidth, y: y(tick)))
                path.addLine(to: CGPoint(x: size.width, y: y(tick)))
                context.stroke(path, with: .color(gridColor), lineWidth: 1)
            }

            let arr = Array(samples.suffix(MonitorStore.historyLimit))
            let span = MonitorStore.historyLimit
            let slot = plotWidth / CGFloat(span)
            let barWidth = max(2, min(7, floor(slot * 0.66)))
            let offset = span - arr.count
            for (i, value) in arr.enumerated() {
                let top = y(value)
                let barHeight = y(0) - top
                guard barHeight >= 1 else { continue }
                let x = axisWidth + slot * CGFloat(offset + i) + (slot - barWidth) / 2
                context.fill(Path(CGRect(x: x, y: top, width: barWidth, height: barHeight)), with: .color(barColor))
            }

            for tick in [100.0, 50.0, 0.0] {
                let label = tick == 100 ? "100%" : (tick == 0 ? "0" : "50")
                let text = context.resolve(
                    Text(label)
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundColor(axisColor)
                )
                context.draw(text, at: CGPoint(x: axisWidth - 5, y: y(tick)), anchor: .trailing)
            }
        }
        .frame(height: height)
    }
}

struct NetHistogramView: View {
    let net: [Double]
    let gateway: [Double]
    let hasNet: Bool
    let hasGateway: Bool
    let netColor: Color
    let gatewayColor: Color
    let palette: LmonPalette
    var height: CGFloat = 92

    var body: some View {
        Canvas { context, size in
            let axisWidth: CGFloat = 44
            let padTop: CGFloat = 18
            let padBottom: CGFloat = 6
            let plotWidth = max(10, size.width - axisWidth)
            let plotHeight = max(10, size.height - padTop - padBottom)
            let warnAt = hasNet ? 150.0 : 50.0
            let critAt = hasNet ? 300.0 : 100.0
            let peak = max(0, (net + gateway).max() ?? 0)
            let scaleMax = peak > critAt ? ceil(peak * 1.08 / 50) * 50 : critAt

            func y(_ value: Double) -> CGFloat {
                let clamped = max(0, min(scaleMax, value)) / scaleMax
                return padTop + plotHeight * CGFloat(1 - clamped)
            }

            let ticks = Array(Set([0.0, warnAt, critAt, scaleMax])).sorted(by: >)
            for tick in ticks {
                var path = Path()
                path.move(to: CGPoint(x: axisWidth, y: y(tick)))
                path.addLine(to: CGPoint(x: size.width, y: y(tick)))
                context.stroke(path, with: .color(palette.grid), lineWidth: 1)
            }

            for (value, color) in [(warnAt, palette.warn), (critAt, palette.crit)] {
                var path = Path()
                path.move(to: CGPoint(x: axisWidth, y: y(value)))
                path.addLine(to: CGPoint(x: size.width, y: y(value)))
                context.stroke(path, with: .color(color.opacity(0.50)), style: StrokeStyle(lineWidth: 1, dash: [3, 3]))
            }

            let span = MonitorStore.historyLimit
            let slot = plotWidth / CGFloat(span)
            let groupWidth = max(2, floor(slot * 0.82))
            let innerGap = max(1, floor(slot * 0.10))
            let netWidth = max(1, floor((groupWidth - innerGap) * 0.62))
            let gatewayWidth = max(1, groupWidth - innerGap - netWidth)
            let base = y(0)

            let netArr = Array(net.suffix(span))
            let gatewayArr = Array(gateway.suffix(span))
            let netOffset = span - netArr.count
            let gatewayOffset = span - gatewayArr.count

            for (i, value) in netArr.enumerated() {
                let top = y(value)
                guard base - top >= 1 else { continue }
                let x = axisWidth + slot * CGFloat(netOffset + i) + (slot - groupWidth) / 2
                context.fill(Path(CGRect(x: x, y: top, width: netWidth, height: base - top)), with: .color(netColor))
            }
            for (i, value) in gatewayArr.enumerated() {
                let top = y(value)
                guard base - top >= 1 else { continue }
                let x = axisWidth + slot * CGFloat(gatewayOffset + i) + (slot - groupWidth) / 2 + netWidth + innerGap
                context.fill(Path(CGRect(x: x, y: top, width: gatewayWidth, height: base - top)), with: .color(gatewayColor))
            }

            var lastLabelY: CGFloat = -1000
            for tick in ticks {
                let tickY = y(tick)
                if lastLabelY > -500 && abs(tickY - lastLabelY) < 14 { continue }
                lastLabelY = tickY
                let label = String(format: "%.0f", tick) + (tick == scaleMax ? "ms" : "")
                let text = context.resolve(
                    Text(label)
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundColor(palette.axis)
                )
                context.draw(text, at: CGPoint(x: axisWidth - 5, y: tickY), anchor: .trailing)
            }

            let limitText = context.resolve(
                Text("limits \(String(format: "%.0f", warnAt)) / \(String(format: "%.0f", critAt)) ms")
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundColor(palette.muted)
            )
            context.draw(limitText, at: CGPoint(x: size.width, y: 6), anchor: .topTrailing)
        }
        .frame(height: height)
    }
}

// MARK: - Attention cards

func attentionWord(_ state: String) -> String {
    let s = state.lowercased()
    return s == "critical" || s == "no_reply" ? "CRITICAL" : "WARNING"
}

struct GenericAttentionCard: View {
    let metric: LmonMetric
    let palette: LmonPalette

    var body: some View {
        let accent = palette.stateColor(metric.state)
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text(metric.stateGlyph)
                    .font(.system(size: 14))
                    .foregroundStyle(accent)
                Text(attentionWord(metric.state))
                    .font(.system(size: 12, weight: .bold))
                    .tracking(0.8)
                    .foregroundStyle(accent)
                Spacer()
                Text(metric.displayValue)
                    .font(.system(size: 27, weight: .bold))
                    .foregroundStyle(accent)
                    .monospacedDigit()
            }
            Text(metric.alertHeadline)
                .font(.system(size: 22, weight: .bold))
                .foregroundStyle(palette.text)
                .fixedSize(horizontal: false, vertical: true)
            Text(metric.alertSentence)
                .font(.system(size: 12))
                .foregroundStyle(palette.muted)
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(palette.attentionBackground(metric.state), in: RoundedRectangle(cornerRadius: 10))
        .overlay(
            RoundedRectangle(cornerRadius: 10)
                .stroke(palette.attentionBorder(metric.state), lineWidth: 1)
        )
    }
}

struct CPUAttentionCard: View {
    let metric: LmonMetric
    @ObservedObject var store: MonitorStore
    let palette: LmonPalette

    var body: some View {
        let accent = palette.stateColor(metric.state)
        let cpu = store.metric("C")
        let temp = store.metric("T")
        let load = store.metric("L")
        let iowait = store.metric("I")

        VStack(alignment: .leading, spacing: 7) {
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text(metric.stateGlyph)
                    .font(.system(size: 14))
                    .foregroundStyle(accent)
                Text(attentionWord(metric.state))
                    .font(.system(size: 12, weight: .bold))
                    .tracking(0.8)
                    .foregroundStyle(accent)
                Spacer()
                Text(metric.displayValue)
                    .font(.system(size: 27, weight: .bold))
                    .foregroundStyle(accent)
                    .monospacedDigit()
            }
            Text(metric.cpuPhrase)
                .font(.system(size: 22, weight: .bold))
                .foregroundStyle(palette.text)
                .fixedSize(horizontal: false, vertical: true)
            Text(metric.alertSentence)
                .font(.system(size: 12))
                .foregroundStyle(palette.muted)

            HStack(spacing: 12) {
                if let cpu, metric.id.uppercased() != "C" {
                    Text("Usage \(cpu.displayValue)").font(.system(size: 11))
                }
                if let temp, !temp.isNA, metric.id.uppercased() != "T" {
                    Text("Temp \(temp.displayValue)").font(.system(size: 11))
                }
                if let load, !load.isNA, metric.id.uppercased() != "L" {
                    Text("Load avg \(load.displayValue)").font(.system(size: 11))
                }
                if let iowait, !iowait.isNA, metric.id.uppercased() != "I" {
                    Text("I/O wait \(iowait.displayValue)").font(.system(size: 11))
                }
                Spacer()
            }
            .foregroundStyle(palette.muted)

            if cpu != nil {
                CPUHistogramView(
                    samples: store.history(for: "C"),
                    palette: palette,
                    barColor: accent,
                    axisColor: palette.axis,
                    gridColor: palette.grid,
                    height: 66
                )
                HStack {
                    Text(historyCaption(store.history(for: "C").count, noun: "samples"))
                        .font(.system(size: 10))
                        .foregroundStyle(palette.faint)
                    Spacer()
                    Text("CPU usage")
                        .font(.system(size: 10))
                        .foregroundStyle(palette.faint)
                }
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(palette.attentionBackground(metric.state), in: RoundedRectangle(cornerRadius: 10))
        .overlay(
            RoundedRectangle(cornerRadius: 10)
                .stroke(palette.attentionBorder(metric.state), lineWidth: 1)
        )
    }
}

// MARK: - CPU, memory, network blocks

struct CPUBlockView: View {
    @ObservedObject var store: MonitorStore
    let palette: LmonPalette

    var body: some View {
        let cpu = store.metric("C")
        let temp = store.metric("T")
        let load = store.metric("L")
        let iowait = store.metric("I")
        let samples = store.history(for: "C")

        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text("CPU")
                    .font(.system(size: 12, weight: .bold))
                    .tracking(0.8)
                Text(cpu?.displayValue ?? "·")
                    .font(.system(size: 20, weight: .bold))
                    .foregroundStyle(palette.stateColor(cpu?.state ?? "blank", quiet: true))
                    .monospacedDigit()
                if let temp, !temp.isNA {
                    Text("temp \(temp.displayValue)")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(palette.stateColor(temp.state, quiet: true))
                }
                Spacer()
                if let load, !load.isNA {
                    Text("load avg \(load.displayValue)")
                        .font(.system(size: 11))
                        .foregroundStyle(palette.muted)
                }
                if let iowait, !iowait.isNA {
                    Text("iowait \(iowait.displayValue)")
                        .font(.system(size: 11))
                        .foregroundStyle(palette.stateColor(iowait.state, quiet: true))
                }
            }

            CPUHistogramView(
                samples: samples,
                palette: palette,
                barColor: palette.stateColor(cpu?.state ?? "blank", quiet: true),
                axisColor: palette.axis,
                gridColor: palette.grid
            )

            HStack {
                Text(historyCaption(samples.count, noun: "samples"))
                    .font(.system(size: 10))
                    .foregroundStyle(palette.faint)
                Spacer()
                Text("CPU usage")
                    .font(.system(size: 10))
                    .foregroundStyle(palette.faint)
            }
        }
        .padding(10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(palette.card, in: RoundedRectangle(cornerRadius: 10))
    }
}

struct StorageCardView: View {
    let label: String
    let note: String
    let metric: LmonMetric
    let hideValue: Bool
    let palette: LmonPalette

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(label)
                .font(.system(size: 11, weight: .bold))
                .tracking(0.8)
                .foregroundStyle(palette.muted)
            HStack(alignment: .firstTextBaseline, spacing: 5) {
                Text(hideValue ? "—" : metric.displayValue)
                    .font(.system(size: 20, weight: .bold))
                    .foregroundStyle(palette.stateColor(metric.state, quiet: true))
                    .monospacedDigit()
                Text(note)
                    .font(.system(size: 10))
                    .foregroundStyle(palette.faint)
                Spacer(minLength: 0)
            }
            SegmentBarView(metric: metric, palette: palette)
        }
        .padding(9)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(palette.card, in: RoundedRectangle(cornerRadius: 9))
    }
}

struct NetworkPathView: View {
    @ObservedObject var store: MonitorStore
    let palette: LmonPalette

    var body: some View {
        let net = store.metric("N")
        let gateway = store.metric("G")
        let hideNet = false
        let hideGateway = false

        HStack(alignment: .center, spacing: 4) {
            node("You", "local", palette.muted)
            arrow
            if let gateway {
                node("Gateway", "GTW " + (hideGateway ? "—" : spacedValue(gateway)),
                     palette.stateColor(gateway.state, quiet: true))
            } else {
                node("Gateway", "GTW —", palette.idle)
            }
            arrow
            if let net {
                node("Internet", "NET " + (hideNet ? "—" : spacedValue(net)),
                     palette.stateColor(net.state, quiet: true))
            } else {
                node("Internet", "NET —", palette.idle)
            }
        }
    }

    private var arrow: some View {
        Text("→")
            .font(.system(size: 12))
            .foregroundStyle(palette.faint)
            .frame(width: 12)
    }

    private func node(_ title: String, _ value: String, _ color: Color) -> some View {
        VStack(spacing: 2) {
            Text(title)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(palette.text)
            Text(value)
                .font(.system(size: 11))
                .foregroundStyle(color)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity)
    }
}

struct NetworkBlockView: View {
    @ObservedObject var store: MonitorStore
    let palette: LmonPalette

    var body: some View {
        let net = store.metric("N")
        let gateway = store.metric("G")
        let netHistory = store.history(for: "N")
        let gatewayHistory = store.history(for: "G")
        let count = max(netHistory.count, gatewayHistory.count)

        VStack(alignment: .leading, spacing: 7) {
            SectionHeader(title: "NETWORK CHECKS", detail: "ping: gateway → internet", palette: palette)
            NetworkPathView(store: store, palette: palette)
            NetHistogramView(
                net: netHistory,
                gateway: gatewayHistory,
                hasNet: net != nil,
                hasGateway: gateway != nil,
                netColor: palette.stateColor(net?.state ?? "blank", quiet: true),
                gatewayColor: palette.stateColor(gateway?.state ?? "blank", quiet: true),
                palette: palette
            )
            HStack {
                Text(historyCaption(count, noun: "pings"))
                    .font(.system(size: 10))
                    .foregroundStyle(palette.faint)
                Spacer()
                Text(net != nil && gateway != nil ? "wide = internet · narrow = gateway"
                     : (net != nil ? "internet" : (gateway != nil ? "gateway" : "")))
                    .font(.system(size: 10))
                    .foregroundStyle(palette.faint)
            }
        }
    }
}

struct OtherRowsView: View {
    let rows: [LmonMetric]
    let palette: LmonPalette

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            SectionHeader(title: "OTHER", detail: "additional columns", palette: palette)
            ForEach(rows) { metric in
                HStack(spacing: 6) {
                    Text(metric.stateGlyph)
                        .font(.system(size: 11))
                        .foregroundStyle(palette.stateColor(metric.state, quiet: true))
                        .frame(width: 10, alignment: .leading)
                    Text(metric.labelText)
                        .font(.system(size: 12, weight: .semibold))
                    Spacer()
                    Text(metric.displayValue)
                        .font(.system(size: 12))
                        .foregroundStyle(palette.stateColor(metric.state, quiet: true))
                        .monospacedDigit()
                }
            }
        }
    }
}

// MARK: - Popup

struct PopupView: View {
    @ObservedObject var store: MonitorStore
    @Environment(\.openSettings) private var openSettings
    @Environment(\.colorScheme) private var colorScheme
    @State private var escapeMonitor: Any?
    @State private var hostWindow: NSWindow?
    @State private var contentHeight: CGFloat = 0

    private let popupWidth: CGFloat = 420

    private var palette: LmonPalette { LmonPalette(dark: colorScheme == .dark) }

    private var summaryColor: Color {
        if store.criticalCount > 0 { return palette.crit }
        if store.warningCount > 0 { return palette.warn }
        return palette.quietOk
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            header

            if store.rows.isEmpty {
                errorView
            } else {
                verdict

                if let issue = store.genericIssue {
                    GenericAttentionCard(metric: issue, palette: palette)
                }

                if store.cpuAlertShown, let issue = store.primaryIssue {
                    CPUAttentionCard(metric: issue, store: store, palette: palette)
                } else if !store.cpuRows.isEmpty {
                    CPUBlockView(store: store, palette: palette)
                }

                storageBlock
                networkBlock

                if !store.otherRows.isEmpty {
                    OtherRowsView(rows: store.otherRows, palette: palette)
                }
            }

            footer
        }
        .padding(16)
        .frame(width: popupWidth)
        .background(palette.background)
        .foregroundStyle(palette.text)
        .background(
            GeometryReader { proxy in
                Color.clear.preference(key: PopupHeightKey.self, value: proxy.size.height)
            }
        )
        .background(
            WindowAccessor { window in
                hostWindow = window
                if let window, contentHeight > 0 {
                    applyWindowHeight(window, contentHeight)
                }
            }
        )
        .onPreferenceChange(PopupHeightKey.self) { height in
            contentHeight = height
            if let hostWindow {
                applyWindowHeight(hostWindow, height)
            }
        }
        .onAppear {
            guard escapeMonitor == nil else { return }
            escapeMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { event in
                guard event.keyCode == 53 else { return event }
                guard let window = NSApp.keyWindow, window.title.isEmpty else { return event }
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

    private func applyWindowHeight(_ window: NSWindow, _ height: CGFloat) {
        let targetHeight = min(max(height, 120), 820)
        guard abs(window.contentLayoutRect.height - targetHeight) > 0.5 else { return }
        let top = window.frame.maxY
        window.setContentSize(NSSize(width: popupWidth, height: targetHeight))
        window.setFrameOrigin(NSPoint(x: window.frame.origin.x, y: top - window.frame.height))
    }

    private var header: some View {
        HStack(spacing: 6) {
            Text(store.summaryGlyph)
                .font(.system(size: 11))
                .foregroundStyle(summaryColor)
            Text("lmon")
                .font(.system(size: 17, weight: .semibold))
            Text("SYSTEM PULSE")
                .font(.system(size: 10, weight: .semibold))
                .tracking(1.2)
                .foregroundStyle(palette.muted)
            Spacer()
            Text(store.sampleTime)
                .font(.system(size: 11))
                .foregroundStyle(palette.faint)
        }
    }

    private var verdict: some View {
        HStack(alignment: .firstTextBaseline, spacing: 6) {
            Text(store.summaryGlyph)
                .font(.system(size: 15))
                .foregroundStyle(summaryColor)
            Text(store.summaryTitle)
                .font(.system(size: 20, weight: .bold))
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 4)
            Text(store.summaryDetail)
                .font(.system(size: 10))
                .foregroundStyle(palette.muted)
                .multilineTextAlignment(.trailing)
        }
    }

    @ViewBuilder
    private var storageBlock: some View {
        let memo = store.metric("M")
        let swap = store.metric("S")
        let disk = store.metric("U")
        if memo != nil || swap != nil || disk != nil {
            VStack(alignment: .leading, spacing: 6) {
                SectionHeader(title: "MEMORY & STORAGE", detail: "RAM · swap · root disk", palette: palette)
                HStack(alignment: .top, spacing: 7) {
                    if let memo {
                        StorageCardView(label: "RAM", note: "used", metric: memo,
                                        hideValue: false, palette: palette)
                    }
                    if let swap {
                        StorageCardView(label: "Swap", note: "on disk", metric: swap,
                                        hideValue: false, palette: palette)
                    }
                    if let disk {
                        StorageCardView(label: "Disk", note: "root disk", metric: disk,
                                        hideValue: false, palette: palette)
                    }
                }
            }
        }
    }

    @ViewBuilder
    private var networkBlock: some View {
        if store.metric("N") != nil || store.metric("G") != nil {
            NetworkBlockView(store: store, palette: palette)
        }
    }

    private var errorView: some View {
        Text(errorText)
            .font(.system(size: 13))
            .foregroundStyle(store.errorMessage == nil ? palette.muted : palette.crit)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.vertical, 2)
    }

    private var footer: some View {
        VStack(spacing: 8) {
            Rectangle()
                .fill(palette.separator)
                .frame(height: 1)
            HStack(spacing: 8) {
                Text("Esc · close")
                    .font(.system(size: 10))
                    .foregroundStyle(palette.faint)
                Spacer()
                Button("Settings…") {
                    NSApp.activate(ignoringOtherApps: true)
                    openSettings()
                }
                .buttonStyle(.plain)
                .font(.system(size: 11))
                .foregroundStyle(palette.muted)
                Button("Quit") { NSApp.terminate(nil) }
                    .buttonStyle(.plain)
                    .font(.system(size: 11))
                    .foregroundStyle(palette.muted)
                Button(store.missingBinary ? "Install guide →" : "Open lmon…") {
                    store.openTerminal()
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.small)
            }
        }
    }

    private var errorText: String {
        if store.missingBinary { return "lmon helper is missing. Open the install guide to restore it." }
        if let error = store.errorMessage { return "lmon: \(error)" }
        return "lmon: waiting for first sample"
    }
}

// MARK: - Settings

struct SettingsView: View {
    @ObservedObject var store: MonitorStore

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            VStack(alignment: .leading, spacing: 5) {
                Text("Bar").font(.headline)
                Text("Indicators (items)")
                TextField("CMNU", text: $store.items)
                    .font(.system(.body))
                    .textFieldStyle(.roundedBorder)
                Text("One column letter per indicator. Default: CMNU (CPU, memory, network, disk) in the App Store build; CMNTU when CPU temperature is available.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            VStack(alignment: .leading, spacing: 5) {
                Text("Popup").font(.headline)
                Text("Columns (cols)")
                TextField("NGCLMUS", text: $store.columns)
                    .font(.system(.body))
                    .textFieldStyle(.roundedBorder)
                Text("Order of popup rows. Default: NGCLMUS (no CPU temperature in the App Store build) or NGCLMTUS. I/O wait is Linux-only in lmon, so it is not in the macOS defaults. CPU, memory/storage and network are grouped automatically; other columns appear under Other.")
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
