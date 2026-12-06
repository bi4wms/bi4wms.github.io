---
title: "256 kSPS Kept Dropping Blocks, and the Bug Was in Buffer Depth"
date: 2026-10-08 22:10:00 +0800
description: "Fault code 7 only appeared at full rate. The link was fine; a 12-millisecond number was wrong."
categories: [Projects, OCTET]
tags: [freertos, lwip, architecture, stm32h7, octet, daq001, iepe]
layout: post
toc: true
comments: true
permalink: /posts/octet-02-architecture/
series: "OCTET DAQ001 8-Channel IEPE Acquisition Unit"
series_no: 2
series_total: 7
---

<div class="bi-series">
  <p class="bi-series-name">OCTET DAQ001 · 8-Channel IEPE Acquisition Unit</p>
  <p class="bi-series-nav">Design &amp; Debugging Notes · Part 2 of 7 · <a href="/tags/octet/">Series index</a> · <a href="/posts/octet-01-requirements/">← Prev</a> · <a href="/posts/octet-03-usb-enumeration/">Next →</a> · <a href="https://github.com/bi4wmslabs/octet">Source code</a></p>
</div>


The scope trace looked fine, but the host PC log kept spitting out fault code 7. It only showed up with all eight channels at 256 kSPS; drop to 128 k and everything was clean. The whole system looked like it was "short on bandwidth," but the real accounting error was in a number many people fill in without thinking.

## 1. The symptom: errors only at full speed, and intermittent at that

The reproduction conditions in the field were unambiguous:

- All eight channels on, 256 kSPS, streaming over Ethernet;
- Fault code 7 (OVERRUN) appearing intermittently, every few seconds, sometimes tens of seconds apart;
- Drop the sample rate to 128 k and the fault disappears;
- Run only four channels and 256 k is clean too.

The first guess was that Ethernet couldn't push 6.2 MB/s. But one detail didn't fit—if the link lacked bandwidth, you'd expect continuous, steady loss, not **intermittent** loss, and certainly not improvement when you cut the channel count. Bandwidth is measured in bytes, and four channels use the same mechanism.

Intermittency says the system keeps up most of the time and only occasionally something stalls—and when it does, that hiccup pushes data out of the buffer.

## 2. Investigation: putting a number on the margin

There's a ring buffer in the acquisition chain: the ADC drops data into buffer blocks over SAI DMA and the network task takes it from the other end. The block count is the "reservoir capacity" of that pipe.

Block size first. Eight channels × 4 bytes (24-bit data aligned with the status header) × 256 samples per block:

```
8 × 4 × 256 ≈ 8 KB (about 6 KB with the actual block configuration)
```

Block rate next. At 256 kSPS, every 256 samples is one block:

```
256 000 / 256 = 1000 blocks/s
```

One block per millisecond, in other words. The buffer was originally configured with **12 blocks**—sounds like plenty until you convert it to time:

```
12 blocks ÷ 1000 blocks/s = 12 ms
```

**The whole system had just 12 ms of jitter margin.**

Now look at what happens on the other side:

- lwIP sending a full packet and waiting on an ACK, with an occasional scheduling delay on the PC;
- The host application's read thread on Windows getting preempted for tens of milliseconds;
- FatFs doing an erase/write cycle on the SD NAND and occasionally blocking the write;
- The switch queuing under full load.

All of these are in the tens of milliseconds. If any one of them exceeds 12 ms, the network task can't drain the buffer in time and the DMA overwrites blocks that haven't gone out—OVERRUN.

With four channels the block rate is unchanged but the blocks are smaller, halving the absolute byte count, easing link pressure and reducing jitter naturally. At 128 k the block rate drops to 500 blocks/s, so 12 blocks equal 24 ms—barely enough. **Every symptom lined up.**

## 3. Root cause: the buffer depth was sized for the average case

The problem wasn't the sample rate or Ethernet; it was an easy mistake: **sizing the buffer from average throughput instead of worst-case scheduling latency.**

Twelve milliseconds is the "ideal-case margin." In a real system the margin has to cover the worst hiccup, not the average one.

## 4. The fix: 24 blocks + fault debounce + small-frame rate limiting

**Step one: deepen the buffer.** Twelve blocks → 24, lifting the margin from 12 ms to 24 ms. RAM_D1 usage was 403 KB out of 512 KB—still headroom, but tight enough that we didn't dare go further.

**Step two: debounce the fault.** After deepening the buffer, sporadic block loss essentially vanished, though a single lost block could still happen in extreme cases. The old logic set the fault bit on the first loss, so one transient hiccup left the code latched and the user thought the device was broken. We changed it to assert the bit only if a loss had actually occurred within the last 2 seconds, and clear it automatically when no new loss arrives in that window.

It looked like a small change but made a big difference in practice—from "scary occasional errors" to "alarms only when data is genuinely being lost continuously."

**Step three: rate-limit the digital frames.** The investigation exposed another hidden cost: DI state changes push small frames, and with a chattering signal in the field those frames can get dense, each one going through the whole network send path and competing with the audio data on the same link.

With a 10 ms minimum interval, DI changes report at most every 10 ms. That resolution is more than enough for dry-contact signals, and the pressure on the link dropped immediately.

## 5. Takeaways: three lessons about margin

1. **Size margin for the worst case, not the average.** Twelve milliseconds of average margin is zero when a 30 ms scheduling delay comes along. The engineering question is "how long can the worst stall last," not "how long does it usually take."
2. **For intermittent faults, suspect a shared resource before a capacity ceiling.** Insufficient bandwidth presents steadily and scales linearly with load; intermittent failures usually mean some stage is blocking at particular moments.
3. **Distinguish "happened" from "happening" in fault criteria.** Cumulative counts are fine for statistics, but a live status bit needs a time window, or one transient leaves the alarm hanging forever.

*To be continued in the next part.*

---

> Originally published at [bi4wmslabs.github.io](https://bi4wmslabs.github.io/posts/octet-02-architecture/). Migrated to BI4WMS LABS with attribution.

{% include series-note-styles.html %}
