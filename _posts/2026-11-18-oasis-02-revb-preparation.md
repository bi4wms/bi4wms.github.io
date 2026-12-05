---
title: "OASIS-ERIS 8-Channel IEPE DAQ - Part 2: Preparing Revision B"
date: 2026-11-18 20:00:00 +0800
description: "A JLCPCB sponsorship, a reply from the original author, two budget cuts, a footprint mismatch, and an AD7606C-18 sample - the story behind revision B."
categories: [Projects, OASIS-ERIS]
tags: [iepe, oasis, jlcpcb, revb, oasis-eris]
layout: post
toc: true
comments: true
image: /assets/img/oasis-eris/02-revb-3d.png
permalink: /posts/oasis-02-revb-preparation/
series: "OASIS-ERIS 8-Channel IEPE DAQ - Replication and Improvement"
series_no: 2
series_total: 4
---

<div class="bi-series">
  <p class="bi-series-name">OASIS-ERIS 8-Channel IEPE DAQ · Replication &amp; Improvement</p>
  <p class="bi-series-nav">Part 2 of 4 · <a href="/posts/oasis-01-project-intro/">← Previous</a> · <a href="/tags/oasis/">Series index</a> · <a href="/products/">Project page</a> · <a href="/posts/oasis-03-bring-up-debugging/">Next →</a></p>
</div>

> This is part 2 of the series. The previous post covered how this project came about and the thinking behind the derivative, ending with my failed attempt to hand-solder the ESP32-S3. This one is about some of the people and things I encountered while preparing the second version—sponsorship, cross-border emails, and the frustration of a tight budget.

The previous post briefly introduced OASIS, the open-source 8-channel data acquisition board (see [01 Project Introduction](/posts/oasis-01-project-intro/)). Then I found the ESP32 difficult to solder, so I decided to go straight to an assembly house this time.

That's where things started to get interesting.

## JLCPCB Reaches Out

Right at that moment, JLCPCB contacted me, offering to sponsor the project with a payment coupon of up to USD 140 for a single order.

The timing couldn't have been better—I was worrying about the soldering problem, and money just fell from the sky. I contacted them without hesitation, explained the project, and uploaded the production files. I also did one more thing: removed the relevant OASIS silkscreen logo. Since this version is my own derivative, with a modified design, I renamed it **8Ch-IEPE-DAQ-revB**.

![revB 3D render with the silkscreen changed to 8Ch-IEPE-DAQ-revB](/assets/img/oasis-eris/02-revb-3d.png)

## Writing to the Original Author

I also reached out to the OASIS author. After all, my work builds on his open-source design, so saying hello is basic courtesy—and I wanted to hear his take on it as well.

I got a reply soon, from Oliver Maximilian Zobel himself. Translated from the original email, it said:

> Dear BI4WMS,
> It's great to hear that you find our open-source hardware project useful. We don't have any plans for mass production at the moment; we only make one or two boards on request for customers. That said, I'm really looking forward to seeing what you've done with our board. Please feel free to keep in touch.

![Reply from OASIS author Oliver Zobel](/assets/img/oasis-eris/02-author-reply.png)

It's heartening to get that kind of response from the author of an open-source project. Instead of saying "don't touch my design," he said "I'm looking forward to your derivative"—that's the open-source community at its best.

## Two Real Problems: Money

The plan looked great on paper, and a USD 140 coupon seemed like a generous amount—but as soon as I pulled up the assembly list, two problems surfaced.

**First: the ADC7606C-18 is too expensive.** Including this chip in the assembly alone pushes the cost past USD 140. There was no choice—I had to drop the chip from the assembly and figure something else out.

**Second: the WS2812 LED issue.** This LED can only be used with standard double-sided assembly, and even with standard double-sided assembly the cost still exceeds USD 140 after removing the ADC7606C-18. So I dropped this LED too; it doesn't affect the overall functionality.

That's what hardware is like—the budget is a hard constraint. It's not that I didn't want to assemble them; the money just wasn't enough. Everything I removed can be added back later; get the board running first.

## JLCPCB's Confirmation Email

JLCPCB was quite responsible about production and assembly, and emailed to confirm engineering issues before proceeding. This is the English email I received:

> Hi there,
> Sorry to bother you, but before we proceed with your SMT order, there are a few things we'd like to confirm with you.
> As shown below, it seems that the package of the part (LS1) does not match the corresponding pads on the PCB, so we are unable to assemble it.
> We have three options for you to choose from, as follows:
> A — We enable the "replace part" button for you so that you can re-select the correct part.
> B — We leave this part unpopulated and refund the cost of the mismatched part so that we can proceed. Please note that we cannot ship the unsoldered part together with the PCB due to customs clearance issues.
> C — Cancel this PCB order and the SMT order, and place a new one.
> Please consider and advise which option suits you best: A, B, or C?
> Your early reply will be highly appreciated. Thank you very much!
> Best regards,
> Doris

![Footprint mismatch marked in JLCPCB's email (3D view)](/assets/img/oasis-eris/02-buzzer-footprint.png)

In other words, one component's footprint doesn't match the PCB pads, so it can't be assembled. They gave me three choices—A: re-select the part; B: leave it unpopulated and refund; C: cancel the order and place a new one.

## Choosing None of Them

The buzzer on the board was physically a bit oversized, and JLCPCB offered three solutions, but I picked none of them and simply asked them to handle it by hand ^-^.

Some problems can't be solved by engineering options; doing it by hand is more direct.

## Where the ADC Ended Up

The ADC7606C-18 is just too expensive—over RMB 300. I managed to request a sample from ADI, and they only sent one—it really is that pricey, so getting even one was more than generous.

![AD7606C-18 sample sent by ADI (anti-static bag)](/assets/img/oasis-eris/02-adi-sample.png)

With the chip in hand, I'll deal with soldering later.

## The Boards Are on Their Way

I received the email notification that the boards had been assembled and shipped.

![JLCPCB shipping notification email](/assets/img/oasis-eris/02-jlcpcb-ship.png)

Now I just wait for the boards so I can debug them.

## Prototyping Support

This board was prototyped and assembled with support from JLCPCB. If you also want to prototype your own project, you can register with JLCPCB and place an order through this link: [https://jlcpcb.com/hk?from=BI4WMS](https://jlcpcb.com/hk?from=BI4WMS).

*To be continued in the next part.*

---

> Originally published at [bi4wmslabs.github.io](https://bi4wmslabs.github.io/posts/oasis-02-revb-preparation/). Migrated to bi4wms Labs with attribution.

{% include series-note-styles.html %}
