local _, R = ...
local function rule(spell, reason, when) return {spell=spell,reason=reason,when=when} end
local shield = rule("Lightning Shield","Maintain shield",function(s) return not s.combat and s.buff("Lightning Shield")==false and s.buff("Water Shield")==false end)
local function imbue(s) return not s.combat and s.enchant == false end
local wind = rule("Windfury Weapon","Weapon imbue",imbue)
local rock = rule("Rockbiter Weapon","Solo weapon imbue",function(s) return imbue(s) and not s.group and not s.known("Windfury Weapon") end)
local flame = rule("Flametongue Weapon","Group weapon imbue",function(s) return imbue(s) and s.group and not s.known("Windfury Weapon") end)
local storm = rule("Stormstrike","Core melee cooldown")
local bolt = rule("Lightning Bolt","Spend 5 Maelstrom stacks",function(s) return s.buff("Maelstrom Weapon",5) end)
local earth = rule("Earth Shock","Solo shock",function(s) return not s.group and s.power >= 25 end)
local frost = rule("Frost Shock","Lower-threat group shock",function(s) return s.group and s.power >= 25 end)
local dot = rule("Flame Shock","Apply damage over time",function(s) return s.hp > 30 and s.power >= 25 and s.debuff("Flame Shock")==false end)
local magma = rule("Magma Totem","Fire totem",function(s) return s.fire == false and s.power >= 50 end)
local searing = rule("Searing Totem","Economical fire totem",function(s) return s.fire == false and s.power >= 30 end)
local nova = rule("Fire Nova","Active fire totem",function(s) return s.fire == true and s.power >= 35 end)
local rage = rule("Rage of the Farseer","Burst cooldown",function(s) return s.burst and s.combat end)
local water = rule("Water Shield","Mana sustain",function(s) return s.buff("Water Shield")==false and s.buff("Lightning Shield")==false end)
local leveling = {storm,bolt,dot,earth,frost}
local levelingAoE = {storm,bolt,rule("Magma Totem","AoE fire totem",function(s) return s.fire==false and s.power>=55 end),searing,rule("Fire Nova","AoE with spare mana",function(s) return s.fire==true and s.power>=50 end),dot,earth,frost}
local kick=rule("Earth Shock","Interrupt enemy spell",function(s) return s.interruptible==true end)
local heal=rule("Lesser Healing Wave","Emergency self-heal",function(s) return s.combat and s.selfhp and s.selfhp<30 end)
local healSlow=rule("Healing Wave","Emergency self-heal",function(s) return s.combat and s.selfhp and s.selfhp<30 end)
R.Register({id="enhancement",class="SHAMAN",label="Enhancement",leveling=leveling,levelingAoE=levelingAoE,prepare={wind,rock,flame,water,shield},utility={kick,heal,healSlow},
endgame={magma,searing,dot,rage,storm,bolt,earth,frost,nova},
aoe={magma,searing,nova,dot,rage,storm,bolt,earth,frost}})
