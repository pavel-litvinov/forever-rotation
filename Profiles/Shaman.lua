local _, R = ...
local function rule(spell, reason, when) return {spell=spell,reason=reason,when=when} end
local shield = rule("Lightning Shield","Maintain shield",function(s) return not s.combat and not s.buff("Lightning Shield") and not s.buff("Water Shield") end)
local function imbue(s) return not s.combat and s.enchant == false end
local wind = rule("Windfury Weapon","Weapon imbue",imbue)
local rock = rule("Rockbiter Weapon","Solo weapon imbue",function(s) return imbue(s) and not s.group and not s.known("Windfury Weapon") end)
local flame = rule("Flametongue Weapon","Group weapon imbue",function(s) return imbue(s) and s.group and not s.known("Windfury Weapon") end)
local storm = rule("Stormstrike","Core melee cooldown")
local bolt = rule("Lightning Bolt","Spend 5 Maelstrom stacks",function(s) return s.buff("Maelstrom Weapon",5) end)
local earth = rule("Earth Shock","Solo shock",function(s) return not s.group and s.power >= 25 end)
local frost = rule("Frost Shock","Lower-threat group shock",function(s) return s.group and s.power >= 25 end)
local dot = rule("Flame Shock","Apply damage over time",function(s) return s.hp > 30 and s.power >= 25 and not s.debuff("Flame Shock") end)
local magma = rule("Magma Totem","Fire totem",function(s) return s.fire == false and s.power >= 50 end)
local searing = rule("Searing Totem","Economical fire totem",function(s) return s.fire == false and s.power >= 30 end)
local nova = rule("Fire Nova","Active fire totem",function(s) return s.fire == true and s.power >= 35 end)
local rage = rule("Rage of the Farseer","Burst cooldown",function(s) return s.burst and s.combat end)
local water = rule("Water Shield","Mana sustain",function(s) return not s.buff("Water Shield") and not s.buff("Lightning Shield") end)
local leveling = {wind,rock,flame,water,shield,storm,bolt,dot,earth,frost,rule("Fire Nova","AoE with spare mana",function(s) return s.aoe and s.fire == true and s.power >= 50 end)}
R.Register({id="enhancement",class="SHAMAN",label="Enhancement",leveling=leveling,
endgame={wind,rock,flame,shield,magma,searing,dot,rage,storm,bolt,earth,frost,nova},
aoe={wind,rock,flame,shield,magma,searing,nova,dot,rage,storm,bolt,earth,frost}})
