local _, R = ...
function R.RunTests()
    local total=0
    local function eq(actual,expected,label)
        total=total+1
        assert(actual==expected,label.." expected "..tostring(expected).." got "..tostring(actual))
    end
    local function state(learned, extras)
        local s={known=function(n) return learned[n]==true end,ready=function(n) return learned[n]==true end,
            buff=function() return false end,debuff=function() return false end,
            cp=0,hp=100,power=100,combat=true,group=false,stealth=false,aoe=false,fire=false,enchant=true}
        for k,v in pairs(extras or {}) do s[k]=v end
        return s
    end
    local rogue=R.profiles.subtlety
    local shaman=R.profiles.enhancement
    eq(R.Mode(11,"auto"),"leveling","level 11")
    eq(R.Mode(60,"auto"),"endgame","level 60")
    eq(R.Mode(60,"leveling"),"leveling","override")
    eq(R.SelectProfile("ROGUE","enhancement"),rogue,"wrong class rejected")
    eq(R.SelectProfile("MAGE","subtlety"),nil,"unsupported class")
    eq(R.Choose(rogue.leveling,state({["Sinister Strike"]=true})),"Sinister Strike","early builder")
    eq(R.Choose(rogue.leveling,state({["Sinister Strike"]=true,Eviscerate=true},{cp=5})),"Eviscerate","5 CP finisher")
    eq(R.Choose(rogue.leveling,state({["Sinister Strike"]=true,Hemorrhage=true})),"Hemorrhage","talent builder")
    eq(R.Choose(rogue.leveling,state({Shank=true,Hemorrhage=true},{cp=4})),"Hemorrhage","avoid overcap")
    local early={["Sinister Strike"]=true,["Slice and Dice"]=true,Eviscerate=true}
    eq(R.Choose(rogue.leveling,state(early,{cp=1})),"Sinister Strike","do not spend one CP on SnD")
    eq(R.Choose(rogue.leveling,state(early,{cp=2})),"Slice and Dice","SnD on fresh durable target")
    eq(R.Choose(rogue.leveling,state(early,{cp=2,buff=function() return true end})),"Sinister Strike","SnD already active")
    eq(R.Choose(rogue.leveling,state(early,{cp=2,buff=function() return nil end})),"Sinister Strike","unknown aura must not refresh")
    eq(R.Choose(rogue.leveling,state(early,{cp=3,hp=45})),"Eviscerate","finish weakened target")
    eq(R.Choose(rogue.leveling,state(early,{cp=5,buff=function() return true end})),"Eviscerate","spend capped CP")
    local en=state({["Sinister Strike"]=true},{ready=function() return false end})
    eq(R.ResourceFallback(rogue.leveling,en,{["Sinister Strike"]="low resource"}),"Sinister Strike","pool energy")
    eq(R.Choose(shaman.leveling,state({Stormstrike=true,["Earth Shock"]=true})),"Stormstrike","stormstrike priority")
    eq(R.Choose(shaman.leveling,state({["Earth Shock"]=true,["Frost Shock"]=true},{group=true})),"Frost Shock","group threat")
    eq(R.Choose(shaman.prepare,state({["Rockbiter Weapon"]=true,["Flametongue Weapon"]=true},{combat=false,enchant=false,group=true})),"Flametongue Weapon","group prep")
    eq(R.Choose(shaman.prepare,state({["Rockbiter Weapon"]=true},{combat=true,enchant=false})),nil,"no prep in combat")
    eq(R.Rules(shaman,"leveling",true),shaman.levelingAoE,"leveling AoE routing")
    eq(R.Rules(rogue,"endgame",true),rogue.endgame,"AoE fallback")
    eq(R.Choose(rogue.utility,state({Kick=true},{interruptible=true})),"Kick","interrupt")
    return total.." passed"
end
