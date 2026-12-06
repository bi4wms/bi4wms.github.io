---
title: "We Deleted Four Fields Before Freezing the 16-Byte Header"
date: 2026-11-14 09:40:00 +0800
description: "A single byte of misalignment stopped a joint integration for two days. The final header is smaller and stricter."
categories: [Projects, OCTET]
tags: [protocol, daq001, binary-protocol, python, octet, iepe]
layout: post
toc: true
comments: true
permalink: /posts/octet-07-protocol-spec/
series: "OCTET DAQ001 8-Channel IEPE Acquisition Unit"
series_no: 7
series_total: 7
---

<div class="bi-series">
  <p class="bi-series-name">OCTET DAQ001 · 8-Channel IEPE Acquisition Unit</p>
  <p class="bi-series-nav">Design &amp; Debugging Notes · Part 7 of 7 · <a href="/tags/octet/">Series index</a> · <a href="/posts/octet-06-user-manual/">← Prev</a> · <a href="https://github.com/bi4wmslabs/octet">Source code</a></p>
</div>


We sent the first version of the protocol out for joint debugging, and the engineer on the other side came back the next day with one line: "We parsed it by the document and everything went sideways from byte 9." A one-byte offset stopped the joint debugging for two solid days. The protocol frame header we finally settled on is 16 bytes — four fields shorter than the first version — and it never caused another parsing disagreement.

## 1. The symptom: the document is right, the code is right, the data is wrong

The original header was 20 bytes, with a reassuringly "complete" field list: magic, version, type, status, a reserved field, payload length, sequence number, timestamp, channel mask, crc16, crc32.

It broke on the first day of joint debugging:

- Our packet sniffer parsed everything fine;
- The parser the other side wrote from the document was offset from byte 9 onward;
- Both teams checked the document and both believed they had implemented it correctly.

The real cause was **alignment**. A C struct gets padding inserted by the compiler to satisfy alignment requirements, while our document said "fields are laid out in order". Our `sizeof(header_t)` was 20 and the other side's hand-added field widths were also 20 — but in the actual in-memory layout, 2 padding bytes had been inserted in front of the `uint32`.

**Same document, two implementations, different byte streams.** As soon as one side serializes the struct directly, the other side is guaranteed to be misaligned.

And that was only the first problem. Digging further turned up two worse ones:

- **The CRC covered only the payload.** A corrupted header — say the length field flipped by noise — still passed the checksum, so the parser would take a wrong length and read data out of bounds;
- **The timestamp lived in the header.** Every data frame carried an 8-byte timestamp; at 256 kSPS that is 1000 frames per second, so timestamps alone ate 8 KB/s of bandwidth — even though the timestamp was the same in every frame.

## 2. Investigation: a header has only three jobs

Pulling these problems together gives a criterion: **a header has only three jobs — recognize that this is our frame, know how much data follows, and know whether it is damaged.**

Anything beyond that is business data and belongs in the payload, not crammed into every header.

Running the original field list through that criterion:

| Field | Belongs in the header? | Why |
|---|---|---|
| magic | Yes | Used to find frame boundaries in the byte stream |
| version | Yes | Protocol version, so compatibility can be judged |
| type | Yes | Distinguishes command / response / data / event |
| status | Yes | A response frame must be able to express success or an error code |
| payload length `plen` | Yes | Without it the frame cannot be delimited |
| sequence `seq` | Yes | Pairs requests with responses and detects dropped frames |
| CRC32 | Yes | But it must cover the header itself |
| timestamp | No | Repeated in every frame, wasting bandwidth; sampling time belongs in the data frame |
| channel mask | No | Fixed at configuration time, goes in `acq_cfg`, no need to repeat it every frame |
| reserved field | No | A byte with no semantics only invites guessing |
| CRC16 | No | With CRC32 there is no need for a second checksum |

Count it up and exactly four fields go (timestamp, channel mask, reserved field, CRC16); the eight that remain come to exactly 16 bytes.

## 3. The fix: a table you can implement straight from

The header we finally settled on:

| Offset | Field | Length | Description |
|---|---|---|---|
| 0 | magic | 2 B | `0xA55A`, fixed value, used to find frame boundaries |
| 2 | version | 1 B | Protocol version |
| 3 | type | 1 B | 0x00 RSP / 0x01 CMD / 0x02 DATA / 0x04 EVT / 0x05 DIO |
| 4 | status | 1 B | 0 success / 1 bad parameter / 2 busy / 3 bad state / 4 storage error / 7 out of memory |
| 5 | reserve | 1 B | Always 0, present only for alignment |
| 6 | plen | 2 B | Payload length (header excluded) |
| 8 | seq | 4 B | Sequence number; the request and its response use the same value |
| 12 | crc32 | 4 B | **Covers the first 12 bytes of the header + the entire payload** |
| 16 | payload | plen | Payload |

Three hard rules followed:

**① Serialization must be assembled field by field by hand; never `memcpy` the struct.** The document states explicitly "write fields out one at a time, little-endian", and ships reference implementations in both C and Python. This killed the alignment disagreement outright — neither side depends on the compiler's layout.

**② The CRC must cover the header.** A flipped length field or a corrupted type field must be detectable. The implementation computes it incrementally: first the first 12 bytes, then feed the payload into the same CRC context, and finally write the result at offset 12.

**③ Push the timestamp down into the data frame.** Each data frame carries a sampling start time rather than every frame carrying one; the configuration-time channel mask appears only once, in `SET_ACQ`.

We also kept two things that were questioned as "redundant" at the time:

- **UDP 5001 broadcast discovery**: send any packet to the subnet broadcast address and the device replies with a response carrying `dev_info_t`. The host software therefore never needs the user to type an IP — plug it in and it finds the device. This is the foundation of the whole product's "zero-configuration" experience;
- **Keep the `D205BIN` magic in the file header unchanged**: changing it would invalidate every historical recording. Protocol versions may iterate, but data already on disk must stay readable forever — that is a promise to the user.

## 4. The result: 17 commands, two implementations, zero disagreements

The finished protocol converged on 17 commands covering device information, status, configuration, acquisition control, file operations, network, and time. We wrote one implementation on the C side and one on the Python side, and parsing disagreements never came back in any joint debugging after that.

The more practical payoff was **integration cost**: with the document and a minimal Python client (about 80 lines, including CRC and frame parsing), the engineer on the other side had waveforms running in half a day. That was impossible with the first version.

## 5. Takeaways: three rules for a protocol other people have to use

1. **The header only handles delimiting and checksums; business information goes in the payload.** For any field that repeats in every frame, ask first: "does this really need to be present in every frame?"
2. **The checksum must cover the header, and serialization must be hand-assembled.** A protocol that depends on compiler layout will fail sooner or later across languages and compilers; that is not a question of "if", but "when".
3. **The protocol document is a second product.** A document that lets a third party connect in half a day is worth more than a protocol with more features that requires constant back-and-forth.

*End of series. Writing these seven parts, the thing I most want to say is this: not one of these traps was "advanced technology". They were all boundaries, timing, margins, and semantics — most of the difficulty in engineering lives in these unremarkable places.*

---

> Originally published at [bi4wmslabs.github.io](https://bi4wmslabs.github.io/posts/octet-07-protocol-spec/). Migrated to BI4WMS LABS with attribution.

{% include series-note-styles.html %}
