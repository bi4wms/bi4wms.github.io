---
title: "Why We Passed on a Faster SAR ADC for 8-Channel 24-bit Sampling"
date: 2026-10-01 21:30:00 +0800
description: "SAR is faster and cheaper — so why did the design land on a delta-sigma part? Three constraints decided it."
categories: [Projects, OCTET]
tags: [requirements, architecture, stm32h7, ad7768, octet, daq001, iepe]
layout: post
toc: true
comments: true
permalink: /posts/octet-01-requirements/
series: "OCTET DAQ001 8-Channel IEPE Acquisition Unit"
series_no: 1
series_total: 7
---

<div class="bi-series">
  <p class="bi-series-name">OCTET DAQ001 · 8-Channel IEPE Acquisition Unit</p>
  <p class="bi-series-nav">Design &amp; Debugging Notes · Part 1 of 7 · <a href="/tags/octet/">Series index</a> · <a href="/posts/octet-02-architecture/">Next →</a> · <a href="https://github.com/bi4wmslabs/octet">Source code</a></p>
</div>


By the third selection meeting we had three ADC datasheets spread across the table. Everyone assumed the answer was SAR—fast, cheap, no group delay, the default pick for "high-speed acquisition." We ended up choosing a Σ-Δ instead. This is how that argument talked us out of our intuition.

## 1. The symptom: eight channels at once, and the data rate is the first shock

The requirement was plain enough: eight IEPE channels, 24 bits, up to 256 kSPS per channel, synchronous sampling.

Turning that sentence into a bandwidth number was the first sobering moment:

```
8 channels × 256k SPS × 3 bytes = 6.14 MB/s
```

Add frame headers, timestamps, and status bytes and the real stream comes to about 6.2 MB/s. That number means two things:

- Fast Ethernet tops out at a theoretical 12.5 MB/s and realistically runs 8–9 MB/s, so we'd be **just barely there, with almost no margin**;
- Onboard storage has to keep up with a sustained 6 MB/s write and must never stall for even a millisecond.

Looking at what was available off the shelf, neither end of the market fit:

- **Bench acquisition cards**: plenty of channels and strong specs, but expensive, bulky, and tied to an industrial PC—no way to hang one next to a machine for distributed deployment;
- **Simple loggers**: cheap, but short on sample rate, bit depth, and synchronicity, and usually offline to boot.

The gap in the middle was the slot we wanted. But "we'll take the middle" isn't a selection criterion—the ADC was actually decided by three constraints.

## 2. Investigation: where SAR falls apart

SAR's strengths are well known: fast conversion, low latency, high per-channel throughput. The problem is that those strengths are built on time-division multiplexing, and time division is exactly what we didn't want.

**First cut: synchronicity.**

The usual trick for a fast multichannel SAR is a multiplexer up front, converting one channel in turn. Sampling eight channels in turn means a fixed time offset between channels is baked in—in an eight-channel system at 256 kSPS, the gap between adjacent channels can reach microseconds.

For vibration monitoring that's fatal. Phase measurement, cross-correlation, and transfer functions between channels all rest on the premise that the samples are simultaneous. Time-division data is wrong in the time domain, and no amount of downstream processing brings it back. True simultaneity would mean eight SARs side by side plus eight sample-and-holds, doubling cost and board area on the spot.

**Second cut: anti-alias filtering.**

A SAR needs an analog low-pass filter ahead of it, or high-frequency content folds into the band and becomes indistinguishable once folded. At 256 kSPS the anti-alias corner has to be pushed down near 100 kHz with a steep enough roll-off.

Eight channels means eight filters. Each one at least second order, with precision passives matched across channels—any inconsistency and the channels' amplitude responses no longer line up. Worse, those filters take up more PCB area than the ADC itself, and the slightest carelessness in the analog frontend layout brings noise back in.

**Third cut: status information.**

The scary thing in the field isn't inaccurate data, it's inaccurate data you don't know about. A sensor disconnected, a channel saturating at full scale, a channel wired to the wrong place—if the ADC only emits clean samples, software has to guess at all of it.

In a SAR design that means external circuitry plus the MCU's own ADC to watch for those conditions: another round of channels, another round of calibration.

## 3. Root cause: we didn't want "fast," we wanted synchronous and diagnosable

Three rounds of discussion boil down to one sentence: **the core metric for this product isn't per-channel speed; it's eight channels captured at the same instant, tagged with status, with no external analog frontend needed to make it work.**

Once that's written down, the selection logic flips. You're no longer comparing conversion times—you're comparing who can make the whole chain shorter.

## 4. The fix: Σ-Δ + built-in anti-alias filtering + direct SAI connection

The AD7768BSTZ we settled on happens to answer all three points.

**Synchronicity**: all eight channels sample genuinely at once, each with its own Σ-Δ modulator sharing one clock. There's no inter-channel time offset to account for, and none of the downstream phase algorithms need correction.

**Anti-alias filtering**: the filters are on-chip. That saves far more than eight sets of passives—layout pressure on the whole analog frontend, channel-matching calibration, and the noise-coupling risk that comes with all of it simply disappear. Suddenly there's plenty of room on the board for IEPE bias and protection.

**Diagnosability**: every channel's data carries its own 8-bit status header with channel number, saturation flag, and error flag. Software gets not a bare sample but "sample plus its state at that moment." A sensor open, a channel miswired, a signal pinned at full scale—firmware knows immediately instead of waiting for the user to notice a weird waveform.

There was one dividend we didn't appreciate at the time and that later saved the project:

The AD7768's data port can hook straight into the STM32H753's **SAI** peripheral for slave-mode DMA reception. Two DOUT lines (four channel slots each) carry all eight channels, with the CPU out of the loop the whole way. When we later fought for 256 kSPS throughput, this hardware path was the only link that never became a bottleneck.

## 5. Two chips we cut in the process

The same logic removed two parts from the original design:

- **AT24C128C (EEPROM)**: parameter storage is only a few KB, and the MCU's internal dual-bank FLASH covers it easily—saving an I2C trace and a component;
- **W25Q128 (NOR Flash)**: originally meant for logs and configuration backup, but the onboard SD NAND already handles the filesystem, so this was a redundant investment.

Selection isn't about adding parts; often it's about daring to delete them. Every chip you remove is one less failure path, one less line on the BOM, one fewer variable to hold in your head when something goes wrong in the field.

## 6. Takeaways: three selection principles worth keeping

1. **Write the one sentence that states your core metric before you open a datasheet.** While the metric is unfrozen, any parameter can find a part to support it; freeze it into a sentence and the wrong parts eliminate themselves.
2. **Price in the cost of external support.** SAR is cheap, but it demands eight analog frontends, eight filters, and extra status-monitoring circuitry—all of it needing area, debug time, and matching calibration. Judge on chip price alone and you'll reach exactly the opposite conclusion.
3. **Prefer parts that solve the problem inside the chip.** Built-in anti-alias filtering and a built-in status header are really about collapsing a system-level problem into one device. For a small or midsize team, that matters far more than saving a few dollars.

*To be continued in the next part.*

---

> Originally published at [bi4wmslabs.github.io](https://bi4wmslabs.github.io/posts/octet-01-requirements/). Migrated to BI4WMS LABS with attribution.

{% include series-note-styles.html %}
