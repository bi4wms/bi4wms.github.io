---
title: "OASIS-ERIS 8-Channel IEPE DAQ - Part 6: Wi-Fi as a Second Serial Port, and the V1.0 Release"
date: 2026-12-08 12:00:00 +0800
description: "Making TCP fully reuse the serial command handler, parsing the EVERY acquisition parameters exactly, swapping in the real board photo, and packaging firmware, host software, manual and factory image as V1.0."
categories: [Projects, OASIS-ERIS]
tags: [iepe, oasis, wifi, tcp, scpi, oasis-eris, release]
layout: post
toc: true
comments: true
image: /assets/img/oasis-eris/06-board-bi4wms.png
permalink: /posts/oasis-06-tcp-and-v1-release/
series: "OASIS-ERIS 8-Channel IEPE DAQ - Replication and Improvement"
series_no: 6
series_total: 6
---

<div class="bi-series">
  <p class="bi-series-name">OASIS-ERIS 8-Channel IEPE DAQ · Replication &amp; Improvement</p>
  <p class="bi-series-nav">Part 6 of 6 · <a href="/posts/oasis-05-wifi-http-to-tcp/">← Previous</a> · <a href="/tags/oasis/">Series index</a> · <a href="/products/">Project page</a> · <a href="https://github.com/bi4wmslabs/BI4WMS-DAQ" target="_blank" rel="noopener">Source ↗</a></p>
</div>

> Part 5 stopped at a failed TCP acquisition: Wi-Fi worked and HTTP download worked, but over TCP the host could only send an acquisition command and still got `Acquisition failed`. This part closes that out completely — not with a patch, but by making TCP reuse the entire serial command handler, so the host behaves identically over Wi-Fi and over a USB cable. Then acquisition parameters, the host board photo, the manual, the delivery bundle and the factory image are all wrapped up as V1.0.

The end includes a hardware verification checklist for this evening. Firmware and host software are built; the final on-board check is still to come.

## 1. First, Nail Down the Root Cause: Official TCP Is a Half-Product

Before touching code I fixed the diagnosis. `HandleTcpClient()` hard-codes exactly three commands:

```
*IDN?
CONF:SPARAM?
ACQ:SAMPLE?
```

Everything else returns `ERR: Unknown command`. The serial side, `HandleSerialCommand()`, supports about twenty: device info, parameter reads/writes, voltage range, oversampling, buzzer, identify, reboot, Wi-Fi on/off, file deletion and SCPI frames. The "In development: TCP over Wi-Fi" note on the site was literal — the acquisition path worked, device management was never done.

Here is the failure scene from before the fix:

![Before the fix: host in TCP mode reports Acquisition failed](/assets/img/oasis-eris/05-tcp-fail.png)

Figure 1. Before the fix: host in TCP mode reports `Acquisition failed`.

The `ACQ:SAMPLE:EVERY:10000.0,1000.0,1,1,1,1,1,1,1,1` the host sent simply does not exist in the firmware source; TCP returned `ERR: Unknown command` and acquisition failed.

## 2. The Approach: Let TCP Reuse the Serial Command Handler

The idea was clear: do not build a second implementation. Let the TCP server hand received commands straight to `HandleSerialCommand()`, so anything serial can do, TCP can do. Two engineering obstacles stood in the way.

**Obstacle one: output redirection.** Serial output goes through `SerialWriteRaw()`, whose first line is a `HasActiveSerialHost()` check — with no USB host and no port open, command responses are silently dropped. That is exactly the typical TCP case. The fix was a global "current TCP client socket" variable, `g_tcp_active_client_fd`. `SerialWriteRaw()` checks it: if there is an active TCP client, `send()` the data to that socket, while keeping the USB CDC mirror so local debugging still shows logs.

**Obstacle two: acquisition data return.** Serial acquisition relies on USB MSC — the user reads files off the TF card. TCP cannot do that. The existing `HandleTcpSampleQuery()` binary-block return was kept (SCPI binary block: `#<digits><length><data>`): acquisition commands take this path and push data straight to the host; every other command is forwarded to the serial handler.

