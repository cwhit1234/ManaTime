<!--
  CurseForge page description — paste this into the project's Description
  editor on CurseForge. (CurseForge does not read your GitHub README.)
-->

# ManaTime

A clean, customizable **five second rule** bar for World of Warcraft **Classic Era**.

One bar, two states. At rest it rides the server's two-second mana regen tick in **green**. Spend mana and the same bar turns **red** and counts down the five seconds your Spirit regen is suspended — so you can see at a glance how many ticks that cast is costing you. When it swings back to green you're regenerating again. A modern replacement for FiveSecondRule / FiveSecondTracker.

## Features

*   **One bar, two states** — green while the mana tick is running, red while the five second rule has your regen suspended. No second bar to place and no extra clutter.
*   **Fully customizable** — choose any bar texture and font from LibSharedMedia, set font size and outline, pick your own state / background / border / text colors, size the bar however you like, and run the fill either way (full-to-empty or empty-to-full).
*   **Place it your way** — drag the bar anywhere and lock it down.
*   **Live preview** — the config window walks the full cycle (five second rule, then tick) so both colors are visible before you commit to them.
*   **Profiles** — save different layouts and reuse them across characters.
*   **Accurate** — a mana-costing cast *and* a matching mana decrease are both required before the window starts, so a Clearcasting proc never starts a phantom five seconds, and Mana Burn or Drain Mana landing on you never does either. The tick cadence is extrapolated from the last observed tick, which is what keeps the bar honest *during* the window, when no mana is arriving to watch.
*   **Lightweight & standalone** — no other addons required.

## Getting started

1.  Install and reload.
2.  Type **/mt** to open the options window.
3.  Type **/mt unlock** to drag the bar where you want it, then **/mt lock**.
4.  Type **/mt help** to see all slash commands available.

Feedback and bug reports are welcome on the issue tracker.
