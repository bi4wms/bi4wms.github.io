---
title: "6.2 MB/s of Data and a Host UI That Stuttered"
date: 2026-11-02 21:15:00 +0800
description: "Not the network: full-canvas rebuilds, per-sample Python decoding and unconditional repaints."
categories: [Projects, OCTET]
tags: [protocol, python, gui, product, octet, daq001, iepe]
layout: post
toc: true
comments: true
permalink: /posts/octet-05-protocol-and-product/
series: "OCTET DAQ001 8-Channel IEPE Acquisition Unit"
series_no: 5
series_total: 7
---

<div class="bi-series">
  <p class="bi-series-name">OCTET DAQ001 · 8-Channel IEPE Acquisition Unit</p>
  <p class="bi-series-nav">Design &amp; Debugging Notes · Part 5 of 7 · <a href="/tags/octet/">Series index</a> · <a href="/posts/octet-04-debugging-adc-sd/">← Prev</a> · <a href="/posts/octet-06-user-manual/">Next →</a> · <a href="https://github.com/bi4wmslabs/octet">Source code</a></p>
</div>


The data on the device side was correct and the network was stable, but the waveform on screen looked like an animation stuck on a bad frame: it would move a couple of steps and stall, and dragging the window froze it outright. At eight channels and 256 kSPS it got even worse—the display almost stood still. We first assumed the network wasn't fast enough; a packet capture showed every byte arriving, nothing missing. **The problem wasn't transport, it was drawing.**

## 1. The symptom: all the data is there, the picture isn't

Concretely:

- At low sample rates (4k, 8k) it was mostly smooth;
- Above 32k it started dropping frames, and at 256k it barely refreshed;
- Dragging the window or switching tabs froze it visibly for hundreds of milliseconds;
- Task Manager showed a single CPU core pinned at 100%.

The packet capture confirmed that bytes received per second matched the theoretical figure, with zero packet loss. So the data link was fine. Only two suspects remained: decoding, and drawing.

## 2. Investigation: three things were slowing us down at once

**First cut: rebuilding the canvas on every frame.**

The original drawing logic was simple—on each refresh, call `delete("all")` first, then re-create the trace and the grid with `create_line`.

It looked straightforward, but the cost was that every frame destroyed and rebuilt thousands of canvas items. Tkinter's Canvas isn't GPU-accelerated immediate-mode rendering: creating an item goes through the Tcl interpreter, allocates an object, and lands in a display list. A thousand-plus objects per frame ate tens of milliseconds on that alone.

**Second cut: decoding sample by sample.**

The data was packed as 24-bit samples, and the original Python decoder looked like this:

```python
for i in range(0, len(buf), 3):
    v = buf[i] | (buf[i+1] << 8) | (buf[i+2] << 16)
    if v & 0x800000:
        v -= 1 << 24
    out.append(v)
```

A 6 KB block holds 2,000 samples, and at 1,000 blocks per second that's two million Python loop iterations per second. That alone could pin a core.

**Third cut: pointless refreshes.**

A timer triggered repaints at fixed intervals whether or not new data had arrived. At low rates the data was sparse but the screen kept repainting at full clip—pure waste; at high rates repainting fell behind and piled up, getting stutterier as it went.

The three compounded: **every refresh did full-scale work, while only a handful of pixels actually changed.**

## 3. The fix: from full repaint to incremental updates

**① Downsampling: a 1,500-bin envelope.**

Stuffing 256k samples into a curve that's 1,000 pixels wide is pointless—hundreds of points can land in a single pixel, and all you draw is noise.

Instead we compressed roughly every 1 ms into one `(min, max)` envelope bin, with the scrolling window fixed at 1,500 bins. Each bin is drawn as a vertical line spanning that millisecond's amplitude range—visually exactly the envelope shape of a vibration signal, and actually denser in information than a hairball of zigzag lines.

The point count went from "tens of thousands per frame" to "1,500 per frame"—an order-of-magnitude change.

**② In-place updates: `coords()` instead of rebuilding.**

With a fixed bin count (1,500), the item count is fixed too. We create 1,500 lines on the first frame, then each frame only calls `coords()` to move their endpoints—no destruction, no creation, no object allocation.

The grid lines get the same treatment: their positions never really change, so after creating them once we only translate them.

**③ Vectorized decoding.**

```python
a = np.frombuffer(buf, dtype=np.uint8).reshape(-1, 3).astype(np.int32)
v = a[:, 0] | (a[:, 1] << 8) | (a[:, 2] << 16)
v = (v ^ 0x800000) - 0x800000   # 24-bit sign extension
```

The same 6 KB block went from 2,000 Python loop iterations to a single numpy call. When numpy isn't available it falls back to the pure-Python branch automatically, so the packaged exe won't crash on any machine.

**④ Repaint only dirty frames, and cap at 30 FPS.**

Instead of an unconditional timed repaint, we set a dirty flag when new data arrives; when the timer fires, it checks the flag and draws only if something changed. We also capped the refresh rate at 30 FPS—human perception of a scrolling waveform is already saturated at 30 FPS, and going higher just burns CPU.

**⑤ Incremental CRC for protocol parsing.**

This one isn't drawing, but it was eating CPU too: the old parser recomputed CRC32 over the entire payload for every frame. We switched to `crc32(hdr)` and fed the intermediate value into the incremental computation, eliminating the redundant scan.

## 4. Results: from slideshow to 8.6 ms per frame

Measured after the changes:

| Metric | After optimization |
|---|---|
| Decode + enqueue one block | 0.089 ms |
| Repaint one frame | 8.6 ms |
| Refresh rate | steady 30 FPS |
| CPU at 8 channels / 256k | noticeably lower on one core; UI stays responsive |

8.6 ms means drawing takes about a quarter of the 33 ms budget, leaving the other three quarters for decoding, protocol parsing, and UI events—**finally some headroom**.

## 5. Takeaways: three lessons about real-time display

1. **Decouple screen resolution from data volume.** Drawing 250,000 points on a 1,000-pixel-wide plot gains no information. Downsample to roughly the pixel count first, then talk about rendering efficiency.
2. **Fixed structure plus in-place updates is an order of magnitude faster than "clean" rebuilding.** If the item count is stable, don't destroy and recreate every frame—this is the most easily overlooked performance trap in GUIs.
3. **Let data drive refreshes, not the timer.** "Repaint even with no new data" wastes work at low rates and builds a backlog at high rates—a common cause of stutter.

*To be continued in the next part.*

---

> Originally published at [bi4wmslabs.github.io](https://bi4wmslabs.github.io/posts/octet-05-protocol-and-product/). Migrated to bi4wms Labs with attribution.

{% include series-note-styles.html %}
