---
title: "Twelve LEDs, Three Rewrites of the Indicator Language"
date: 2026-11-09 20:30:00 +0800
description: "The manual listed LEDs that did not exist, and two LEDs carried two meanings. The third definition finally stuck."
categories: [Projects, OCTET]
tags: [manual, daq001, iepe, host-software, octet]
layout: post
toc: true
comments: true
permalink: /posts/octet-06-user-manual/
series: "OCTET DAQ001 8-Channel IEPE Acquisition Unit"
series_no: 6
series_total: 7
---

<div class="bi-series">
  <p class="bi-series-name">OCTET DAQ001 · 8-Channel IEPE Acquisition Unit</p>
  <p class="bi-series-nav">Design &amp; Debugging Notes · Part 6 of 7 · <a href="/tags/octet/">Series index</a> · <a href="/posts/octet-05-protocol-and-product/">← Prev</a> · <a href="/posts/octet-07-protocol-spec/">Next →</a> · <a href="https://github.com/bi4wmslabs/octet">Source code</a></p>
</div>


When the board was laid out, we made room for 12 channel LEDs. Once software picked it up and we wrote the first indicator-language table, a field engineer stopped us with one question: "The device is recording data — which LED do I look at?" That was the moment we realized we had defined how 12 LEDs light up, but never defined **how a person uses them to judge state**.

## 1. The symptom: the LEDs light up, but nobody can say what they mean

The first version of the indicator language was pure "engineer thinking":

- Enable a channel and its LED lights up;
- On a fault, blink STATUS;
- One LED each reserved for storage and network.

In actual use, the problems came out one by one:

**First, the manual listed LEDs that do not exist.** The document listed CH1 through CH12, but CH11 and CH12 are not on the hardware at all — the PCB only has room for 10 channel LEDs. The first thing users do when they get a unit is count the LEDs, and when the count is wrong they assume they got a defective unit or the wrong firmware.

**Second, one LED carried two meanings.** CH9 and CH10 were originally designed to indicate the digital inputs DI1 and DI2, but there was nowhere else to put the storage alarm and network status, so they were pressed into double duty. The result: a user recording data sees CH9 blinking — he assumes a storage alarm, when in fact it is just DI1 getting a signal.

**Third, STATUS carried everything we had not given a home.** Power-up, ready, acquiring, fault, reboot — all squeezed onto one LED and distinguished by different blink rates. Nobody in the field is going to time a blink with a stopwatch.

The root cause in one sentence: **the indicator language was designed around "is the signal there?", not around "what does a person need to decide?"**

## 2. Investigation: an LED is product semantics, not debug output

Seeing this clearly takes a shift in perspective: an indicator LED is not there for a developer to read a register, it is there for a field engineer to make a **thirty-second judgment**.

The real needs in the field fall into only a handful of categories:

| What a person needs to judge | How it needs to be expressed |
|---|---|
| Is the device powered and alive? | Static, readable at a glance, no timing involved |
| Is the power supply healthy? | Steady on |
| Which channels are acquiring? | Steady on, one-to-one with the channels |
| Can storage still be written? | Only moves on an error, and it must be obvious at a glance that it is a *storage* problem |
| Is anyone connected on the network? | Static for "connected", blinking on an error |

That gives us three rules:

1. **One LED can have only one primary meaning.** Any reuse needs an explicit priority between a base state and an override state, and the LED must return to its base state on its own once the override clears.
2. **Normal states are static; only abnormal states move.** A glance should say "all good" — nobody should have to stare at a blink pattern to work out what is happening.
3. **The documentation must match the hardware one-to-one.** If the LEDs cannot be counted correctly, nothing else in the document can be trusted.

## 3. The fix: ten channel LEDs, three layers of meaning

The final indicator language sorts the LEDs into three layers by role:

**Layer one: two system LEDs.**

- **STATUS**: goes straight into a heartbeat on power-up (roughly 1 Hz breathing) to show the firmware is alive and the scheduler is running. This LED says nothing about business state — only "the system is not dead";
- **PWR**: power indicator, steady on.

**Layer two: eight channel LEDs.** CH1–CH8 map one-to-one to the analog channels, steady on when that channel is enabled for acquisition. There is no CH11 or CH12 — if it is not on the hardware it is not allowed in the documentation either, and both entries were deleted from the LED configuration.

**Layer three: two reused LEDs — CH9 = storage alarm, CH10 = network indicator.**

This layer was the focus of all the arguing, and the rule we settled on was "**base state + override state**":

- **Base state**: CH9 follows DI1, CH10 follows DI2. The LED lights when the digital input has a signal and goes dark when it does not — that gives two of the four DI lines an LED to watch, while the other two (DI3 and DI4) only push data and have no LED;
- **Override state**: when free space on the SD NAND drops below 10 MB, CH9 blinks fast at 5 Hz, **taking priority over** the DI1 follow display; when the host is connected CH10 stays steady on, and on link loss it blinks fast at 5 Hz, **taking priority over** DI2;
- **Recovery**: once the alarm clears or the network comes back, the override flag is cleared and both LEDs automatically return to their DI-following base state.

The recovery clause is the critical one. Override without recovery leaves the LED stuck in the alarm state until the user reboots — which is worse than having no alarm at all.

## 4. The result: from "counting LEDs" to "reading LEDs"

After the change, a field judgment became a matter of seconds:

- All dark → no power; check the supply;
- Only the STATUS heartbeat → powered up, but not acquiring;
- STATUS heartbeat plus some channel LEDs on → acquiring exactly those channels;
- CH9 blinking fast → storage space is low; go clear some files;
- CH10 blinking fast → the network is down; check the cable;
- CH9/CH10 steadily following their inputs → everything normal, the LEDs light when a signal is present.

We also rewrote the LED table in the manual, matching every LED to the physical unit and deleting everything that did not exist. This correction looks trivial, but it is where "documentation credibility" starts — once a user finds the document disagrees with the hardware, he discounts every technical explanation that follows.

## 5. Takeaways: three lessons about product details

1. **Features are for machines; semantics are for people.** How an LED lights is an electrical problem; how a person judges it is a design problem. The first gets implemented; the second often has nobody owning it.
2. **Reuse needs a priority and a recovery path.** Two meanings on one LED are not the scary part — what is scary is no explicit rule for switching between them, and no way back once you have switched.
3. **One-to-one documentation of the hardware is the basis of trust.** The cost of writing CH11 and CH12 that do not exist is not "fixing a line of text" — it is that the user starts distrusting the whole document.

*To be continued in the next part.*

---

> Originally published at [bi4wmslabs.github.io](https://bi4wmslabs.github.io/posts/octet-06-user-manual/). Migrated to bi4wms Labs with attribution.

{% include series-note-styles.html %}
