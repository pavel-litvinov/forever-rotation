# Forever Rotation v0.1.1 (experimental)
WoW Forever interface 16001; English spell names. Read-only recommendations, no casting, key simulation or targeting.
Supports Enhancement Shaman and Subtlety Rogue only; assumes the indicated spec for each class. Other classes hidden.
Auto uses leveling below 60 and endgame at 60; /fr leveling, /fr endgame, /fr auto override per character.
 /fr aoe toggles AoE (manual); Rogue uses the same priority for AoE.
 /fr burst toggles major offensive cooldown suggestions (off by default).
 /fr lock toggles movement; /fr hide and /fr show control visibility.
Drag frame with left mouse button when unlocked.
Group mode conservatively avoids Earth Shock and Rockbiter suggestions. Existing weapon imbues are not identified, only their presence.
Target health percentage is an approximate durability heuristic, not time-to-die. No positional or encounter-specific forecasting.
Spell availability and cooldowns rely on client APIs; hidden/unreadable cooldowns use public flags when possible; otherwise a grey, unverified suggestion is shown. Live test required. /fr debug prints individual spell availability; low-energy suggestions can appear grey.
## Profiles
Register a new profile in Profiles/ and list its Lua file in the TOC before Core.lua.
R.Register({id="unique",class="CLASS",label="Spec",leveling={rules},endgame={rules},aoe={rules}})
Rules are ordered tables with spell, reason, and optional when(state) predicates.
The core selects the first eligible and usable learned spell. Future multi-spec selector is not implemented.
## Sources (checked 2026-12-11)
- https://www.icy-veins.com/wow-forever/enhancement-shaman-leveling
- https://www.icy-veins.com/wow-forever/enhancement-shaman-melee-dps-pve-rotation-cooldowns-abilities
- https://www.icy-veins.com/wow-forever/subtlety-rogue-leveling
- https://www.icy-veins.com/wow-forever/subtlety-rogue-melee-dps-pve-rotation-cooldowns-abilities
Rules are original implementations inspired by priorities, not a reproduction of guide text. Simplifications: manual AoE, no opener sequence prediction, no poison reminders, no automatic target switching, no all-totem management, no energy pooling prediction.
