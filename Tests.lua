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
    local lock=R.profiles.affliction
    eq(R.SelectProfile("WARLOCK"),lock,"Affliction default profile")
    local earlyLock={["Shadow Bolt"]=true,Corruption=true,["Bane of Agony"]=true,Shoot=true}
    eq(R.Choose(lock.leveling,state(earlyLock)),"Corruption","open with Corruption")
    eq(R.Choose(lock.leveling,state(earlyLock,{debuff=function(n) return n=="Corruption" end})),"Bane of Agony","apply Bane after Corruption")
    eq(R.Choose(lock.leveling,state(earlyLock,{hp=18,wand=true})),"Shoot","wand on dying target")
    eq(R.Choose(lock.leveling,state(earlyLock,{debuff=function() return nil end})),"Shadow Bolt","unreadable DoTs are not reapplied")
    eq(R.Choose(lock.endgame,state({Wrack=true,["Shadow Bolt"]=true})),"Wrack","Wrack replaces hard casts")
    eq(R.Choose(lock.endgame,state({Wrack=true,["Shadow Bolt"]=true},{buff=function(n) return n=="Shadow Trance" end})),"Shadow Bolt","spend Shadow Trance")
    eq(R.Choose(lock.endgame,state({["Drain Life"]=true,["Life Tap"]=true,Wrack=true},{power=28,selfhp=40})),"Drain Life","recover instead of tapping at low health")
    eq(R.Choose(lock.endgame,state({["Life Tap"]=true,Wrack=true},{power=28,selfhp=85})),"Life Tap","mana recovery with spare health")
    eq(R.Choose(lock.prepare,state({["Demon Skin"]=true,["Demon Armor"]=true})),"Demon Armor","prefer Demon Armor")
    eq(R.Choose(lock.prepare,state({["Demon Armor"]=true},{buff=function(n) return n=="Demon Skin" end})),nil,"existing armor buff")
    eq(R.Choose(lock.aoe,state({["Rain of Fire"]=true,Corruption=true},{group=true})),"Rain of Fire","group AoE")
    eq(R.Choose(lock.aoe,state({["Rain of Fire"]=true,Corruption=true})),"Corruption","solo AoE still uses DoTs")
    eq(R.Choose(lock.endgame,state({["Curse of the Elements"]=true,Corruption=true},{group=true,durableTarget=true,anyDebuff=function() return false end})),"Curse of the Elements","group support")
    eq(R.Choose(lock.endgame,state({["Curse of the Elements"]=true,Corruption=true},{group=true,durableTarget=true,anyDebuff=function() return true end})),"Corruption","do not replace group Elements")
    eq(R.Choose(lock.endgame,state({["Bane of Agony"]=true,Wrack=true},{debuff=function(n) return n=="Bane of Doom" end})),"Wrack","preserve Bane of Doom")
    local function read(entry,key) return entry[key] end
    eq(R.ReadEnergyCost({{type=4,cost=1,requiredAuraID=0},{type=3,cost=35,requiredAuraID=0,hasRequiredAura=false}},read),35,"base energy cost without required aura")
    eq(R.ReadEnergyCost({{type=3,cost=0,requiredAuraID=123,hasRequiredAura=false}},read),nil,"ignore cost for inactive aura")
    eq(R.ReadEnergyCost({{type=3,cost=0,requiredAuraID=123,hasRequiredAura=true}},read),0,"zero cost under active aura")
    local learnedRogue={["Sinister Strike"]=true,Eviscerate=true,["Slice and Dice"]=true}
    local costs={["Sinister Strike"]=45,Eviscerate=35,["Slice and Dice"]=25}
    local simulated=state(learnedRogue,{
        cp=4, comboPoints=4, comboCap=5, energy=85,
        energyCost=function(name) return costs[name] end,
        forecastAvailability=function() return "available" end
    })
    local nextSpell, deficit=R.Forecast(rogue,rogue.leveling,simulated,"Sinister Strike")
    eq(nextSpell,"Eviscerate","forecast finisher at five CP")
    eq(deficit,0,"enough energy after builder")
    simulated.energy=65
    nextSpell,deficit=R.Forecast(rogue,rogue.leveling,simulated,"Sinister Strike")
    eq(nextSpell,"Eviscerate","keep exhausted finisher in preview")
    eq(deficit,15,"energy shortage after builder")
    simulated.cp,simulated.comboPoints=2,2
    eq(R.Forecast(rogue,rogue.leveling,simulated,"Slice and Dice"),"Sinister Strike","reset CP and apply Slice and Dice in preview")
    eq(simulated.cp,2,"forecast leaves live CP unchanged")
    eq(simulated.buff("Slice and Dice"),false,"forecast leaves live auras unchanged")
    simulated.energy=nil
    eq(R.Forecast(rogue,rogue.leveling,simulated,"Sinister Strike"),nil,"unknown energy hides forecast")
    simulated.energy=85
    eq(R.Forecast(rogue,rogue.leveling,simulated,"Shank"),nil,"unmodeled current cast hides forecast")
    simulated.cp,simulated.comboPoints=4,4
    simulated.forecastAvailability=function() return "unknown" end
    eq(R.Forecast(rogue,rogue.leveling,simulated,"Sinister Strike"),nil,"unknown readiness hides forecast")
    simulated.forecastAvailability=function() return "available" end
    simulated.energyCost=function(name) if name=="Sinister Strike" then return 45 end end
    eq(R.Forecast(rogue,rogue.leveling,simulated,"Sinister Strike"),nil,"unknown next cost hides forecast")
    eq(R.Forecast(lock,lock.leveling,simulated,"Corruption"),nil,"Affliction has no forecast")
    return total.." passed"
end
