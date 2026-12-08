---
title: "OASIS-ERIS 8-Channel IEPE DAQ - Part 5: From Missing Hotspot to HTTP Download, and a TCP Failure"
date: 2026-12-08 09:00:00 +0800
description: "The Wi-Fi hotspot that refused to appear, the HTTP server that rebooted the board on every browser visit, four screenshots that finally proved HTTP download worked — and the TCP acquisition failure that surfaced next."
categories: [Projects, OASIS-ERIS]
tags: [iepe, oasis, exfat, wifi, http, tcp, oasis-eris]
layout: post
toc: true
comments: true
image: /assets/img/oasis-eris/05-http-browser.png
permalink: /posts/oasis-05-wifi-http-to-tcp/
series: "OASIS-ERIS 8-Channel IEPE DAQ - Replication and Improvement"
series_no: 5
series_total: 6
---

<div class="bi-series">
  <p class="bi-series-name">OASIS-ERIS 8-Channel IEPE DAQ · Replication &amp; Improvement</p>
  <p class="bi-series-nav">Part 5 of 6 · <a href="/posts/oasis-04-connection-verification/">← Previous</a> · <a href="/tags/oasis/">Series index</a> · <a href="/products/">Project page</a></p>
</div>

> Part 4 ended at an awkward place: after switching the TF card to exFAT, USB-CDC worked and acquisition, USB storage and board renaming all passed — but Wi-Fi was still the loose end. The boot log said Wi-Fi was on, yet no hotspot appeared. This part closes that gap, hits a "browser visit reboots the board" trap along the way, and finally proves HTTP download with four screenshots. Then, just as things settled, a new problem appeared: TCP acquisition from the host failed.

This is a chronological debugging record. Every on-site screenshot is kept with its caption — evidence, not illustration.

## 1. The First Suspect: NVS Residue Left by WLED

The natural first suspicion: I had flashed WLED onto this board earlier to verify the hardware, and WLED writes Wi-Fi configuration into NVS. After flashing the official firmware over it, could leftover NVS state have turned Wi-Fi off?

The official source did contain a suspicious detail: the AP SSID is built by `RebuildApSsid()` as `OASIS-ERIS v.1.0 - <device name>`, with `UNSET` when no name is set, and startup reads a Wi-Fi on/off flag from NVS — on a board that once ran WLED, that state was unknown.

So I changed two things: the SSID prefix became my own `BI4WMS-DAQ-`, keyed by device name so multiple boards would not collide; and Wi-Fi became on by default, stored under a brand-new NVS key `wifi2` to bypass the stale `wifi=0`. Power was set to medium, not maximum.

## 2. Two Builds, Dozens of Reboots, One Hotspot

That did not fix it. I flashed both custom builds and, across two versions and dozens of power cycles, each hotspot appeared exactly once — one of those times it disappeared again right after I connected.

The decisive control experiment: I flashed the stock official firmware with the official factory tool, and the hotspot was still almost impossible to find. But flashing WLED produced `WLED-AP` reliably every single time. The board carries an ESP32-S3FN8; if the RF or power supply were bad, WLED could not be this stable.

The conclusion was clear: the hardware was fine, the problem was in the official firmware's Wi-Fi initialization. Since no reliable cause could be found in that code, I rewrote the whole section following WLED's stable approach, as requested.

## 3. Rewriting Wi-Fi Initialization the WLED Way

The rewrite targeted the root cause — an unstable initialization flow:

- **Persistent netif and driver** — no repeated create/destroy, avoiding a state machine that gets confused after many reboots.
- **Power saving off** — `esp_wifi_set_ps(WIFI_PS_NONE)`; in SoftAP mode, power-save policies tend to starve beacons.
- **Medium power** — `esp_wifi_set_max_tx_power(60)`, i.e. 15 dBm, not maximum.
- **IDF NVS storage off** — `cfg.nvs_enable = 0`; I manage the on/off state myself, cutting off WLED residue entirely.
- **Explicit DHCP** — the AP service is started manually instead of relying on default timing.
- **Startup read-back** — SSID / channel / power / MAC and TX power are logged so the result can be checked directly.

The rewrite was based on the previous build that already had the HTTP file server, so Wi-Fi and HTTP were one line of changes. After recompiling and flashing, the hotspot finally came up reliably. Here is the boot log:

![Serial log: WiFi AP verify, AP started, TCP server 5025, HTTP server, Finished booting](/assets/img/oasis-eris/05-wifi-ap-started.png)

Figure 1. Serial log with WiFi AP verify, AP started, TCP server 5025, HTTP server, Finished booting.

The key lines read:

```
[OASIS] WiFi AP verify: SSID='BI4WMS-DAQ-NO.1', ch=1, auth=4
[OASIS] WiFi AP MAC: 90:DA:72:66:43:F1
[OASIS] WiFi TX power: 60 (x0.25dBm)
[OASIS] WiFi AP started. IP: 192.168.4.1
[OASIS] TCP Server listening on port 5025
[OASIS] HTTP file server listening on http://192.168.4.1/
[OASIS] Finished booting.
```

The SSID became `BI4WMS-DAQ-NO.1` from the device name, power was 60 (15 dBm), and all three services — AP, TCP and HTTP — were up. This time it was really running.

## 4. Hotspot Connects, Ping Works, Browser Visit Reboots the Board

