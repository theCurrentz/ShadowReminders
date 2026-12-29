# Shadow Reminders

A lightweight, standalone WoW Forever (`Interface: 16001`) addon (split out from ShadowUI) that displays compact reminder boxes for missing buffs, consumables, low-rank spell casts, group class buffs, and Paladin blessings.

## Features

- **Leveling Buffs** (below max level):
  - Missing or expiring **Well Fed** buff (under 3m).
  - Missing, partial-stack, or expiring **Cozy Sleeping Bag** (`Well-Rested`) buff when carried.
- **Class & Self Buffs**:
  - Warlock: missing **Healthstone**, **Soulstone** (or carried & unused), **Spellstone/Firestone** (or carried & unequipped), fewer than 5 **Soul Shards**, and Demon Armor / Demon Skin.
  - Mage: missing level-appropriate **Mana Gem**, Arcane Intellect / Brilliance, and Mage / Ice / Frost Armor.
  - Paladin: missing or expiring **Righteous Fury** (Protection main tree or Tank role), self **Blessings** (scaled by Paladin count in group), plus a dedicated **Paladin Blessings Box** showing numbered, color-coded caster badges per party/raid member.
  - Priest, Druid, Hunter, Shaman: missing or expiring core self buffs (Fortitude, Inner Fire, Shadowform, Mark/Gift of the Wild, Thorns, Omen of Clarity, Aspects, Trueshot Aura, Lightning Shield).
- **Group Class Buffs**:
  - In party or raid, lists missing Mage Intellect, Priest Fortitude / Spirit / Shadow Protection, and Druid Mark / Gift of the Wild (whole party/subgroup first, then individuals).
- **Low-Rank Cast Warning**:
  - Flags spells cast below your highest known rank (ignoring auto-downranked Paladin blessings on lower-level friendly players).
- **Consumables & Dungeon Checks**:
  - Missing or low **Water** (< 10) for mana classes.
  - Missing or low **Ammo** (< 200) for bows, guns, crossbows, and thrown weapons.
  - Missing or expiring **Magical Awareness** when carrying the attractor item.
  - Missing or unequipped **Argent Dawn** trinket inside Stratholme or Scholomance.
- **Secret-Value Safe**:
  - Never registers `COMBAT_LOG_EVENT_UNFILTERED`, never walks the aura list, and respects `C_Secrets.ShouldAurasBeSecret` / `issecretvalue` / `issecrettable`.

## Slash Commands (`/sremind` or `/shadowreminders`)

- `/sremind` — Open the configuration window.
- `/sremind unlock` (or `move` / `edit`) — Unlock both boxes to drag and mouse-wheel scale.
- `/sremind lock` — Lock boxes in place.
- `/sremind toggle` / `on` / `off` — Enable or disable reminders.
- `/sremind scale <0.5-2.5>` — Set Missing box scale.
- `/sremind blessings <0.5-2.5>` — Set Paladin Blessings box scale.
- `/sremind reset` — Reset settings and positions to defaults.
- `/sremind status` — Print current status.

## Development

```bash
lua tests/forever_spec.lua
lua tests/remind_spec.lua
```