The rewritten `HandleTcpClient()` flow: acquisition commands → binary-block return; all others including SCPI frames and `OASIS.*` functional commands → `HandleSerialCommand()`; set and clear the global socket on entry and exit so the redirection target stays correct.

That build was 1,114,480 bytes, MD5 `626431cf...`. It compiled cleanly, and the binary was checked to contain the TCP fallback logs, `SYST:*`/`OASIS.*`/`EVERY:` handling, HTTP and Wi-Fi diagnostics.

## 3. Does the Host Need Changes? No — the Firmware Aligns to the Host

This was the question that determined the workload. The conclusion splits into two categories:

| Function | Host command | Firmware response | Host change needed |
|---|---|---|---|
| Device info | `OASIS.Info()` / `OASIS.RawInfo()` | multi-line device info | No |
| Device name / parameters | `SYST:INFO ...` / `OASIS.SetSamplingParams()` | `[OASIS] OK` / `OK` | No |
| Buzzer / identify / reboot / Wi-Fi | `OASIS.Mute()` / `SYST:IDENT` / `SYST:REBOOT` | `OK` | No |
| Read sampling params | `CONF:SPARAM?` | `SPARAM,...` | No |
| Acquisition | `ACQ:SAMPLE:EVERY:...` | acquires; parameters need exact parsing | No |

The key point: the host API was designed for a complete command set all along, sending `OASIS.Info()`, `SYST:INFO`, `CONF:SPARAM?` and expecting `OK` / `SPARAM,` responses. It failed before only because firmware TCP accepted three commands and errored on the rest. Now that firmware reuses the serial handler plus output redirection, all those acks line up — the firmware aligns to the host, not the other way around. So device info, parameter reads/writes and control need zero host changes.

## 4. Parsing EVERY Exactly: Interface Settings Actually Take Effect

The only remaining weak spot was acquisition parameters. The host sent ten arguments:

```
ACQ:SAMPLE:EVERY:10000.0,1000.0,1,1,1,1,1,1,1,1
```

Official 4.3.2 uses `ACQ:SAMPLE?<13 arguments>`. The first version of the fix discarded these ten and used the device's stored values — acquisition succeeded without an error, but the duration and sample rate set in the UI might not have applied. That is not "fully equivalent to serial".

With no newer API source available (the exe packages the official 4.3.2 API — confirmed by unpacking the PyInstaller PYZ archive), I inferred the format from the values: `10000.0, 1000.0, 1×8` means sample count 10000, sample rate 1000 Hz, and eight channel range IDs (the API uses 1–5, with 2.5 V = 1). 10000 points ÷ 1000 Hz = 10 seconds, matching the UI setting exactly.

So I extended `ParseTcpSampleQuery()` with a ten-argument branch: when the count exceeds 6000, convert to seconds as count ÷ sample rate, normalize each of the eight range IDs through `NormalizeRangeIndex()`; keep the official 13/14-argument format compatible, and fall back to stored values only when nothing is recognized. During acquisition the CDC log prints the effective parameters for confirmation:

```
[OASIS] TCP: params t=10.000s f=1000Hz ranges=[1,1,1,1,1,1,1,1] ovr=0 trig=0
```

So the 10 seconds, 1000 Hz and eight-channel 2.5 V ranges set in the UI now genuinely apply, with zero host changes. Firmware: 1,115,248 bytes, MD5 `415ab289...`.

## 5. Giving the Host Our Own Board Photo

The hardware is my BI4WMS-DAQ (8Ch-IEPE-DAQ-revB), but the host kept showing the official OASIS-ERIS board photo after connecting. Time to replace it.

![BI4WMS-DAQ revB board photo, now used in the host](/assets/img/oasis-eris/06-board-bi4wms.png)

Figure 2. BI4WMS-DAQ revB board photo, now used in the host.

