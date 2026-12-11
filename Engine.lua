local _, R = ...
R.profiles = {}
function R.Register(p)
    assert(type(p.id)=="string" and type(p.class)=="string" and type(p.leveling)=="table" and type(p.endgame)=="table")
    assert(not R.profiles[p.id], "Duplicate profile: "..p.id)
    R.profiles[p.id] = p
end
function R.SelectProfile(class, requested, specialization)
    local explicit=R.profiles[requested or ""]
    if explicit and explicit.class==class then return explicit,"manual" end
    local first,count
    count=0
    for _,p in pairs(R.profiles) do
        if p.class==class then
            count=count+1
            first=p
            if type(specialization)=="string" and p.label:lower()==specialization:lower() then return p,"detected" end
        end
    end
    if count==1 then return first,"default" end
    return nil,"select profile"
end
function R.Mode(level, mode)
    if mode=="leveling" or mode=="endgame" then return mode end
    return level>=60 and "endgame" or "leveling"
end
function R.Rules(profile,mode,aoe)
    if aoe then
        local list=mode=="endgame" and profile.aoe or profile.levelingAoE
        if list then return list end
    end
    return profile[mode] or {}
end
function R.Choose(rules, s)
    for _, rule in ipairs(rules or {}) do
        if (not rule.when or rule.when(s)) and s.ready(rule.spell) then
            return rule.spell, rule.reason
        end
    end
end
function R.ResourceFallback(rules,s,status)
    for _,rule in ipairs(rules or {}) do
        if (not rule.when or rule.when(s)) and s.known(rule.spell) and status[rule.spell]=="low resource" then
            return rule.spell,"Pool energy"
        end
    end
end
