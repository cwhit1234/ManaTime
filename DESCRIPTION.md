<!--
  CurseForge page description — paste this into the project's Description
  editor on CurseForge. (CurseForge does not read your GitHub README.)
-->

# ManaTime

A clean, customizable **five second rule** bar for World of Warcraft **Classic Era**.

One bar, two states. At rest it rides the server's two-second mana regen tick in **green**. Spend mana and the same bar turns **red** and counts down the five seconds your Spirit regen is suspended — so you can see at a glance how many ticks that cast is costing you. When it swings back to green you're regenerating again. A modern replacement for FiveSecondRule / FiveSecondTracker.

## Features

*   **One bar, two states** — green while the mana tick is running, red while the five second rule has your regen suspended. No second bar to place and no extra clutter.
*   **Always where you left it** — the bar sits on screen for any mana-using class, counting down to the next tick, and switches to the five-second countdown the moment you spend mana. It stays hidden entirely for warriors and rogues.
*   **Readable at a glance** — an optional label naming the current state and an optional one-decimal countdown, in any LibSharedMedia font at any size, with or without an outline.
*   **Style it** — any LibSharedMedia bar texture, your own colors for each state plus the background, border and text, free sizing, and a fill that either drains full-to-empty or fills empty-to-full.
*   **Place it your way** — drag the bar anywhere and lock it down. The position is saved per profile.
*   **Live preview** — the config window walks the whole cycle, five second rule then tick, so both colors are visible before you commit to them.
*   **Profiles** — create, copy, delete and reset layouts, and pick one per character.
*   **Accurate** — a mana-costing cast *and* a matching mana decrease are both required before the window starts, so a Clearcasting proc never triggers a phantom five seconds, and Mana Burn or Drain Mana landing on you never does either.
*   **Lightweight & standalone** — no other addons required.

## Getting started

1.  Install and reload.
2.  Type **/manatime** to open the options window.
3.  Type **/manatime unlock** to drag the bar where you want it, then **/manatime lock**.
4.  Type **/manatime help** to see all slash commands available.

The options window is also reachable from the game's own AddOns options list.

## How the tick is tracked

ManaTime watches **when** mana arrives, never how much. Anything that changes your mana per tick — Spirit buffs, mp5 gear, Mageblood Potion, Nightfin Soup, Meditation-style talents, Innervate — needs no special handling and cannot throw the bar off. Gear and talents that regen *through* the five second rule actually make it more accurate, since they give the addon real ticks to observe inside the window instead of extrapolated ones.

Mana arriving off the two-second cadence — a mana potion, a Dark Rune, Life Tap, Mana Tide Totem — is filtered out, and on the rare occasion one slips through it self-corrects on the next real tick.

Feedback and bug reports are welcome on the issue tracker.
