<!--
  CurseForge page description — paste this into the project's Description
  editor on CurseForge. (CurseForge does not read your GitHub README.)
-->

# ManaTime

Clean, customizable **five second rule** and **mana tick** bars for World of Warcraft **Classic Era**.

Spending mana suspends your Spirit-based mana regeneration for five seconds, and the server regenerates on a continuous two-second tick — so every tick that lands inside that window returns nothing. ManaTime shows you both at once: how long the lockout has left, and exactly where the next tick falls inside it. A modern replacement for FiveSecondRule / FiveSecondTracker.

## Features

*   **Two bars** — the five-second rule countdown, and the two-second mana tick cycle, each moved and sized on its own.
*   **Out of your way** — the bars appear the moment you spend mana and fade out again as soon as regen resumes. Nothing sits on your screen while you're not casting.
*   **Regen cue** — the five-second bar flips to a color of your choosing as the window closes, so you catch it in your peripheral vision.
*   **Fully customizable** — choose any bar texture and font from LibSharedMedia, set font size and outline, pick your own bar / background / border / text colors, size each bar independently, and run the fill either way (full-to-empty or empty-to-full).
*   **Place it your way** — drag each bar anywhere and lock it down. While unlocked the bars stay visible and animate, so you can style them without casting.
*   **Profiles** — save different layouts and reuse them across characters.
*   **Accurate** — a mana-costing cast *and* a matching mana decrease are both required before the window starts, so a Clearcasting proc never starts a phantom five seconds, and Mana Burn or Drain Mana landing on you never does either. The tick cadence is extrapolated from the last observed tick, which is what keeps the tick bar meaningful *during* the window, when no mana is arriving to watch.
*   **Lightweight & standalone** — no other addons required.

## Getting started

1.  Install and reload.
2.  Type **/mt** to open the options window.
3.  Type **/mt unlock** to drag your bars where you want them, then **/mt lock**.
4.  Type **/mt help** to see all slash commands available.

Feedback and bug reports are welcome on the issue tracker.
