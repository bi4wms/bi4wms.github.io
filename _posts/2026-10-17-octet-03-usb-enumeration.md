---
title: "Every Init Returned OK, Yet the USB Device Never Appeared"
date: 2026-10-17 20:45:00 +0800
description: "Ten rounds of USB debugging: a missing PLL bit, a wrong endpoint direction, a cold-plug power sequence and a leaking BASEPRI."
categories: [Projects, OCTET]
tags: [usb, cdc, debugging, stm32h7, octet, daq001, iepe]
layout: post
toc: true
comments: true
permalink: /posts/octet-03-usb-enumeration/
series: "OCTET DAQ001 8-Channel IEPE Acquisition Unit"
series_no: 3
series_total: 7
---

<div class="bi-series">
  <p class="bi-series-name">OCTET DAQ001 · 8-Channel IEPE Acquisition Unit</p>
  <p class="bi-series-nav">Design &amp; Debugging Notes · Part 3 of 7 · <a href="/tags/octet/">Series index</a> · <a href="/posts/octet-02-architecture/">← Prev</a> · <a href="/posts/octet-04-debugging-adc-sd/">Next →</a> · <a href="https://github.com/bi4wmslabs/octet">Source code</a></p>
</div>


These were the two most absurd days of the whole project: `HAL_PCD_Init()` returned HAL_OK, the clock configuration returned HAL_OK, interrupt enable returned HAL_OK, and the UART log printed line after line—"initialization successful" seven or eight times over. Then we plugged it into a PC and Device Manager showed nothing. Not "unrecognized device"—**nothing at all**, as if the cable weren't plugged in.

## 1. The symptom: all green in the log, all dark on the host

The first pass followed the manual to the letter:

- Clock tree checked item by item; the 48 MHz USB clock was there;
- GPIO alternate functions and AF numbers verified digit by digit against the datasheet;
- Interrupt priorities and NVIC enable bits;
- Descriptor lengths and string indices.

Everything checked out. Every line in the log said success.

The tempting move at this point is to **keep reading the code**—for the tenth time. But the code had no new information left. The problem was that we couldn't see how far the device had actually gotten inside. What the UART can print is only "the progress I think I've made," not "the progress I actually made."

## 2. First step: don't hunt the bug—build a pair of eyes

So we stopped hunting the bug and did two things instead:

**Give the device an "LED EKG."** We inserted an LED on/off after each key point in initialization, with different blink rhythms standing for different stages. Wherever the program reached, the LED pattern stayed; if it ran off the rails, the pattern froze. That turned an "invisible black box" into a progress bar you could read.

**Go bisection.** Load one module at a time: clocks alone first, then PCD initialization, then interrupts, then the class driver. Whatever step makes the device disappear when you add it is where the problem lives—no more guessing.

With those two tools in hand, the remaining problems started showing themselves one by one.

## 3. First real bug: the direction bit in the endpoint address

EP0's configuration looked perfectly normal in the log, but reading the registers back with the debugger showed the endpoint's direction bit was wrong.

A USB endpoint address is 8 bits: the low four are the endpoint number, the top bit is direction (IN/OUT). We'd written the port number out of habit, so the direction bit landed in the wrong place—EP0 ended up configured for a direction that doesn't exist. The host sent a SETUP packet, the device had no usable receive endpoint, and **enumeration never even got to its first step**.

The initialization functions returned OK all the way through because they only checked "did the write go in," not "was the write correct." It's a classic embedded trap: **success returned by a peripheral driver means the register write succeeded, not that the feature works.**

## 4. Second bug: two USB cores, paired the wrong way

The STM32H7 has two USB controllers: OTG_FS (full-speed) and OTG_HS (high-speed). The board uses a full-speed PHY, but the code carried initialization paths for both cores.

The catch: if the clock and PHY configuration went to HS while interrupts and endpoint initialization went to FS (or the other way around), both sides "succeed" but the data path is never actually connected. Nothing in the log reveals this kind of error—both functions return OK.

The test is crude but effective: **keep one core and comment out the other's code completely**, then run again. If the device shows up, the two code paths had been stepping on each other.

## 5. Third bug: a power issue that only shows up on cold plug

With the first two fixed, hot plug—power on first, then connect the cable—enumerated fine. But connect the cable with the power off and then power up, and the device vanished again.

What's different? On a hot plug the host is already ready and the device's PHY is settled. On a cold plug the device powers up before it's connected to the host, so the PHY's supply and reset timing don't line up with the host's detection sequence—the host gives up detecting before the device is ready.

The fix was to reorder the PHY's power-up and reset sequence to the host's timing, making sure reset release happens after VBUS detection. No lab hot-plug test would ever catch this—**only the field habit of connecting the cable before powering on exposes it**.

## 6. Tail end: two "small" bugs, half a day each

**EP0 skipped.** An early return in a class-driver callback left SETUP packets unhandled in some cases. The symptom: the host recognized the device but couldn't fetch its configuration and sat at "Installing device" indefinitely.

**BASEPRI leak.** This was the nastiest one: a critical section raised BASEPRI and failed to restore it on exit. Every interrupt below that priority was then masked permanently—USB included. The device worked for a few seconds and then disappeared, as regularly as thermal shutdown. Reading code would almost never surface this; we finally caught it by watching the BASEPRI register in the debugger and seeing when it went nonzero.

## 7. Takeaways: five hard-won USB debugging lessons

1. **A driver returning OK doesn't mean the feature works.** Read back the actual register values for key peripherals; don't trust the write function's return value.
2. **When you can't see, build eyes first.** An LED heartbeat plus stage indicators costs ten minutes and turns guessing into seeing.
3. **Bisection is the most reliable way to localize a fault.** Add one module at a time and the boundary of the problem shrinks on its own. It's an order of magnitude more efficient than reading through all the code.
4. **If hot plug passes, you still have to test cold plug.** Power habits in the field differ from the lab; connecting the cable before powering on is the most common sequence.
5. **Watch for leftover interrupt-mask bits.** Critical sections must be entered and exited in pairs, and every early return needs a check that restoration wasn't skipped—bugs like this look almost exactly like hardware failures.

*To be continued in the next part.*

---

> Originally published at [bi4wmslabs.github.io](https://bi4wmslabs.github.io/posts/octet-03-usb-enumeration/). Migrated to BI4WMS LABS with attribution.

{% include series-note-styles.html %}
