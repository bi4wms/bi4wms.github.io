---
title: "OASIS-ERIS 8-Channel IEPE DAQ - Part 4: Connection Restored and Function Checks"
date: 2026-12-02 08:00:00 +0800
description: "After the TF card was formatted as exFAT, the USB-CDC port finally connected. Default acquisition, waveform display, USB mass storage and board renaming all worked; Wi-Fi remained the loose end."
categories: [Projects, OASIS-ERIS]
tags: [iepe, oasis, exfat, usb-msc, wifi, oasis-eris]
layout: post
toc: true
comments: true
image: /assets/img/oasis-eris/04-connect-info.png
permalink: /posts/oasis-04-connection-verification/
series: "OASIS-ERIS 8-Channel IEPE DAQ - Replication and Improvement"
series_no: 4
series_total: 4
---

<div class="bi-series">
  <p class="bi-series-name">OASIS-ERIS 8-Channel IEPE DAQ · Replication &amp; Improvement</p>
  <p class="bi-series-nav">Part 4 of 4 · <a href="/posts/oasis-03-bring-up-debugging/">← Previous</a> · <a href="/tags/oasis/">Series index</a> · <a href="/products/">Project page</a></p>
</div>

> Part 3 ended at the exact moment the TF card had been formatted as exFAT, with verification still pending. This part picks up there: the host connected, the default acquisition path produced data, the capture landed on the board's USB drive, and the board name could be changed. One loose end remained — the boot log said Wi-Fi was up, but no hotspot appeared.
This is a verification record, not a calibration report. I only checked whether the functions that had been blocked before now worked. Where a screenshot or log line is available, I kept it; where the board only reported success internally, I say so explicitly.

## 1. exFAT and the Connection That Finally Worked

The first check was deliberately simple: power-cycle the board, open the host software again, and connect to the runtime CDC port. This time COM17 was accepted and the device information came back immediately.

![OASIS control panel connected on COM17, device information loaded](/assets/img/oasis-eris/04-connect-info.png)

The panel reported:

- Board architecture: `OASIS-ERIS`
- Hardware version: `1.0`
- Firmware version: `v4.3.2`
- Installed ADC: `AD7606C-18 (18-bit resolution)`
- Device name at this point: `UNSET`

That settled the question left open in part 3. With the TF card formatted as exFAT, `InitSdCard()` no longer entered the failure path, `SetupSerial()` was reached, and the host could finally see the CDC port. The "silent serial console" was not a flashing failure and not a dead ADC — it was an SD-format check aborting before USB CDC existed.

## 2. Default Acquisition and the Eight Waveform Traces

I did not change any acquisition parameters for the first pass. The stored defaults were loaded from the device: 1.000 s sampling time, 1000 Hz sample rate, x1 oversampling, and 5 V range on all eight channels.

The acquisition completed without an error. The waveform window opened automatically and drew CH1 through CH8.

![Eight-channel waveform window after a default 1 s acquisition](/assets/img/oasis-eris/04-waveforms.png)

The traces sit around 22.8–23.2 µV on the plot. With no reference signal connected, I would not read anything into the absolute value. What this confirms is narrower but useful: the ADC configuration commands, sampling loop, host transfer, and plotting path are all alive. The data path from the board to the screen works.

## 3. The TF Card Enumerates as a USB Drive

During acquisition the log reported `USB MSC storage now owned by app (stat)`. After the run, the board also appeared in File Explorer as `OASIS-43F0 (J:)`.

![File Explorer showing OASIS-43F0 with OASIS.ID, meta and raw capture files](/assets/img/oasis-eris/04-usb-msc.png)

The capture folder contained:

- `OASIS.ID`
- `2026-12-01-22.06.42.OASISmeta`
- `2026-12-01-22.06.42.OASISraw` (18 KB)

This is the practical reason the exFAT requirement matters. It is not just a boot-time gate invented by the firmware: the acquisition files are written to the TF card and then handed to the PC as a mass-storage device. FAT32's 4 GB single-file ceiling would have become a real problem at higher rates and longer runs.

## 4. What the Debug Log Actually Said

The host debug panel showed the whole sequence in one place. I copied the relevant lines here rather than paraphrasing them:

```text
[GUI] Connecting to device and reading info...
[GUI] Connected and fetched device info.
[GUI] Loaded default parameters stored on device.
[GUI] WiFi off.
[GUI] WiFi on.
[GUI] Start sampling...
OASIS.SetVoltageRange(2,2,2,2,2,2,2,2)
[OASIS] Voltage ranges set.
OASIS.SetOversampling(0)
[OASIS] Oversampling factor set.
OASIS.Sample(1.0,1000,0,0,2026-12-01-22.06.42)
[OASIS] USB MSC storage now owned by app (stat).
[OASIS] Sampling for 1.000 second(s) with 1000.000Hz.
[OASIS] Sampling complete.
[OASIS] Samples saved to SD: 2026-12-01-22.06.42
[OASIS] Retrieve capture files via USB MSC.
[OASIS] OK
[Progress] 100%
Data acquisition complete.
[GUI] Acquisition finished.
```

![Host debug log showing connection, parameter setup, sampling and SD storage](/assets/img/oasis-eris/04-debug-log.png)

Two details are worth separating. The `[Progress]` lines are GUI progress; the `[OASIS]` lines are device-side responses. The device-side `OK` after `Sample(...)` is the firmware saying its own procedure completed. The visible waveform and the `.OASISraw` file on the USB drive are the external evidence that the data really moved.

## 5. Renaming the Board and Reading the Boot Log

The next small function was the device name. I changed it from `UNSET` to `BI4WMS-DAQ` through "Set Device Info" and reconnected. The new name appeared in the control panel.

![OASIS control panel showing board name BI4WMS-DAQ](/assets/img/oasis-eris/04-rename-board.png)

The serial boot log confirmed the same value and added more state:

![Tera Term boot log showing device info, WiFi AP start and TCP server](/assets/img/oasis-eris/04-serial-boot.png)

The relevant lines are:

```text
[OASIS] Device name: BI4WMS-DAQ
[OASIS] Current device configuration: MUTE: 0, WIFI_EN: 1
[OASIS] Loaded sampling parameters.
[OASIS] Setting ADC data out format to 8 lines...
[OASIS] WiFi AP started. IP: 192.168.4.1
[OASIS] TCP Server listening on port 5025
[OASIS] Finished booting.
```

So the firmware believes the Wi-Fi AP is running and the TCP server is listening. On the host side, however, I could not find the `192.168.4.1` hotspot. That mismatch is still open: the log is positive, the observed wireless list is not. I have not changed the conclusion into "Wi-Fi works" just because the log says so.

## 6. Where This Verification Stops

At this point the functions that were blocked in part 3 are usable:

- exFAT TF card → host connects over CDC;
- default parameters → 8-channel acquisition completes;
- waveform window → traces render;
- USB MSC → `.OASISmeta` and `.OASISraw` files appear on the PC;
- Set Device Info → board name persists as `BI4WMS-DAQ`.

Still open: a comparison against a standard signal source and a reference DAQ, plus the Wi-Fi mismatch above. This record stops there.

## Prototyping Support

This board was prototyped and assembled with support from JLCPCB. If you also want to prototype your own project, you can register with JLCPCB and place an order through this link: [https://jlcpcb.com/hk?from=BI4WMS](https://jlcpcb.com/hk?from=BI4WMS).

*To be continued in the next part.*

---

> Originally published at [bi4wmslabs.github.io](https://bi4wmslabs.github.io/posts/oasis-04-connection-verification/). Migrated to BI4WMS LABS with attribution.

{% include series-note-styles.html %}
