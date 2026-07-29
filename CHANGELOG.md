# ManaTime — Changelog

## 1.0.0

- First release.
- **One bar, two states.** At rest it rides the server's two-second mana regen tick in green. A mana
  spend turns the same bar red and counts down the five seconds of suspended Spirit regen. The swing
  back to green — both the color and the cadence change at once — is the cue that regen resumed.
- **Detection** requires both a mana-costing `UNIT_SPELLCAST_SUCCEEDED` and a matching mana
  decrease, in either arrival order. Clearcasting procs cost nothing and so start no window;
  Mana Burn and Drain Mana take mana without a cast and so start none either.
- **Tick cadence** is extrapolated from the last observed tick, which is what keeps the bar honest
  inside the five-second window, where no mana arrives to observe. Gains that land off the
  two-second grid — Life Tap, potions, Evocation — are rejected rather than allowed to drag the
  anchor off the real cadence.
- **Full styling** — LibSharedMedia bar textures and fonts, font size and outline, bar size, a
  color per state, background / border / text colors, and fill direction.
- **Draggable** with a lock, the anchor saved in the profile, and a live preview that walks the
  whole cycle so both colors are visible before you commit.
- **Profiles** — create, copy, delete, and reset; per-character selection.
