---
title: "OASIS-ERIS 8-Channel IEPE DAQ - Part 3: Bring-up and Debugging"
date: 2026-11-30 20:00:00 +0800
description: "From unboxing to a silent serial console: flashing works, but the host cannot connect. The cause turns out to be an exFAT check whose error message never reaches the host."
categories: [Projects, OASIS-ERIS]
tags: [iepe, oasis, exfat, esp-idf, oasis-eris]
layout: post
toc: true
comments: true
image: /assets/img/oasis-eris/03-box-blue.png
permalink: /posts/oasis-03-bring-up-debugging/
series: "OASIS-ERIS 8-Channel IEPE DAQ - Replication and Improvement"
series_no: 3
series_total: 4
---

<div class="bi-series">
  <p class="bi-series-name">OASIS-ERIS 8-Channel IEPE DAQ · Replication &amp; Improvement</p>
  <p class="bi-series-nav">Part 3 of 4 · <a href="/posts/oasis-02-revb-preparation/">← Previous</a> · <a href="/tags/oasis/">Series index</a> · <a href="/products/">Project page</a> · <a href="/posts/oasis-04-connection-verification/">Next →</a></p>
</div>

> This is part 3 of the series. The second article ended with the boards shipped out and waiting for bring-up; this one covers the whole process after I got my hands on the board — from unboxing to power-on, from successful flashing to the host software refusing to connect, and finally all the way down into the firmware source code. The article follows a chronological reconstruction, and the photos are all on-site shots taken at the time. **The record ends at "TF card formatted as exFAT"; verification results have not yet been filled in, and troubleshooting is still ongoing.**
This is a complete debugging record, from unboxing to power-on and from flashing to fault localization. The board is a release sample of the OASIS ERIS eight-channel IEPE acquisition board, and the symptom was: the official firmware flashed successfully, but the host software simply could not connect. What follows reconstructs the troubleshooting process in chronological order and preserves every on-site photo. The record ends at "TF card formatted as exFAT"; **verification results have not yet been filled in, and troubleshooting is still ongoing**.

## 1. Unboxing and Hardware Inspection

I finally got the board, in premium blue packaging.

![Blue outer packaging, the board in hand](/assets/img/oasis-eris/03-box-blue.png)

The board inside was packaged very carefully.

![Inner cushioning packaging, the board well protected](/assets/img/oasis-eris/03-box-inner.png)

The actual board: buttons, ADC, WS2812, sync BNC connector — the buzzer wasn't populated. When confirming by email, I asked them to handle the buzzer manually, but they didn't, and didn't ship it along either. That deserves a complaint.

![The board itself: buttons, ADC footprint, WS2812, sync BNC connector](/assets/img/oasis-eris/03-board-overview.png)

## 2. Power-On and Flashing Chain Verification

I powered it on and checked all the supply rails — the voltages were normal. I soldered on the boot and reset buttons, ready to flash firmware.

![Measuring the supply voltages after power-on, soldering the boot and reset buttons](/assets/img/oasis-eris/03-power-check.png)

The usual approach: test with WLED first, to see whether firmware could be flashed and booted normally.

![Verifying the flashing chain with the WLED Web Installer](/assets/img/oasis-eris/03-wled-install.png)

Flashing completed, it booted normally, and WLED-AP showed up over wireless.

![WLED flashing complete, WLED-AP appears in the Wi-Fi list](/assets/img/oasis-eris/03-wled-ap.png)

This round showed the hardware foundation was sound: the USB download chain, Flash writes, and Wi-Fi RF all worked normally. The problem lay in the official firmware layer.

## 3. Flashing the Official Firmware — the Failure Appears

I tried flashing the official firmware.

![OASIS Factory Flasher selecting OASIS_ERIS_Firmware_v4.3.2.zip](/assets/img/oasis-eris/03-flasher-select.png)

It reported a successful flash.

![Factory Flasher reports "Flash complete", 638652 bytes written](/assets/img/oasis-eris/03-flash-complete.png)

I connected the host software to the board.

![Opening the OASIS acquisition console and attempting to connect](/assets/img/oasis-eris/03-gui-connect.png)

No response for a long time, and eventually it reported that the connection had not been established properly.

![Host software error: could not open port COM15, PermissionError(13, access denied)](/assets/img/oasis-eris/03-com15-error.png)

I checked the output with a serial tool — abnormal; it looked like it hadn't booted properly.

![Tera Term serial output stalls at sleep_gpio: Enable automatic switching of GPIO sleep configuration](/assets/img/oasis-eris/03-term-stall.png)

