---
title: Products
description: "Explore open hardware products from BI4WMS LABS, including IEPE data acquisition boards and compact engineering tools."
icon: fas fa-microchip
order: 1
---


BI4WMS LABS designs and sells small batches of hardware for engineers,
researchers, and makers. Every product starts as a real engineering problem,
is documented in the open, and is validated with measurements before it is
offered for sale.

Prices below are target retail ranges for planning, not confirmed final prices.
They must be recalculated from actual BOM, assembly, shipping, platform fees,
and after-sales costs.

| Product | Form | Target price | Primary customer | Status |
|---|---|---:|---|---|
| SimpleFOC Controller | PCBA / DIY kit | $39–89 | Robotics and motor-control developers | First commercial release |
| Word Clock | Finished unit / DIY kit | $69–129 | DIY, design, and gift market | Market validation |
| USB DAQ (OASIS-ERIS based) | PCBA / complete device | $199–499 | Research, acoustics, vibration, industrial R&D | Engineering validation |
| Acoustic Camera | Dev kit / instrument | TBD | Acoustic research and equipment inspection | Long-term flagship |

## 01 — SimpleFOC Controller

![SimpleFOC tail-mounted controller PCBA](/assets/img/simplefoc-crop.jpg)

A tail-mounted BLDC motor control board built around STM32F103CBT6 with a
magnetic encoder interface, complete motor mounting support, firmware examples,
and measured test results.

- **Use cases:** gimbal motors, robotics joints, motor-control teaching
- **Included:** schematic, PCB, BOM, firmware source, assembly guide, test notes
- **Source:** [github.com/bi4wms/SimpleFOC](https://github.com/bi4wms/SimpleFOC)

## 02 — Word Clock

![English-layout word clock](/assets/img/wordclock-crop.jpg)

An 11×10 Chinese-layout word clock with weekday, weather, and 1 °C temperature
readout, configured from a phone browser.

- **Use cases:** DIY projects, design objects, customized gifts
- **Included:** PCB, silkscreen film, firmware, English manual, assembly guide
- **Source:** [github.com/bi4wmslabs/Multilayout-ESP-Wordclock-ZH](https://github.com/bi4wmslabs/Multilayout-ESP-Wordclock-ZH)

## 03 — USB DAQ (OASIS-ERIS based)

![8-channel IEPE data acquisition board](/assets/img/oasis-daq-rotated.jpg)

This board is a hardware revision of the open **OASIS-ERIS** 8-channel IEPE DAQ.
The firmware and host software remain compatible with the original project.
Compared with the reference design, this revision adds input/interface
protection and replaces the power-supply regulator with a more cost-effective
part.

For the original architecture, specifications, validation results, and design
rationale, please refer to the official OASIS documentation:

- [OASIS-ERIS hardware — KiCad design files](https://gitlab.com/oasis-acquisition/oasis-eris-hardware)
- [OASIS project group — firmware, GUI/TUI, API, quickstart](https://gitlab.com/oasis-acquisition)
- [ERIS design paper](https://arxiv.org/abs/2607.22061)

- **Use cases:** vibration analysis, acoustics, sensor research, lab instrumentation
- **Focus:** sampling rate, noise floor, dynamic range, clock accuracy, drivers
- **Status:** engineering validation, test report, and customer interviews first —
  no mass production until the design and demand are proven

## 04 — Acoustic Camera

A long-term flagship concept: microphone array, FPGA real-time processing,
sound-source localization, and heat-map visualization.

- **Status:** concept and algorithm validation; pricing intentionally undecided

## What is open, and what is paid

The design files stay open. The paid part is the working hardware, tested
assembly, documentation convenience, and engineering time.

| Free and open | Paid |
|---|---|
| Schematic source files | Assembled PCBA |
| PCB source files | Finished instruments |
| BOM | Tested DIY kits |
| Gerber files | Assembly services |
| Firmware source | Custom firmware development |
| Basic documentation | Calibration, testing, and support |
| Design change history | Professional engineering consulting |

We do not hide the core source files of an open-source project behind a paywall.
Paid content is limited to convenience, additional analysis, test reports,
assembly data, and services.

## Licensing

| Content | Intended license |
|---|---|
| PCB and hardware design | CERN-OHL-P-2.0 or CERN-OHL-S-2.0 |
| Firmware | MIT or Apache-2.0 |
| Technical articles | CC BY 4.0 |
| Images and design documents | CC BY 4.0 |

Brand names, logos, and trademarks are separate from the open hardware license
and are not granted by it.

## Buying and inquiries

Sales channels are being prepared. For samples, bulk pricing, or custom
assembly, use the [contact page](/contact/) with a short description of the
quantity and application.

Source files and license terms for the open-source projects behind these
products are listed on the [Open Hardware](/open-hardware/) page.
