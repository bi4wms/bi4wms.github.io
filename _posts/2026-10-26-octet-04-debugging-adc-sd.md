---
title: "Channel Chaos and a Stuck LSB: Three AD7768 Off-Frame Traps"
date: 2026-10-26 23:05:00 +0800
description: "Scrambled channels, a lowest bit that never toggled, and a random crash — all three were boundary errors."
categories: [Projects, OCTET]
tags: [spi, sdmmc, dma, debugging, ad7768, octet, daq001, iepe]
layout: post
toc: true
comments: true
permalink: /posts/octet-04-debugging-adc-sd/
series: "OCTET DAQ001 8-Channel IEPE Acquisition Unit"
series_no: 4
series_total: 7
---

<div class="bi-series">
  <p class="bi-series-name">OCTET DAQ001 · 8-Channel IEPE Acquisition Unit</p>
  <p class="bi-series-nav">Design &amp; Debugging Notes · Part 4 of 7 · <a href="/tags/octet/">Series index</a> · <a href="/posts/octet-03-usb-enumeration/">← Prev</a> · <a href="/posts/octet-05-protocol-and-product/">Next →</a> · <a href="https://github.com/bi4wmslabs/octet">Source code</a></p>
</div>


The AD7768's output isn't just a standard SPI register read. Each frame is 32 bits wide: the first 8 are a status header and only the last 24 are data—that leading header is what "out-of-frame" refers to. We got burned by this three times in a row, and each time the symptom was completely different, but the root cause was the same: **we never treated the frame as a single, integral thing.**

## 1. Symptom one: eight channels of shuffled data

The first time we got SAI reception working and printed out the eight channels, the data looked like a shuffled deck: CH1's samples showed up in CH5's slot, CH3 and CH7 had swapped, and some channels were simply all zeros.

Our first guess was a bad DMA configuration. We checked the buffer length, the peripheral data width, and the memory increment mode—all correct. Then we suspected the channel mapping table and went through it entry by entry—also correct.

The real problem was in the **frame structure**. The AD7768 has two DOUT lines, each rotating through four channels in time slots, and every slot is 32 bits: an 8-bit status header plus 24 bits of data. If the SAI is set to a 24-bit word width, it swallows part of the status header as data and the whole stream's "word boundary" shifts—**every byte of drift slides all subsequent channels over**, which looks exactly like a shuffled deck.

Switching to a 32-bit word width and then splitting each 32-bit word in software into `status header (8) + data (24)` put every channel back in its place immediately.

A bonus: the channel-number field in the status header gives us a way to **verify** the mapping. If the extracted channel number doesn't match what we expect, the timing has drifted again—something we catch far earlier than staring at a waveform afterward and noticing that "something looks off."

## 2. Symptom two: 570,000 samples, and the LSB is always zero

With the channel mapping fixed, the data looked normal. But dragging a recorded file into the analysis tool turned up something that made no sense:

**Across 570,000 samples, the least significant bit was zero every single time.**

With a healthy 24-bit ADC, the noise floor makes the bottom few bits jitter randomly. An LSB stuck at zero means one of two things: either the signal is being truncated, or we're **not actually capturing the real LSB at all**.

Following that lead into the bit alignment made the problem clear: the SAI was sampling **one DCLK later** than the AD7768's output. The data actually sat in `W[24:1]` of the 32-bit word, but we were reading `W[23:0]`.

The consequences were twofold:

- Every value came out at **2×** the true value (shifted left by one bit);
- The real LSB was discarded, so the bottom bit stayed at zero forever.

This bug is worth calling out because it's almost invisible in the time-domain waveform—the shape is perfectly normal, only the amplitude is doubled. **Without spectrum and noise analysis we'd never have found it.** And if we'd calibrated with it, every sensitivity coefficient would have been off by a factor of two.

The fix was to move the sample edge one DCLK earlier and realign the frame boundary. Verification was straightforward: check that the LSB starts jittering randomly and that a full-scale input reads back at its nominal value.

## 3. Symptom three: a crash after a few minutes, caused by an 8 KB stack

With the first two fixed, the system could finally stream data continuously. But after a few minutes of acquisition it would suddenly reset or lock up, at random points with no discernible pattern.

We chased it for a long time, and eventually put canary values at the edges of each task's stack and checked them after a run—only to find that one task's stack had been blown through long before.

The cause was mundane: **an 8 KB buffer had been declared on a task's stack.**

In FreeRTOS, a task stack is statically allocated, fixed-size memory. Putting a large buffer on it is like building a house at the edge of a cliff: fine most of the time, but as local variables pile up and interrupts nest deeper, the stack pointer runs past the boundary and scribbles over adjacent memory—possibly another task's stack, possibly the heap. That shows up as a "random crash," and the symptoms change when you change the compiler optimization level.

We switched to static allocation (into `.bss` or a designated RAM section) and wrote "no large buffers on task stacks" into the coding standard. That rule was broken once more later, at the cost of another half day of debugging.

## 4. Root cause: all three failures were boundary bugs

In hindsight, the three bugs were three faces of the same problem:

| Bug | Surface symptom | Real cause |
|---|---|---|
| 1 | Channel data out of order | Word width didn't match the frame structure; boundary shifted |
| 2 | LSB stuck at zero | Sample edge off by one DCLK; bit boundary shifted |
| 3 | Random crashes | Buffer overran the stack boundary |

None of them was a case of "the feature wasn't implemented"—all of them were cases of "the boundaries weren't aligned."

## 5. Takeaways: three concrete ways to avoid these traps

1. **Draw the frame structure before writing code.** Sketch out who owns each of the 32 bits on paper—mark the status header, the data, and any padding—then make the code unpack the word strictly according to that drawing. What you save isn't coding time; it's the time spent hunting down a boundary shift.
2. **Use verifiable signature bits for self-checks.** The status header carries a channel number, the LSB should jitter, and a full-scale reading should match the nominal value—these are cheap assertions to run at startup, far earlier than waiting for a user to notice a bad waveform.
3. **Never put large buffers on the stack.** Allocate them statically and place canaries at stack boundaries for periodic checks. The worst thing about a stack overflow is that it doesn't report an error—it just lets the system fail at some random moment in some random way.

*To be continued in the next part.*

---

> Originally published at [bi4wmslabs.github.io](https://bi4wmslabs.github.io/posts/octet-04-debugging-adc-sd/). Migrated to bi4wms Labs with attribution.

{% include series-note-styles.html %}