Key point: the log stops at ESP-IDF system initialization, and no application banner starting with `[OASIS]` appears. The image had loaded successfully, so flashing itself was most likely fine; the stall was in the application initialization phase.

## 4. First Round of Troubleshooting: Suspecting the ADC

First I suspected that ADC initialization was failing and causing the fault, so I soldered on the AD7606C-18. ADI's sample packaging was very proper — anti-static bag, desiccant, humidity indicator card, everything was there.

![ADI AD7606C-18 sample packaging and the soldered ADC](/assets/img/oasis-eris/03-adi-sample-solder.png)

After soldering the ADC, the problem remained — no progress.

After inserting the TF card, the problem was still there.

## 5. Source-Level Localization: The exFAT Requirement and the "Vanishing Error Message"

### 5.1 First Question: Was There a Problem with the Flashing Procedure?

Original question:

> After flashing OASIS_ERIS_Firmware_v4.3.2.zip with the official oasis-factory-flasher tool, I can't connect the host software, and usbcdc only shows this output: e18e41a62c8566b499d2e72818a1c8a0.png. Please check against the official documentation whether the flashing steps are wrong, and then help locate where the problem might be by comparing against the firmware source code. All official materials are in this folder: D:\bi4wms\projects\amateur\oasis\official-source-files.

![Boot stall localization diagram: the screenshot shows the stages and the internal application initialization order](/assets/img/oasis-eris/03-boot-flow.png)

Conclusion: the most likely cause was a missing SD card / one that was not exFAT. Official v4 lists the SD card as a requirement for normal operation, not something needed only during acquisition.

### 5.2 Second Question: Will FAT32 Work at All?

Original question:

> The TF card is currently formatted as FAT32 — is exFAT really required? Please check the code; it shouldn't be a format issue — shouldn't usbcdc report that the TF card format is wrong?

Key answer (code level):

- **Too early.** `InitSdCard()` is at `main.cpp:510`, while `SetupSerial()` is at `:527` — the latter is where `tinyusb_driver_install()` and `tinyusb_cdcacm_init()` actually run (`:460`, `:473`). When the SD check fails, CDC doesn't exist at all.
- **Output swallowed.** The first line of `SerialWriteRaw()` (`oasis_usb.ipp:243`) is `if (!HasActiveSerialHost()) return;`, and `HasActiveSerialHost()` (`:69-72`) requires that the host has opened the port and asserted DTR. If those conditions aren't met, the output is silently dropped — not buffered, not retried.
- **Straight into an infinite loop.** `HaltWithBootFailure()` (`oasis_ui.ipp:99-108`) only blinks the LED and sounds the buzzer; `SetupSerial()` further down is never reached.
- **FAT32 has a 4 GB single-file limit.** 30 kHz × 8 channels is about 4.32 MB/s, which hits the wall in 15 minutes; 1 kHz low-speed operation is fine, but high-speed acquisition is not.
- The official choice of exFAT is mainly to support large acquisition files, not something decided arbitrarily.

In other words: the firmware does call `SerialPrintln("[OASIS] ERROR - SD card must be formatted as exFAT.")`, but because CDC hasn't been initialized and no host has opened the port, that error message is silently dropped. "Nothing reported" in the terminal does not mean "the format is fine" — it is actually the typical symptom of a format failure.

## 6. Current Progress and Items Pending Verification

The TF card has been formatted as exFAT.

Troubleshooting isn't over at this point. The items to verify next:

1. After power cycling, does Device Manager show an `OASIS-xxxx` USB drive letter and a new USB Serial Device (the runtime CDC port, whose COM number usually differs from the flashing port's COM15)?
2. Use this new CDC port to connect the host software at baud rate 1000000 and see whether device information can be read.
3. If there's still no response, watch the LED and buzzer: a 250 ms on/off cycle plus an alarm tone points to `HaltWithBootFailure()`; you'll need to further check the `SD_CD` detection pin (which requires a low level to indicate a card inserted).
4. If it turns out to be custom / modified hardware, also check whether the SDMMC four lines and the LED and buzzer pins match the ERIS firmware's hard-coded assignments.

> Note: This section is a pending-verification checklist; verification results have not yet been filled in.

## Prototyping Support

This board was prototyped and assembled with support from JLCPCB. If you also want to prototype your own project, you can register with JLCPCB and place an order through this link: [https://jlcpcb.com/hk?from=BI4WMS](https://jlcpcb.com/hk?from=BI4WMS).

---

> Originally published at [bi4wmslabs.github.io](https://bi4wmslabs.github.io/posts/oasis-03-bring-up-debugging/). Migrated to bi4wms Labs with attribution.

{% include series-note-styles.html %}
