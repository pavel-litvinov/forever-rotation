local _, R = ...
local function rule(spell,reason,when) return {spell=spell,reason=reason,when=when} end
local garrote=rule("Garrote","Stealth opener / bleed",function(s) return s.cp <= 3 and (s.debuff("Garrote")==false or s.stealth==true) end)
local mark=rule("Death Mark","Burst finisher",function(s) return s.cp >= 4 and s.hp > 25 and s.debuff("Death Mark")==false end)
local rupture=rule("Rupture","Maintain bleed on durable target",function(s) return s.cp >= 4 and s.hp > 45 and s.debuff("Rupture")==false end)
local evis=rule("Eviscerate","Spend combo points",function(s) return s.cp >= 5 or (s.cp >= 3 and s.hp <= 50) or (s.cp >= 1 and s.hp <= 25) end)
local slice=rule("Slice and Dice","Maintain attack speed",function(s) return s.cp >= 2 and s.hp > 65 and s.buff("Slice and Dice")==false end)
local shank=rule("Shank","Avoid combo point overcap",function(s) return s.cp <= 3 end)
local ghost=rule("Ghostly Strike","Enable Garrote",function(s) return s.cp <= 2 end)
local premed=rule("Premeditation","Generate combo points",function(s) return s.cp <= 3 end)
local hemo=rule("Hemorrhage","Build combo points",function(s) return s.cp < 5 end)
local sinister=rule("Sinister Strike","Early-level builder",function(s) return s.cp < 5 and not s.known("Hemorrhage") end)
R.Register({id="subtlety",class="ROGUE",label="Subtlety",
forecast={
    ["Sinister Strike"]={combo=1},
    ["Hemorrhage"]={combo=1},
    ["Eviscerate"]={finisher=true},
    ["Slice and Dice"]={finisher=true,buff="Slice and Dice"}
},
utility={
    rule("Kick","Interrupt enemy spell",function(s) return s.interruptible==true end),
    rule("Evasion","Emergency defensive",function(s) return s.combat and s.selfhp and s.selfhp<35 end)
},
leveling={garrote,mark,rule("Rupture","Long-lived target",function(s) return s.known("Hemorrhage") and rupture.when(s) end),evis,rule("Slice and Dice","Early-level finisher",function(s) return not s.known("Hemorrhage") and slice.when(s) end),shank,ghost,hemo,sinister},
endgame={rupture,mark,garrote,rule("Slice and Dice","Optional maintenance",function(s) return s.debuff("Rupture") and s.debuff("Garrote") and s.debuff("Death Mark") and slice.when(s) end),evis,shank,ghost,premed,rule("Ambush","Stealth builder",function(s) return s.stealth and s.cp <= 3 and s.group end),hemo,sinister}})