I scaled this photo to 500×496 and replaced `ui/resources/boards/OASIS-ERIS.png` (original kept as `.bak`). The bilingual UI stayed: the `中文/EN` button in the status bar switches languages. The previous host interface looked like this:

![Previous host interface: serial mode, device info, acquisition configuration](/assets/img/oasis-eris/06-host-ui.png)

Figure 3. Previous host interface: serial mode, device info and acquisition configuration.

Packaging hit one snag: the original build script aborted at "Building single-file exe" because PyInstaller writes INFO lines to stderr and PowerShell's `$ErrorActionPreference="Stop"` treated them as errors. Bypassing the script and calling PyInstaller directly worked. The single-file exe is 105 MB, MD5 `62246cf9...`, and the board image inside verified as the new one.

## 6. Delivery Bundle: Manual, Sources and Factory Image

Everything below is published at **[github.com/bi4wmslabs/BI4WMS-DAQ](https://github.com/bi4wmslabs/BI4WMS-DAQ)** — firmware source, host software source, the compiled `firmware.bin`, the factory flashing image and the manuals. The README uses the BI4WMS-DAQ board photo as its header; that repository is the canonical home for the release.

A 13-chapter product and host manual (Markdown + Word) was written alongside, covering hardware interfaces, both connection modes, acquisition parameters, HTTP download, OTA upgrade, SCPI command reference, data formats and WAV conversion, and troubleshooting. Another conversion trap: angle-bracket text like `<device name>` and `<points>` was eaten by the XML parser as tags; rewriting those with plain wording cleared verification.

The delivery folder ended up with:

- `firmware.bin` — the V1.0 custom firmware for OTA upgrade
- `OASIS-Control-Panel.exe` — bilingual host software with the real board photo
- `BI4WMS-DAQ-使用手册.docx / .md` — product and host manual
- firmware source and host source archives
- factory package for the official flashing tool
- release notes and an MD5 checksum table

The factory package uses the official layout: `bootloader@0x0`, `partition-table@0x8000`, `ota_data_initial@0xf000`, `app@0x20000`. The release notes describe two upgrade paths: use the full factory package for a blank board or recovery; for a board already running OASIS, copy `firmware.bin` to the root of an exFAT TF card, eject safely, and it upgrades by OTA on reboot.

All three firmware builds are traceable by size and MD5: stack-overflow fix 1,114,176 (`5c87620f...`) → full TCP 1,114,480 (`626431cf...`) → exact EVERY parsing 1,115,248 (`415ab289...`).

## 7. What to Verify on the Board Tonight

The firmware and host software are built, but the final hardware verification is not done — that waits until this evening when the board is connected, upgraded to V1.0 and driven by the latest host. Checklist:

1. **OTA upgrade** — put `firmware.bin` in the TF card root, eject safely, reboot; the version becomes `v4.3.2-http` and the file becomes `firmware.applied`.
2. **Wi-Fi hotspot** — `BI4WMS-DAQ-<device name>` appears automatically on boot, password `Vibration`, 15 dBm.
3. **HTTP download** — open `http://192.168.4.1/`, list files and download one without a reboot.
4. **TCP host** — connect to `192.168.4.1:5025`; device info, parameter edits and buzzer/identify/reboot all work as over serial.
5. **TCP acquisition** — acquire 10 s / 1000 Hz / 8 channels at 2.5 V; check the CDC log shows `TCP: params t=10.000s f=1000Hz ranges=[1,1,1,1,1,1,1,1]`, confirming parameters applied and data returned.
6. **Board photo** — after connecting, the board image area shows the BI4WMS-DAQ photo.

Results will be filled in after tonight's check. If any item fails, the manual's troubleshooting chapter maps each key path to a diagnostic log line.

This closes the OASIS-ERIS replication series. *End.*

## Prototyping Support

This board was prototyped and assembled with support from JLCPCB. If you also want to prototype your own project, register through [https://jlcpcb.com/hk?from=BI4WMS](https://jlcpcb.com/hk?from=BI4WMS).
