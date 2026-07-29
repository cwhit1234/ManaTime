# ManaTime — Changelog

## 1.0.0

- First release.
- **Five second rule bar** — counts down the five seconds of suspended Spirit regen that follow a
  mana spend, and restarts cleanly if you spend again mid-window.
- **Mana tick bar** — the server's two-second regen cadence, extrapolated from the last observed
  tick so it stays meaningful *inside* the five-second window, where no mana arrives to observe.
- **Detection** requires both a mana-costing `UNIT_SPELLCAST_SUCCEEDED` and a matching mana
  decrease, in either arrival order. Clearcasting procs cost nothing and so start no window;
  Mana Burn and Drain Mana take mana without a cast and so start none either.
- **Appears only when it matters** — the bars show on a mana spend and fade out once regen resumes,
  with the five-second bar flipping to a configurable regen color as it goes.
- **Full styling** — LibSharedMedia bar textures and fonts, font size and outline, per-bar size and
  color, background / border / text colors, fill direction, and fade-out time.
- **Draggable bars** with a lock, per-bar anchors saved in the profile, and a live preview in the
  config window.
- **Profiles** — create, copy, delete, and reset; per-character selection.
