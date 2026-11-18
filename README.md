# Sana

Healer unit frames for World of Warcraft. An addon written from scratch —
group frames, single unit frames, freely placeable indicators, click casting.

*Deutsche Fassung: [README.de.md](README.de.md)*

**Status: in development (0.x).** Settings and the saved data format may still
change between versions.

## Two clients, one source tree

The folder contains two TOC files; the client picks its own:

| File | Interface | Flavor |
|---|---|---|
| `Sana.toc` | 120005 | `Mainline` (Midnight) |
| `Sana_Camelot.toc` | 16001 | `Camelot` (Forever) |

Both carry the same file list; a dry-run test checks that. Sana is developed
and played on the Forever client.

## Installation

Copy the `Sana` folder to `Interface/AddOns/`. No third-party libraries are
bundled or required.

## Features

- **Group frames** with their own buttons, sorted by role, preview from 5 to 40
- **Six single unit frames**: player, target, target of target, focus, pet —
  and the target of every group member
- **Boss frames**: up to five, in fixed slots, with their own template
- **Group windows**: tanks and group pets in windows of their own; each
  group window can be switched on or off for solo, party and raid, and can
  show its title as a tab
- **Custom windows**: as many as you like, each showing everyone, tanks,
  healers or damage dealers, with its own template — for example a second,
  bare window just for decursing. A window can be fetched as a copy from
  any other profile on the account
- **Designer** with an indicator catalog: drag and drop on a floating preview,
  magnifier from 1× to 4×, adjustable grid with snapping, one-click flush
  alignment, templates per unit frame
- **Indicators** for health bar, resource bar, cast bar, heal prediction,
  name, status text, role, leader, raid target icon, ready check, threat,
  mouseover and target highlight, phase, resurrection, summon, PvP, group
  number, 2D and animated 3D portrait
- **Auras** as indicators: buffs, debuffs, dispellable debuffs, defensive
  cooldowns — drawn through the client's `AuraContainer`, so they keep working
  in combat
- **Click casting** per unit frame: mouse buttons, mouse wheel and keyboard,
  with spell ranks and an optional "Max Rank" per binding
- **Range**: fade whatever is out of range, with your own spell choice
- **Buff tracker**: out of combat, a small list shows who in the group is
  missing one of the long buffs you chose to track; a click on the buff's
  icon casts it on the next member missing it
- **Living group preview**: fills the group with invented members whose
  health moves, who get buffs, a curse or poison, die and come back, so
  you can see your layout at work without a raid
- **Settings per unit frame**, with live inheritance between them
- **Profiles per character** — settings and click bindings each have their
  own — with import and export as text, plus a bundled starter preset.
  Profiles switch without /reload
- **Profile by place** — one profile per place (dungeon, raid,
  battleground, arena, scenario, open world), loaded when you enter.
  Experimental: hide windows of other addons at the same places
- **Scale** for all unit frames together and for each one on its own;
  global opacity, rounded corners, drop shadow, bundled bar textures
- **LibSharedMedia** (optional): if another addon loads it, its fonts and
  bar textures appear in Sana's pickers. The library is not embedded
- **Settings window** with a "First Steps" page, a help text behind almost
  every label, "back to default" per setting and a colorblind palette for
  debuff types
- **German, English, French, Spanish and Russian**, chosen automatically from
  the client or set by hand; the game terms follow each client's own wording

## Commands

`/sana` opens the window. `/sana help` lists all subcommands in English,
`/sana hilfe` in German; both sets of words always work. Each area has a
report that says what currently applies — for example `/sana range`,
`/sana opacity`, `/sana click`. The reports themselves are in German.

## Test harness

Lives in the repository under `Pruefung/` and needs Lua 5.1:

```sh
SANA=<path to the addon folder> sh Pruefung/lauf.sh     # syntax + all dry runs
SANA=<path to the addon folder> sh Pruefung/syntax.sh   # only luac -p and XML parse
```

The dry runs load the **real** files into a mock environment
(`loadstring` + `setfenv`); nothing is cut out with patterns. Environment
variables simulate different clients: `TOC`, `KARG=1` (no Blizzard templates),
`KEINEAUREN=1`, `OHNEFONT=1`, `LEERFONT=1`, `LAUT=1`. Every release runs all
variants.

The source code, its comments and the test harness are written in German.

## Origin

Sana is an entirely original development and contains **no third-party
code**; a dry-run test enforces that. Where the source and the changelog speak
of the "Vorgänger" (predecessor), they mean an earlier private addon project
by the author: some *techniques* come from there, rebuilt in Sana's own terms.

## Version history

Short English history: [CHANGELOG.en.md](CHANGELOG.en.md). Full changelog
(German): [CHANGELOG.md](CHANGELOG.md).

## Credits

The candidate spell and item IDs used for range checking are taken from
[LibRangeCheck-3.0](https://github.com/WeakAuras/LibRangeCheck-3.0)
(MIT, The WoWUIDev Community). The library itself is not embedded.

## License

GPL-3.0-or-later, see [LICENSE](LICENSE).
