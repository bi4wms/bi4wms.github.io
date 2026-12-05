---
title: "OASIS-ERIS 8-Channel IEPE DAQ - Part 1: Project Overview"
date: 2026-11-01 20:00:00 +0800
description: "Why rebuild an open-source IEPE acquisition board: the TUM original, the licence combination, the gaps for real deployments, and the first hand-soldering attempt."
categories: [Projects, OASIS-ERIS]
tags: [iepe, oasis, esp32-s3, pcb, oasis-eris]
layout: post
toc: true
comments: true
image: /assets/img/oasis-eris/01-board-compare.jpeg
permalink: /posts/oasis-01-project-intro/
series: "OASIS-ERIS 8-Channel IEPE DAQ - Replication and Improvement"
series_no: 1
series_total: 4
---

<div class="bi-series">
  <p class="bi-series-name">OASIS-ERIS 8-Channel IEPE DAQ · Replication &amp; Improvement</p>
  <p class="bi-series-nav">Part 1 of 4 · <a href="/tags/oasis/">Series index</a> · <a href="/products/">Project page</a> · <a href="/posts/oasis-02-revb-preparation/">Next →</a></p>
</div>



<div class="bi-official-links">
<p><strong>Official references:</strong> <a href="https://gitlab.com/oasis-acquisition/oasis-eris-hardware" rel="noopener">ERIS hardware (KiCad)</a> · <a href="https://gitlab.com/oasis-acquisition" rel="noopener">OASIS project group</a> · <a href="https://arxiv.org/abs/2607.22061" rel="noopener">ERIS design paper</a></p>
</div>

> This is Part 1 of the "OASIS-ERIS Eight-Channel IEPE Acquisition Board" series. These four posts document the complete journey of an acquisition board, from topic selection and board revisions to prototyping, debugging, and final verification. This post covers the project's origins and the ideas behind the modified build; the second covers what happened while finding someone to assemble the board; the third is the bring-up and debugging log; and the fourth records the connection verification.

Recently I came across an open-source acquisition system project called **OASIS**.

OASIS stands for *Open Acquisition System for IEPE Sensors*, that is, "an open-source acquisition system for IEPE sensors." It was developed by the Chair of Applied Mechanics at the Technical University of Munich (TUM) (D. J. Rixen's team, with Oliver M. Zobel as first author of the paper), with the code and design files hosted on GitLab (gitlab.com/oasis-acquisition). The hardware is licensed under CC-BY 4.0 and the software under MIT—this combination of licenses is key: the hardware can be modified for commercial use with attribution, and the software can be integrated into closed-source products, leaving plenty of room for derivative works.

Its starting point is clear: commercial modal testing DAQs are expensive, so teachers and students can only share a limited number of channels. In teaching settings (dozens of people running experiments at the same time) or high-risk settings (drones, race cars, test benches that can damage hardware), low-cost acquisition boards that can be freely copied are actually more valuable—if one breaks, no big deal, and every student can have their own.

The board connects to IEPE-interface sensors for vibration, sound, and so on, capturing the raw vibration or abnormal-noise data of a device, then saving it or streaming it in real time to a platform for analysis. My own work involves building hardware for related monitoring systems, so when I saw this project, some ideas for optimization naturally came to mind.

## Shortcomings of the Original Project

The project's hardware is mainly geared toward experimental research. For real industrial or commercial applications, there is still room to optimize reliability, stability, and the hardware design. This isn't to say it's poorly made—it was positioned as a research tool from the start; it just doesn't fully overlap with the scenario I want to use it in.

## Directions for Optimization

For the original project, I mainly wanted to do two things:

**First, optimize the hardware design.** Adjust the design of the power supply and reference voltage chips, switch to more commonly used chips, add interface protection, and so on. Research projects often use specific components that are hard to source for mass production and repair; switching to common parts makes later maintenance much easier.

**Second, make the software easier to use.** The official software is inconvenient to use and rather cumbersome to install. I used AI assistance to generate an executable file that users can run with a double-click, without having to set up a Python environment. This part has already reached a milestone, and I'll write a separate post about it later.

## Current Status of the Project

The first version of the hardware design is essentially complete. I plan to make 2–3 boards first and debug the PCBA. Later I'll consider designing and making a 3D-printed enclosure.

In the image below, the modified version is on the left and the official OASIS-ERIS is on the right. You can see that the overall layout follows the same lineage, but the power supply, reference, and interface sections have all been changed, and the silkscreen has been swapped for my own markings.

![The optimized version on the left, the official OASIS-ERIS on the right](/assets/img/oasis-eris/01-board-compare.jpeg)

After getting the first version of the board, I first placed the resistors and capacitors, planning to solder the chips and other large components myself.

![The first-version board with the SMD resistors and capacitors placed](/assets/img/oasis-eris/01-first-pcb.jpeg)

As it turned out, I ran into trouble soldering the ESP32-S3 chip, and both the chip and the PCB ended up ruined.

![Failed hand soldering of the ESP32-S3](/assets/img/oasis-eris/01-esp32-fail.jpeg)

Hand soldering a QFN-packaged ESP32-S3 is genuinely difficult—the pads are on the underside of the chip, and without a hot air gun and stencil it's hard to ensure every solder joint is reliable. The lesson from this step: either use a stencil and hot air gun, or just hand it off to an assembly house.

So I'm planning to start over—the next version has to get the ESP32-S3 chip soldered properly. Since hand soldering is difficult, I'll find a professional assembly service.

*To be continued in the next part.*

---

> Originally published at [bi4wmslabs.github.io](https://bi4wmslabs.github.io/posts/oasis-01-project-intro/). Migrated to bi4wms Labs with attribution.

{% include series-note-styles.html %}
