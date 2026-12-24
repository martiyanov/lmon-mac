# Changelog

## 0.2.0 — 2026-12-24

Calm/attention redesign from the Omarchy lmon plugin v1.6.1, plus App Store review fixes.

- popup: **All clear / Needs attention** verdict; WARNING or CRITICAL severity in the attention card; tinted card with a plain-language reason and threshold instead of a solid loud fill;
- CPU block with current value and a per-sample usage histogram; RAM · Swap · Disk tiles; You → Gateway → Internet check with a shared ping histogram and 150 / 300 ms limits; compact Other list for custom columns;
- last **30 in-memory samples** for CPU, gateway and internet latency; no history is persisted or sent;
- native macOS palette (window/control/label/separator system colours, system accent), SF Pro for text/headings/buttons, tabular digits for values; popup expanded to 420 pt and resized to content height;
- larger secondary text and stronger contrast; no duplicated "Swap usage is high" headline; the primary issue's value stays visible in its tile/route;
- removed the custom × (Esc / outside click close the popover); `lmon →` became `Open lmon…`; `load avg`, `wide = internet · narrow = gateway`;
- bundled lmon updated from 1.57.3 to **1.57.4**;
- App Store defaults: `items = CMNU`, `cols = NGCLMUS` (no C°; I/O wait is Linux-only); non-sandbox: `CMNTU` / `NGCLMTUS`;
- **Mac App Store:** 0.1.0 (1) was rejected by an automated entitlement check for `com.apple.security.network.server` on the main app. Main app is now App Sandbox only; the nested helper keeps sandbox + network.client + network.server for ICMP echo replies from `/sbin/ping` (no listening socket). Explanation sent to App Review and added to Notes.
- **Open lmon…** now launches the **bundled** helper (`Contents/Resources/lmon` / App Store nested helper), not `lmon` from PATH; the `.command` file is rewritten on every use, and the sandbox build passes `--no-config`. The TUI now works without a separate lmon install.
- **Mac App Store:** build 0.2.0 (4) submitted 24 Dec 2026 at 10:55 AM (submission `b3c7de32-3212-4896-8ecb-d6599e1c9c93`); status Waiting for Review. Build 3 was withdrawn to ship the bundled-TUI fix. App Store description, promotional text and 1440×900 screenshot updated; screenshot uses the App Store configuration (no C°, 30 samples). GPT design review final verdict: GO.

## 0.1.0 — 2026-12-23

First public macOS release.

- menu-bar gauges with a single hit target and a single hover tooltip;
- click opens the single-column, colour-first mini-lmon popup (8 segments);
- bundled universal lmon 1.57.3 helper (arm64 + x86_64), no CLI install needed;
- universal arm64 + x86_64 app binary;
- Settings: bar indicators, popup columns, refresh interval;
- all eight standard metrics in the popup by default (NET GTW CPU RUN MEM C° DSK SWP);
- warnings / critical summary, no-sensor and no-reply handling;
- `Esc` closes the popup; Settings has a Quit button;
- `lmon →` opens the full TUI in Terminal;
- app icon; no Dock icon;
- **Mac App Store:** 0.1.0 build 1 submitted for review on 23 Dec 2026 (App Store ID 6851254412, Waiting for Review). App Store build uses App Sandbox + nested `lmon.app` helper; default `columns` omit C° because AppleSMC is blocked in the sandbox.

Known limits: ad-hoc signed (not notarised yet), so Gatekeeper needs a right-click → Open note; keyboard row navigation and multi-display layout are not tested. Mac App Store steps and the Windows version remain in the lmon backlog.