Just as I thought it was done, a new trap appeared: the hotspot connected, ping worked, the board booted normally — but typing `192.168.4.1` into a browser rebooted it immediately.

The reasoning was direct: ping stayed healthy, so Wi-Fi and the TCP/IP stack were fine; a browser visit rebooted it, so the crash had to be inside HTTP request handling. Looking through `oasis_http.ipp`, several high-risk factors stacked up:

- the HTTP task stack was only **8192 bytes**;
- `HttpHandleClient` put a 2048-byte request buffer on the stack, plus a 4096-byte transmit buffer on the send path;
- `HttpFormatSize` used floating-point `snprintf` — newlib float formatting is extremely stack-hungry on ESP32;
- plus `std::string` concatenation.

Listing the directory in a single task could easily push peak stack usage beyond 8 KB. With `CANARY=y` in sdkconfig, a stack overflow means an immediate panic reboot — exactly matching "browser visit reboots the board".

So I hardened it: HTTP task stack **8 KB → 20 KB**; request and transmit buffers moved off the stack into static storage (safe for a single serial task); file sizes formatted with integer math instead of float; `snprintf` return values clamped in `HttpSendHeader` to prevent a potential overrun; and diagnostic logs added (`HTTP request:` / `build index` / `index built` / `index sent`) to pinpoint the exact step next time.

That build was 1,114,176 bytes, MD5 `5c87620f...`. Before flashing it was still a theoretical fix, unverified on hardware — the diagnostic logs were there precisely so verification would be unambiguous.

## 5. Four Screenshots This Morning: HTTP Download Finally Works

The four screenshots reported this morning settled every inference above at once.

First the overall scene: the hotspot list shows `BI4WMS-DAQ-NO.1`, the browser at `192.168.4.1` lists files from the TF card root, and on the left the host connects over COM17 serial and reads device information.

![Hotspot BI4WMS-DAQ-NO.1, browser file list and host serial connection together](/assets/img/oasis-eris/05-http-browser.png)

Figure 2. Hotspot BI4WMS-DAQ-NO.1, browser file list and host serial connection on one screen.

In Figure 2 the browser lists 9 files, 1.1 MB total, including `OASIS.ID`, `firmware.applied.bin`, `man_Sample_0.OASISraw/.OASISmeta` and `123.h5`, each with a Download link. The HTTP file server genuinely worked.

Then the serial-side evidence:

![Serial log: HTTP request GET /, index built, index sent, then Finished booting](/assets/img/oasis-eris/05-http-log.png)

Figure 3. Serial log showing HTTP request GET /, index built, index sent, then Finished booting.

In Figure 3 the diagnostic logs appear in the expected order:

```
[OASIS] HTTP request: GET /
[OASIS] HTTP: build index (mount SD)...
[OASIS] HTTP: index built, sending.
[OASIS] HTTP: index sent.
[OASIS] Finished booting.
```

`index sent` was followed by a healthy board and page — no more reboot. The stack-overflow trap was confirmed fixed. At this point the two problems that had haunted me for days — Wi-Fi hotspot and HTTP download — were both closed.

## 6. But TCP Acquisition from the Host Failed

No sooner had I relaxed than the fourth screenshot put a new problem on the table.

![Host in TCP mode reports Acquisition failed while the serial console writes ADC registers normally](/assets/img/oasis-eris/05-tcp-fail.png)

Figure 4. Host in TCP mode reports Acquisition failed while the serial console writes ADC registers normally.

Figure 4 contains a striking contradiction: the host log shows it sent the acquisition command

```
Sent ACQ:SAMPLE:EVERY:10000.0,1000.0,1,1,1,1,1,1,1,1
[GUI] Acquisition failed.
```

yet the serial console shows ADC registers being written successfully — sample rate 1000, range 0x03, oversampling x1 all went in. So the pre-acquisition parameter setup ran, but the acquisition command itself was not recognized.

Reading the source again exposed two causes:

1. **Official TCP only accepts three commands.** `HandleTcpClient()` in `oasis_network_runtime.ipp` hard-codes `*IDN?`, `CONF:SPARAM?` and `ACQ:SAMPLE?`; everything else returns `ERR: Unknown command`. The serial handler `HandleSerialCommand()` supports about twenty — device info, parameter reads/writes, voltage range, oversampling, buzzer, identify, reboot, Wi-Fi on/off, file deletion, SCPI frames. The site's "In development: TCP over Wi-Fi" note was literal: the main acquisition path worked, device management did not.
2. **`ACQ:SAMPLE:EVERY:` does not exist anywhere in the firmware source.** In other words, the host/API version is newer than the firmware and the protocol has evolved. The ADC register writes in the screenshot were only setup steps, not proof that the acquisition command was recognized.

So Part 5 stops here: Wi-Fi and HTTP are working, and the cause of the TCP acquisition failure is pinned down. How TCP becomes fully equivalent to serial, how the 10-second / 1000 Hz settings actually take effect, how the host gets my own board photo, and how everything is packaged as a V1.0 release — that is Part 6.

*To be continued in Part 6.*

## Prototyping Support

This board was prototyped and assembled with support from JLCPCB. If you also want to prototype your own project, register through [https://jlcpcb.com/hk?from=BI4WMS](https://jlcpcb.com/hk?from=BI4WMS).
