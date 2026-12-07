---
title: "Acoustic Emission Sensor Signal Chain Design"
date: 2026-12-02 09:00:00 +0800
categories: [Projects, Acoustics]
tags: [AE Sensor, IEPE, Analog, Filter, GI35, AD4004, AD7606]
layout: post
toc: true
comments: true
description: >-
  A GI35 acoustic emission sensor with a built-in 40 dB preamp: datasheet readings,
  two-wire feeding, gain sizing against ADC choices, and a 20-60 kHz bandpass chain.
image: https://bi4wmslabs.github.io/assets/images/acoustics/gi35-calibration.png
---

Design note, 2026-12-02. The part is a GI35 acoustic emission sensor with a built-in 40 dB preamp, 40 kHz resonance, 15–70 kHz range. This write-up covers the datasheet readings, the two-wire feeding question, gain sizing against ADC choices, and the 20–60 kHz bandpass chain. The numbers here come from the datasheet, the calibration certificate and a design calculation — not from a bench measurement of my own board.

## 1. What the datasheet actually says

Chinese spec sheet:

![GI35 Chinese specification table](https://bi4wmslabs.github.io/assets/images/acoustics/gi35-spec-cn.png)

Resonance 40 kHz, range 15–70 kHz, sensitivity peak >75 dB, ceramic face, SMA side connector, 22 × 42.6 mm, 79 g. The last column reads "40dB28V" — integral preamp, 40 dB, 28 V.

The English sheet adds an item the Chinese one leaves out:

![GI35 English specification, output impedance marked](https://bi4wmslabs.github.io/assets/images/acoustics/gi35-spec-en.png)

**Preamp. Impedance 50 Ω.** This one is easy to misread. It is the Thevenin equivalent output impedance of the preamp at the signal frequency — a source impedance, not a DC load resistor sitting between the core and ground. The 28 V supply current is not 28 V / 50 Ω.

Supply is where the real surprise was. The usual back-of-envelope for these sensors is 24–30 V at 2–10 mA. I asked the manufacturer; the answer was **24–30 V DC, current no less than 70 mA**. That is an order of magnitude above the estimate, so the supply chain has to be re-sized around 70 mA rather than 10 mA.

## 2. Reading the calibration curve

Certificate for serial A010:

![GI35 frequency response calibration certificate, serial A010](https://bi4wmslabs.github.io/assets/images/acoustics/gi35-calibration.png)

The vertical axis says `Sensitivity dB ref 1 V/(m/s)`. That reference matters — it is a velocity sensitivity, and the definition is:

![Sensitivity dB definition](https://bi4wmslabs.github.io/assets/images/acoustics/db-definition.png)

`S_dB = 20·log10( S / (1 V/(m/s)) )`

![Sensitivity conversion formula](https://bi4wmslabs.github.io/assets/images/acoustics/db-conversion.png)

Converting back gives 0 dB = 1 V/(m/s) = 1 mV/(mm/s). So 60 dB is 1000 V/(m/s), 78 dB about 7.9 V/(mm/s), 84 dB about 15.8 V/(mm/s).

Read off the A010 curve:

- 24 kHz and 31 kHz peaks ≈ 84 dB ≈ 15.8 V/(mm/s)
- 40 kHz ≈ 78 dB ≈ 7.9 V/(mm/s)
- 70 kHz ≈ 60 dB ≈ 1 V/(mm/s)
- 100 kHz ≈ 52 dB ≈ 0.4 V/(m/s) — careful, that last one is per metre, i.e. 0.0004 V/(mm/s)

A concrete example: at 40 kHz with 1 µm/s surface velocity (0.001 mm/s), the sensor puts out roughly 7.9 × 0.001 = 7.9 mV. At 10 µm/s it is 79 mV. That is the scale the following stage has to work with.

## 3. Why a constant-voltage preamp needs a feed inductor

The sensor has two wires: coax core and shield. Signal rides on 28 V DC, so it is a two-wire feed. The same core has to present different impedances to DC and to AC — DC goes through a feed inductor into the preamp supply pin, AC goes through a coupling capacitor to the output. The inductor is near a short at DC and high impedance over 20–80 kHz, which is what separates the two.

![Two-wire sensor DC and AC equivalent circuits](https://bi4wmslabs.github.io/assets/images/acoustics/bias-tee.png)

This is the same job a bias tee does. The interesting part is why IEPE sensors don't need one:

![IEPE constant-current feed versus AE constant-voltage feed](https://bi4wmslabs.github.io/assets/images/acoustics/iepe-vs-ae-feed.png)

An IEPE sensor is fed from a current source, and a current source is already high impedance to AC. It plays the inductor's role by itself. The preamp here is constant-voltage fed, and a voltage source has output impedance near zero — it would short the signal to ground. So the inductor has to be added deliberately to fake a high impedance. A 2.2 mH part does that.

Also worth noting: 70 mA through a feed inductor is not the same design problem as 4 mA through one. Check the inductor's DC resistance and current rating before picking the part.

## 4. Gain sizing

Two different dB scales show up in the literature and they are easy to mix up. The ">75 dB" in the sensor table is velocity sensitivity referenced to 1 V/(m/s). The 35–90 dB used in AE monitoring is voltage dB referenced to 1 µV. Similar numbers, different meaning.

![Sensor output and post-amplifier gain window](https://bi4wmslabs.github.io/assets/images/acoustics/gain-window.png)

Measured partial-discharge data from a PAC DiSP-24 system with an R15I built-in-preamp sensor (same class as this one):

![Transformer partial discharge measurements](https://bi4wmslabs.github.io/assets/images/acoustics/ae-db-table.png)

| AE dB (ref 1 µV) | Output | Context |
|---|---|---|
| 35–40 dB | 56–100 µV | site threshold / background |
| ≤55 dB | ≤0.56 mV | weak discharge |
| 75 dB | 5.6 mV | pencil-lead break, 0.5 mm HB at 100–140 mm |
| 90 dB | 31.6 mV | strong discharge |

So the sensor output sits in tens of µV to tens of mV. The built-in 40 dB preamp has already multiplied the bare piezo signal by 100; the following stage does not need another few hundred thousand.

With AD4004 (VREF 5 V, bias 2.5 V, ±2.5 V swing):

![Post-amplifier gain options](https://bi4wmslabs.github.io/assets/images/acoustics/gain-table.png)

×50 (about 34 dB) is the sweet spot:

- Noise is not the limit. The preamp output noise is around 20 µVrms; ×50 gives 1 mVrms. The AD4004's 37 µVrms referred to input is only 0.74 µV — well below the sensor noise. More gain cannot improve SNR, it just saturates sooner.
- Weak discharge still resolves: 0.56 mV × 50 = 28 mV ≈ 370 LSB.
- Strong discharge has headroom: 32 mV × 50 = 1.6 V, leaving 0.9 V to the rail.

With AD7606C-18 on its ±10 V range, ×20 is enough; in some cases no extra gain is needed at all.

For the wide dynamic range (35–90 dB, 55 dB span), a two-step PGA (×10 monitor / ×100 inspect on trigger) is the flexible option. A fixed ×50 also works if the application only needs a present/absent decision and can tolerate clipping on strong discharge. The trigger threshold at 35–40 dB works out to 56–100 µV at the sensor, 2.8–5 mV after ×50.

One thing to settle before fixing any gain: do a pencil-lead break. Snap a 0.5 mm HB lead 100–140 mm from the sensor; output should hit 75 dB (about 5.6 mV) with channel-to-channel error inside ±5 dB. Use that measured number to set the gain — literature values are a starting point only.

Transformer sites are also noisier than the discharge itself. Fans, oil pumps and magnetostriction sit right in the sensor's 15–70 kHz band. PAC puts the analog filter at 100–400 kHz on site; this sensor works below that, in the mechanically busy part of the spectrum. An analog bandpass before the amplifier plus a software criterion combining amplitude, 10 µs–3 ms duration and mains correlation does more for detection rate than piling on gain.

## 5. The 20–60 kHz bandpass chain

The constraint is a low end that rejects mechanical noise and a high end that stays flat to 60 kHz while also providing anti-aliasing at 1 MSPS. Single-pole RC will not do it. The chain is 2-pole high-pass → gain stage → 4-pole low-pass.

Three corner frequencies:

- **High-pass at 15 kHz.** Butterworth is −3 dB at fc; 15 kHz costs only 1.2 dB at 20 kHz, while pushing 5 kHz mechanical noise down 19 dB and 50 Hz down 99 dB.
- **Low-pass at 80 kHz.** At 60 kHz the loss is 0.4 dB, and 500 kHz (Nyquist at 1 MSPS) is already −64 dB — enough to double as the anti-aliasing filter. Setting fc to 60 kHz would drop the signal itself by 3 dB at 60 kHz.
- **Gain in the middle.** Total ×31 = gain stage ×12 × low-pass A's 1.152 × low-pass B's 2.235. For ×50, change the gain stage to ×20 (Rf = 19 kΩ).

| Stage | Topology | Values | Components |
|---|---|---|---|
| High-pass | 2-pole Sallen-Key, Butterworth, unity gain | fc = 15 kHz, Q = 0.707 | C1=C2=10 nF C0G; R1=1.5 kΩ, R2=750 Ω (1%) |
| Gain | non-inverting | ×12 (or ×20) | Rf=11 kΩ, Rg=1 kΩ; ×20 → Rf=19 kΩ |
| Low-pass A | 2-pole Sallen-Key | fc=80 kHz, Q=0.541, K=1.152 | C1=C2=2.2 nF C0G; R1=R2=910 Ω; Rg=10 kΩ, Rf=1.54 kΩ |
| Low-pass B | 2-pole Sallen-Key | fc=80 kHz, Q=1.307, K=2.235 | C1=C2=2.2 nF C0G; R1=R2=910 Ω; Rg=4.7 kΩ, Rf=5.8 kΩ |
| ADC drive | passive RC | charge-kickback filter | 200 Ω + 180 pF |

The easy mistake here is using Q = 0.707 for both low-pass sections. A 4th-order Butterworth needs 0.541 and 1.307. Two 0.707 sections cascade to −6 dB at fc and the passband edge collapses. For Sallen-Key, K = 3 − 1/Q, hence K = 1.152 and 2.235; the two gains multiply to 2.57 and have to be counted in the total.

Expected response:

| Frequency | High-pass | Low-pass | Total |
|---|---|---|---|
| 10 kHz | −7.8 dB | ~0 dB | −7.8 dB |
| 20 kHz | −1.2 dB | ~0 dB | −1.2 dB |
| 24 kHz | −0.6 dB | ~0 dB | −0.6 dB |
| 40 kHz | −0.1 dB | −0.02 dB | −0.1 dB |
| 60 kHz | ~0 dB | −0.42 dB | −0.42 dB |
| 80 kHz | ~0 dB | −3 dB | −3 dB |
| 100 kHz | ~0 dB | −8.4 dB | −8.4 dB |
| 500 kHz | ~0 dB | −63.7 dB | −63.7 dB |

The 24–53 kHz region, where this sensor is most sensitive, stays within 0.6 dB.

Implementation details that matter:

- Bias every op-amp non-inverting input to VREF/2 = 2.5 V, buffered from a divider — not VCC/2 directly. Output common mode is also 2.5 V; AD4004's IN− goes to AGND. Input is AC-coupled, so each stage re-establishes the 2.5 V common mode.
- ADA4807-1/2 is enough (180 MHz, 1 mA). Four active stages fit in two dual op-amps. Keep feedback resistors in the 1–12 kΩ range rather than tens of kΩ.
- Resistors 1%, capacitors C0G/NP0. X7R loses 10–20% capacitance under 2.5 V DC bias, which shifts Q and fc enough to change the passband shape.
- At 20 kHz the high-pass input impedance is about 1.6 kΩ; the sensor's 50 Ω source causes roughly 3% division (−0.15 dB). No extra buffer needed.
- Switchable gain: swap the gain-stage Rf between 11 kΩ and 19 kΩ with an analog switch for ×31 / ×51, or replace the stage with a PGA such as AD8250. Default low, switch high on trigger.
- Keep filter capacitors tight to the op-amp pins and ground, solid analog ground plane, and keep the LT8330 switching node and feed inductor away from this chain.

If four active stages are too many parts, a switched-capacitor filter (LTC1068, MAX297 8th-order elliptic) sets fc from a clock and has a very steep stopband. The cost is clock feedthrough noise — for a few-mV AE signal that needs measuring on the bench. Analog active filtering is the safer default.

Verification: sweep 5 kHz to 100 kHz and check that 20 kHz and 60 kHz are within about 0.8 dB of each other, 10 kHz is down 8 dB, 100 kHz down 8 dB and 500 kHz down more than 60 dB. Then do the pencil-lead break and work backwards from the measured amplitude to confirm the gain. A correct sweep curve alone does not mean the gain is right.
