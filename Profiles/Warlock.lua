local _, R = ...

local function rule(spell, reason, when)
    return {spell=spell, reason=reason, when=when}
end

local function durable(s, minimumHealth)
    return s.hp > minimumHealth or (s.durableTarget and s.hp > 15)
end

local function missing(s, spell)
    return s.debuff(spell) == false
end

local curses = {"Curse of the Elements", "Curse of Recklessness", "Curse of Tongues",
    "Curse of Weakness", "Curse of Shadow", "Curse of Exhaustion", "Curse of Idiocy"}
local elements = rule("Curse of the Elements", "Magic damage support", function(s)
    if not s.group or not s.durableTarget or s.hp <= 15 or s.anyDebuff("Curse of the Elements") ~= false then
        return false
    end
    for _, curse in ipairs(curses) do
        if not missing(s, curse) then return false end
    end
    return true
end)

local corruption = rule("Corruption", "Apply shadow damage over time", function(s)
    return durable(s, 28) and missing(s, "Corruption")
end)
local function needsAgony(s)
    return durable(s, 60) and missing(s, "Bane of Agony") and missing(s, "Bane of Doom")
end
local amplify = rule("Amplify Curse", "Boost the next Bane of Agony", function(s)
    return s.durableTarget and s.combat and s.known("Bane of Agony") and needsAgony(s)
        and s.buff("Amplify Curse") == false and s.ready("Amplify Curse", true)
end)
local agony = rule("Bane of Agony", "Let the damage ramp up", needsAgony)
local nightfall = rule("Shadow Bolt", "Instant cast: Shadow Trance", function(s)
    return s.buff("Shadow Trance") == true
end)
local siphon = rule("Siphon Life", "Damage and healing on durable targets", function(s)
    return durable(s, 72) and missing(s, "Siphon Life")
end)
local immolate = rule("Immolate", "Early extra damage over time", function(s)
    return not s.known("Wrack") and durable(s, 75) and missing(s, "Immolate")
end)
local lifeTap = rule("Life Tap", "Trade spare health for mana", function(s)
    return s.power <= 36 and s.selfhp and s.selfhp >= 65
end)
local drainLife = rule("Drain Life", "Recover health", function(s)
    return s.selfhp and s.selfhp < 75 and s.hp > 12
end)
local wrack = rule("Wrack", "Channel shadow damage")
local wand = rule("Shoot", "Finish with your wand", function(s) return s.wand end)
local bolt = rule("Shadow Bolt", "Direct damage before Wrack", function(s)
    return not s.known("Wrack")
end)
local rain = rule("Rain of Fire", "Place on a grouped pack", function(s)
    return s.group and s.combat
end)

local function needsArmor(s)
    return s.buff("Demon Armor") == false and s.buff("Demon Skin") == false
end

R.Register({
    id="affliction", class="WARLOCK", label="Affliction",
    prepare={
        rule("Demon Armor", "Maintain your armor buff", needsArmor),
        rule("Demon Skin", "Maintain your armor buff", needsArmor),
        lifeTap
    },
    leveling={nightfall, elements, corruption, amplify, agony, siphon, immolate, lifeTap, drainLife, wrack, wand, bolt},
    endgame={elements, corruption, amplify, agony, nightfall, siphon, lifeTap, drainLife, wrack, wand, bolt},
    levelingAoE={nightfall, lifeTap, rain, corruption, agony, drainLife, wrack, wand, bolt},
    aoe={nightfall, lifeTap, rain, corruption, agony, drainLife, wrack, wand, bolt}
})
