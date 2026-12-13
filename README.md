# Forever Rotation v0.3.0 (experimental)
WoW Forever interface 16001; English spell names. Read-only recommendations, no casting, key simulation or targeting.
Supports Enhancement Shaman, Subtlety Rogue, and Affliction Warlock; defaults to the only implemented spec for each class when the API cannot identify it. Other classes hidden.
Auto uses leveling below 60 and endgame at 60; /fr leveling, /fr endgame, /fr auto override per character.
 /fr aoe toggles AoE (manual); Rogue uses the same priority for AoE.
 /fr burst toggles major offensive cooldown suggestions (off by default).
 /fr lock toggles movement; /fr hide and /fr show control visibility.
Drag frame with left mouse button when unlocked.
 /fr prep toggles pre-combat preparation prompts (Shaman imbue/shield and Warlock armor/mana).
 /fr utility toggles independent interrupt and emergency defensive/healing prompts.
 /fr test runs the built-in rule tests. From a Lua 5.1+ interpreter, run `lua tests/run.lua`.
Key hints are read from visible standard WoW action buttons; custom bars and macro bindings are not resolved.
Interrupts require the client to expose an explicitly interruptible cast; hidden state is not guessed. Self-heal prompts may require your self-cast modifier.

Group mode conservatively avoids Earth Shock and Rockbiter suggestions. Existing weapon imbues are not identified, only their presence.
Target health percentage is an approximate durability heuristic, not time-to-die. No positional or encounter-specific forecasting.
Spell availability and cooldowns rely on client APIs; hidden/unreadable cooldowns use public flags when possible; otherwise a grey, unverified suggestion is shown. Live test required. /fr debug prints individual spell availability; low-energy suggestions can appear grey.
## Profiles
Register a new profile in Profiles/ and list its Lua file in the TOC before Core.lua.
R.Register({id="unique",class="CLASS",label="Spec",leveling={rules},endgame={rules},aoe={rules}})
Rules are ordered tables with spell, reason, and optional when(state) predicates.
The core selects the first eligible and usable learned spell. Use /fr profiles to list supported profiles, /fr profile <id> to select one, and /fr profile auto to reset. Auto uses the client specialization API when it matches a supported profile.
## Sources (checked 2026-12-11)
- https://www.icy-veins.com/wow-forever/enhancement-shaman-leveling
- https://www.icy-veins.com/wow-forever/enhancement-shaman-melee-dps-pve-rotation-cooldowns-abilities
- https://www.icy-veins.com/wow-forever/subtlety-rogue-leveling
- https://www.icy-veins.com/wow-forever/subtlety-rogue-melee-dps-pve-rotation-cooldowns-abilities
Rules are original implementations inspired by priorities, not a reproduction of guide text. Simplifications: manual AoE, no opener sequence prediction, no poison reminders, no automatic target switching, no all-totem management, no energy pooling prediction.

Early-level Rogue: at least 2 CP for Slice and Dice on healthy targets, only when its aura is confirmed absent. Eviscerate at 5 CP or earlier on weakened targets. Unknown aura data does not count as absent.

Affliction Warlock: use `/fr profile affliction` to select manually. The profile uses learned spells rather than assuming a specific talent build. It maintains confirmed-missing DoTs on the selected target, uses Shadow Trance for instant Shadow Bolt and favors Wrack once learned. Life Tap needs readable mana and at least 65% health. DoT health thresholds are leveling heuristics. Select targets manually for multidotting and enable `/fr aoe` for Rain of Fire on grouped dungeon pulls. Pet control, Soul Shard farming and channel clipping are manual.

Affliction references:
- https://www.icy-veins.com/wow-forever/affliction-warlock-leveling/
- https://www.icy-veins.com/wow-forever/affliction-warlock-ranged-dps-pve-rotation-cooldowns-abilities
- https://db.icy-veins.com/wow-forever/spells/17941

Subtlety Rogue forecast: the optional **Next** row predicts one action after the current suggestion. Toggle it with `/fr forecast`. This first version models Sinister Strike, Hemorrhage, Eviscerate and Slice and Dice, using readable spell costs and current combo points. It assumes the current action lands on the same target and awards the baseline combo point for builders. The energy shortfall is an estimate before regeneration. It keeps target health and other auras at their current values. The preview may disappear if a higher-priority action is unmodeled or combat data is unavailable.
