# Changelog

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
