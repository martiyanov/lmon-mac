# lmon for macOS

A minimal macOS menu-bar companion for [lmon](https://github.com/martiyanov/lmon).

It reads `lmon --once --json` and shows quiet, five-segment gauges in the menu bar. Hover for one tooltip with every displayed indicator; click for the system pulse popup with recent history, a plain-language verdict and attention cards.

**Status: v0.2.0 (build 3) is Waiting for Review in the Mac App Store** (submitted 24 Dec 2026; App Store ID 6851254412). The public GitHub release is still v0.1.0; the 0.2.0 GitHub release has not been cut yet. Tested on macOS 27.3 (arm64) with Swift 6.4.4. Deployment target is macOS 14. Universal arm64 + x86_64.

![lmon menu-bar popup](docs/popup.png)

## What works

- menu-bar gauges for any number of lmon columns from `items` (default `CMNU` in the App Store build; `CMNTU` when CPU temperature is available);
- **lmon 1.57.4 is bundled inside the app** as a universal arm64 + x86_64 helper — no separate Homebrew/CLI install is needed;
- **one** hit target and **one** hover tooltip for the entire group: `CPU: 34% (ok) · MEM: 71% (ok) — click for details`;
- click opens the calm **system pulse** popup:
  - top verdict: **All clear**, **Needs attention**; severity of the primary issue is shown as WARNING or CRITICAL;
  - CPU block with the current value, temperature/load when available, and a per-sample usage histogram;
  - **Memory & Storage**: RAM, Swap (`on disk`), Disk (`root disk`) as three compact tiles;
  - **Network Checks**: You → Gateway → Internet, plus a shared ping histogram with 150 / 300 ms limits;
  - a soft tinted **attention card** for the highest-severity issue, with a plain-language reason and the threshold;
  - history keeps the last **30** samples in memory for CPU usage, gateway and internet latency; each bar is one real sample;
  - other/custom columns (not part of the three groups) appear in a compact **Other** list;
  - missing sensor is `·` and no reply is `...`, not a fake zero;
  - a short error message explains failures; stale values are cleared.
- native macOS palette: `windowBackgroundColor` / `controlBackgroundColor` / `labelColor` / `separatorColor`, system accent; semantic green / orange / red; follows light and dark appearance;
- SF Pro for headings, explanations and buttons; numeric values use tabular digits; popup width 420 pt;
- `Esc` closes the popup; the footer has Settings…, Quit and **Open lmon…** (opens the full TUI in Terminal through a small `.command` file in `~/Library/Application Support/lmon-mac/`);
- Settings window (⌘,):
  - **Indicators (items)** — one column letter per bar indicator;
  - **Columns (cols)** — order of popup rows;
  - **Refresh** — 1–60 seconds, default 5 (each `lmon --once` run itself takes a few seconds);
- defaults: App Store build `items = CMNU`, `cols = NGCLMUS` (no C° because AppleSMC is blocked in the sandbox; I/O wait is Linux-only in lmon); non-sandbox `items = CMNTU`, `cols = NGCLMTUS`;
- settings are stored in `UserDefaults` for bundle id `com.martiyanov.lmon` and persist across launches;
- the app has no Dock icon (`LSUIElement`).

## Requirements

- macOS 14 or newer.
- No separate [lmon](https://github.com/martiyanov/lmon) install is needed: the app bundle contains lmon 1.57.4 in `Contents/Resources/lmon.app` (universal arm64 + x86_64 helper).
- The app prefers the bundled helper. For development (`swift run`) it falls back to `LMON_BIN`, `/opt/homebrew/bin`, `/usr/local/bin`, `/usr/bin`, and `~/.local/bin`. The same `--once --json --cols` contract as the Omarchy plugin is used.

## Install from GitHub Release

The public GitHub release is still v0.1.0: download `lmon-0.1.0-macOS-universal.zip` from [Releases](https://github.com/martiyanov/lmon-mac/releases), unzip it, drag `lmon.app` to `/Applications`, and open it.

The GitHub v0.1.0 build is **ad-hoc signed and not notarised**. On first launch Gatekeeper may block it: right-click `lmon.app` → **Open** → **Open** (on newer macOS: System Settings → Privacy & Security → **Open Anyway**). Do not disable Gatekeeper globally.

The Mac App Store version **0.2.0 (3)** was submitted for review on 24 Dec 2026 and is **Waiting for Review**. The earlier 0.1.0 (1) submission was rejected by an automated entitlement check (`com.apple.security.network.server` on the main app). The main app is now App Sandbox only; the nested helper keeps `network.client` + `network.server` for ICMP echo replies from `/sbin/ping` (no listening sockets). Details and the review reply are in [AppStore/README.md](AppStore/README.md).

## Build and run

```sh
./Scripts/build-app.sh
open dist/lmon.app
```

`package-release.sh` builds the app, zips `lmon.app` without AppleDouble entries and writes a matching `.sha256` file.

`build-app.sh` runs `Scripts/fetch-lmon.sh` (downloads the official lmon v1.57.4 darwin archives and verifies their SHA-256 checksums), builds the app for arm64 and x86_64 with `swift build --triple`, joins both app and lmon architectures with `lipo`, copies `Assets/AppIcon.icns`, builds `dist/lmon.app` with the accessory-app plist, and ad-hoc signs it. For development you can run `swift run LmonMac` directly (it needs `lmon` on PATH in that case).

The app reads `--once --json --no-hints --no-config --cols <items + cols>` every 5 seconds by default. A valid JSON body is accepted even when lmon exits non-zero because of warnings/criticals.

## Design notes

- normal state is quiet: muted values, small semantic status marks; only a threshold crossing becomes an attention card;
- the attention card uses a soft tint of the semantic colour (not a solid loud fill), with a thin border; the top verdict is a calm status word, and the culprit is named once in the card;
- state is never carried by colour alone — ● ok, ◆ warning, ▲ critical, ○ no data;
- each chart bar is one real sample; the axis expands when a ping exceeds the critical limit;
- no dashboard, no tabs, no settings inside the popup; settings live in the Settings scene.

The design was reviewed independently by GPT (Codex CLI, `gpt-5.6-sol`, reasoning high): the final verdict was **GO** after fixing P0 metadata/visual issues. See [AppStore/DESIGN-REVIEW-2026-12-24.md](AppStore/DESIGN-REVIEW-2026-12-24.md).

## Known limits / next steps

- the public GitHub release is still v0.1.0 (ad-hoc signed, not notarised); the 0.2.0 GitHub release is not cut yet;
- Mac App Store 0.2.0 (3) is Waiting for Review (submitted 24 Dec 2026); the App Store build runs sandboxed and omits C° (and Linux-only I/O wait) by default;
- only Esc and mouse are wired in the popup; keyboard row navigation is not implemented;
- one display's menu bar only; multi-display and menu-bar overflow behaviour are untested;
- next: a second screenshot showing the real menu-bar gauges and tooltip, and a 0.2.0 GitHub release after App Review.
