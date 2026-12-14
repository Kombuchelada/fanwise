---
title: Is your Intel Mac hot, slow or loud?
description: >-
  Why Intel Macs run hot, slow down and get loud, what kernel_task is doing, and what you can
  check and fix yourself, with or without a fan app.
---

Intel MacBooks and iMacs have a reputation for running hot, slowing down under load and spinning their fans up loudly. Some of that is by design, some of it has a cause you can find and fix, and some of it is what a fan curve changes.

These pages explain each one. Most of the advice needs no app at all.

{% assign help = site.pages | where_exp: "p", "p.url contains '/help/'" | where_exp: "p", "p.url != '/help/'" | sort: "order" %}
<ul class="k-cells cards">
{%- for p in help %}
  <li><a href="{{ p.url | relative_url }}">{{ p.title }}</a><p>{{ p.summary }}</p></li>
{%- endfor %}
</ul>

## The short version

1. **Find what's making the heat.** Open Activity Monitor, choose the CPU tab and sort by **% CPU**. A busy app or background task is the most common cause.
2. **Let the air in and out.** Use the Mac on a hard, flat surface, not a bed or a lap blanket.
3. **Think about age.** On a Mac that's several years old, dust in the fans and dried-out thermal paste make the same fans move less heat. That needs cleaning, not software.
4. **Then decide how you want the fans to behave.** macOS balances noise and temperature for you. A fan curve lets you lean one way or the other: quieter and warmer, or louder and cooler.
