# ManaTime

A clean, customizable **five second rule** bar for World of Warcraft **Classic Era**.

One bar, two states. At rest it rides the server's two-second mana regen tick in **green**. Spend
mana and the same bar turns **red** and counts down the five seconds your Spirit regen is suspended
— so you can see at a glance how many ticks that cast is costing you. When it swings back to green
you're regenerating again.

A modern replacement for FiveSecondRule / FiveSecondTracker.

## Features

- **One bar, two states** — green while the mana tick is running, red while the five second rule
  has your regen suspended. Both colors are yours to change.
- **Fully customizable** — any bar texture and font from LibSharedMedia, custom colors, size, font
  size and outline, and drain-or-fill direction.
- **Place it your way** — drag the bar anywhere and lock it down.
- **Profiles** — save layouts and reuse them across characters.
- **Accurate** — a mana-costing cast *and* a matching mana decrease are both required, so
  Clearcasting procs don't start a phantom window and Mana Burn doesn't either.
- **Lightweight & standalone** — no other addons required.

## Install

Copy the `ManaTime` folder into `World of Warcraft\_classic_era_\Interface\AddOns\`, then
`/reload` or restart the game. (Or install from CurseForge.)

## Usage

| Command | Action |
|---|---|
| `/mt` | Open the config window |
| `/mt unlock` *(or `/mt move`)* | Unlock the bar for dragging |
| `/mt lock` | Lock the bar in place |
| `/mt toggle` | Toggle the lock |

The config window's preview walks the full cycle — five second rule, then tick — so you can see
both colors before you commit to them.

## License

MIT — see [`LICENSE`](LICENSE). © 2026 Raizen.

---

### Development

Releases are packaged by the [BigWigs packager](https://github.com/BigWigsMods/packager) from a
pushed tag; see [`.github/workflows/release.yml`](.github/workflows/release.yml).
