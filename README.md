# ManaTime

Clean, customizable **five second rule** and **mana tick** bars for World of Warcraft **Classic Era**.

Spending mana suspends your Spirit-based mana regeneration for five seconds, and the server
regenerates on a continuous two-second tick — so every tick that lands inside that window returns
nothing. ManaTime shows you both at once: how long the lockout has left, and exactly where the next
tick falls inside it.

A modern replacement for FiveSecondRule / FiveSecondTracker.

## Features

- **Two bars** — the five-second rule countdown, and the two-second mana tick cycle.
- **Out of your way** — the bars appear when you spend mana and fade out the moment regen resumes.
- **Regen cue** — the bar flips to a color of your choosing as the window closes.
- **Fully customizable** — any bar texture and font from LibSharedMedia, custom colors, per-bar
  sizing, font size and outline, and drain-or-fill direction.
- **Place it your way** — drag each bar anywhere and lock it down.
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
| `/mt unlock` *(or `/mt move`)* | Unlock bars for dragging |
| `/mt lock` | Lock bars in place |
| `/mt toggle` | Toggle the lock |

While unlocked the bars stay on screen and animate, so you can position and style them without
casting anything.

## License

MIT — see [`LICENSE`](LICENSE). © 2026 Raizen.

---

### Development

Releases are packaged by the [BigWigs packager](https://github.com/BigWigsMods/packager) from a
pushed tag; see [`.github/workflows/release.yml`](.github/workflows/release.yml).
