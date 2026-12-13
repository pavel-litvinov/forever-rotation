local _, R = ...
local function safe(fn,...)
    if not fn then return nil end
    local ok,a,b,c,d,e=pcall(fn,...)
    if ok and not (issecretvalue and issecretvalue(a)) then return a,b,c,d,e end
end
local function field(t,k)
    if type(t)=="table" and not (issecretvalue and issecretvalue(t)) then
        local ok,v=pcall(function() return t[k] end)
        if ok and not (issecretvalue and issecretvalue(v)) then return v end
    end
end
local function number(v) if type(v)=="number" and not (issecretvalue and issecretvalue(v)) then return v end end
local function aura(unit,name,filter,stacks)
    if not C_UnitAuras or not C_UnitAuras.GetAuraDataByIndex then return nil end
    local uncertain=false
    for i=1,40 do
        local ok,a=pcall(C_UnitAuras.GetAuraDataByIndex,unit,i,filter)
        if not ok or (issecretvalue and issecretvalue(a)) then return nil end
        if not a then if uncertain then return nil end; return false end
        local auraName=field(a,"name")
        local id=field(a,"spellId")
        if not auraName and id then auraName=safe(C_Spell.GetSpellName,id) end
        if not auraName then uncertain=true
        elseif auraName==name then
            if not stacks then return true end
            local count=number(field(a,"applications"))
            if not count then return nil end
            return count>=stacks
        end
    end
    return nil
end
local book, ranks, diagnostics = {}, {}, {}
local function note(name,id,rank)
    if type(name)~="string" or not id then return end
    rank=tonumber((rank or ""):match("%d+")) or 0
    if not book[name] or rank >= (ranks[name] or 0) then
        book[name],ranks[name]=id,rank
    end
end
local function scan()
    wipe(book); wipe(ranks); wipe(diagnostics)
    if C_SpellBook and Enum and Enum.SpellBookSpellBank then
        local bank=Enum.SpellBookSpellBank.Player
        local count=safe(C_SpellBook.GetNumSpellBookSkillLines) or 0
        for i=1,count do
            local line=safe(C_SpellBook.GetSpellBookSkillLineInfo,i)
            if line then
                for slot=(line.itemIndexOffset or 0)+1,(line.itemIndexOffset or 0)+(line.numSpellBookItems or 0) do
                    local info=safe(C_SpellBook.GetSpellBookItemInfo,slot,bank)
                    local id=field(info,"spellID") or field(info,"actionID")
                    if id and not field(info,"isPassive") then
                        note(field(info,"name") or safe(C_Spell.GetSpellName,id),id,field(info,"subName"))
                    end
                end
            end
        end
    end
    if GetNumSpellTabs and GetSpellTabInfo and GetSpellBookItemInfo then
        for i=1,(safe(GetNumSpellTabs) or 0) do
            local _,_,offset,count=safe(GetSpellTabInfo,i)
            for slot=(offset or 0)+1,(offset or 0)+(count or 0) do
                local kind,id=safe(GetSpellBookItemInfo,slot,"spell")
                local name,rank=safe(GetSpellBookItemName,slot,"spell")
                if kind=="SPELL" then note(name,id,rank) end
            end
        end
    end
end
local function hasWand()
    local item = safe(GetInventoryItemID, "player", INVSLOT_RANGED or 18)
    if not item then return false end
    local api = C_Item and C_Item.GetItemInfoInstant or GetItemInfoInstant
    if not api then return false end
    local ok, _, _, _, _, _, class, subclass = pcall(api, item)
    return ok and number(class) == 2 and number(subclass) == 19
end
local function known(name)
    if book[name] then return true end
    local info=safe(C_Spell.GetSpellInfo,name)
    local id=field(info,"spellID")
    if not id then return false end
    local bank=Enum and Enum.SpellBookSpellBank and Enum.SpellBookSpellBank.Player
    local yes=safe(C_SpellBook and C_SpellBook.IsSpellKnown,id,bank)
    if yes~=true then yes=safe(IsPlayerSpell,id) end
    if yes~=true then yes=safe(IsSpellKnown,id) end
    if yes==true or (name=="Shoot" and hasWand()) then book[name]=id; return true end
    return false
end
local function ready(name, requireVerified)
    if not known(name) then diagnostics[name]="not learned"; return false end
    -- Resolve by name: the API selects the learned rank. Numeric ID is a fallback.
    local id=book[name]
    local usable,noPower=safe(C_Spell.IsSpellUsable,name)
    if usable==nil then usable,noPower=safe(C_Spell.IsSpellUsable,id) end
    if issecretvalue and issecretvalue(noPower) then noPower=nil end
    if name=="Garrote" and usable==nil and safe(IsStealthed)~=true then diagnostics[name]="stealth availability unknown"; return false end
    if name=="Shoot" and safe(IsAutoRepeatSpell,id)==true then diagnostics[name]="ready"; return true end
    if usable==false then diagnostics[name]=noPower==true and "low resource" or "not usable"; return false end
    local cd=safe(C_Spell.GetSpellCooldown,name) or safe(C_Spell.GetSpellCooldown,id)
    local active,gcd=field(cd,"isActive"),field(cd,"isOnGCD")
    local start,duration=number(field(cd,"startTime")),number(field(cd,"duration"))
    if active==true and gcd==false then diagnostics[name]="cooldown"; return false end
    if active~=false and gcd~=true and start and duration and duration>1.6 and start+duration>GetTime() then
        diagnostics[name]="cooldown"; return false
    end
    if (name~="Healing Wave" and name~="Lesser Healing Wave") and safe(C_Spell.IsSpellInRange,name,"target")==false then diagnostics[name]="out of range"; return false end
    -- A hidden cooldown or usability is not proof that the spell is unavailable.
    diagnostics[name]=(usable==nil or (active==nil and not start)) and "unverified" or "ready"
    return not requireVerified or diagnostics[name]=="ready"
end
local function energyCost(name)
    return R.ReadEnergyCost(safe(C_Spell.GetSpellPowerCost,book[name]),field)
end

local function forecastAvailability(name)
    local previous=diagnostics[name]
    ready(name)
    local status=diagnostics[name]
    diagnostics[name]=previous
    if status=="ready" then return "available" end
    if status=="low resource" then
        -- Usability exits early when short on energy. The forecast must still check range and cooldown.
        if safe(C_Spell.IsSpellInRange,name,"target")==false then return "blocked" end
        local cooldown=safe(C_Spell.GetSpellCooldown,name) or safe(C_Spell.GetSpellCooldown,book[name])
        local active,gcd=field(cooldown,"isActive"),field(cooldown,"isOnGCD")
        if gcd==true or active==false then return "available" end
        if active==true then return "blocked" end
        local start,duration=number(field(cooldown,"startTime")),number(field(cooldown,"duration"))
        if start and duration then
            if duration==0 or start+duration<=GetTime() then return "available" end
            return "blocked"
        end
    elseif status~="unverified" then
        return "blocked"
    end
    return "unknown"
end
local f=CreateFrame("Frame","ForeverRotationFrame",UIParent,"BackdropTemplate")
f:SetSize(244,84); f:SetPoint("CENTER",UIParent,"CENTER",0,-180)
f:SetBackdrop({bgFile="Interface/Buttons/WHITE8X8",edgeFile="Interface/Buttons/WHITE8X8",edgeSize=1})
f:SetBackdropColor(.06,.08,.11,.92); f:SetBackdropBorderColor(.3,.48,.65,1)
f:SetMovable(true); f:EnableMouse(true); f:RegisterForDrag("LeftButton")
f:SetScript("OnDragStart",function(self) if ForeverRotationDB and not ForeverRotationDB.lock then self:StartMoving() end end)
f:SetScript("OnDragStop",function(self) self:StopMovingOrSizing(); local p,_,rp,x,y=self:GetPoint(); ForeverRotationDB.point={p,rp,x,y} end)
local icon=f:CreateTexture(nil,"ARTWORK"); icon:SetSize(48,48); icon:SetPoint("LEFT",10,-7)
local header=f:CreateFontString(nil,"OVERLAY","GameFontNormalSmall"); header:SetPoint("TOPLEFT",10,-6)
local title=f:CreateFontString(nil,"OVERLAY","GameFontNormalLarge"); title:SetPoint("TOPLEFT",icon,"TOPRIGHT",8,-4); title:SetWidth(170); title:SetJustifyH("LEFT")
local detail=f:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall"); detail:SetPoint("TOPLEFT",title,"BOTTOMLEFT",0,-5); detail:SetWidth(170); detail:SetJustifyH("LEFT")
local profile, profileSource
local function selectProfile()
    local d=ForeverRotationDB
    local _,class=UnitClass("player")
    local specialization
    local spec=safe(GetSpecialization)
    if spec then local _,name=safe(GetSpecializationInfo,spec); specialization=name end
    profile,profileSource=R.SelectProfile(class,d.profile,specialization)
end
local function makePrompt(y)
    local row=CreateFrame("Frame",nil,f,"BackdropTemplate")
    row:SetSize(244,42); row:SetPoint("TOPLEFT",f,"BOTTOMLEFT",0,y)
    row:SetBackdrop({bgFile="Interface/Buttons/WHITE8X8",edgeFile="Interface/Buttons/WHITE8X8",edgeSize=1})
    row:SetBackdropColor(.06,.08,.11,.92); row:SetBackdropBorderColor(.3,.48,.65,1)
    row.icon=row:CreateTexture(nil,"ARTWORK"); row.icon:SetSize(30,30); row.icon:SetPoint("LEFT",7,0)
    row.label=row:CreateFontString(nil,"OVERLAY","GameFontNormalSmall"); row.label:SetPoint("TOPLEFT",row.icon,"TOPRIGHT",7,-2)
    row.description=row:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall"); row.description:SetPoint("TOPLEFT",row.label,"BOTTOMLEFT",0,-3)
    row:Hide()
    return row
end
local prepRow,utilityRow=makePrompt(-4),makePrompt(-50)
local forecastRow=makePrompt(-4)
local keyLabel=f:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall"); keyLabel:SetPoint("BOTTOMRIGHT",f,"BOTTOMRIGHT",-8,6)
local function prompt(row,name,reason,kind)
    if not name then row:Hide(); return end
    row.icon:SetTexture(safe(C_Spell.GetSpellTexture,book[name]) or 134400)
    row.icon:SetDesaturated(diagnostics[name]=="unverified")
    local key=R.Binding(name)
    row.label:SetText(kind..": "..name..(key and " ["..key.."]" or ""))
    row.description:SetText((reason or "")..(diagnostics[name]=="unverified" and " (API limited)" or ""))
    row:Show()
end
local function draw()
    if not profile or not ForeverRotationDB then return end
    local d=ForeverRotationDB
    if d.hidden then f:Hide(); return end
    f:Show()
    local level=UnitLevel("player"); local mode=R.Mode(level,d.mode)
    wipe(diagnostics)
    header:SetText(profile.label.." | "..mode.." | "..(d.aoe and "AoE" or "ST"))
    local function pct(unit,power)
        local a,b
        if power then a,b=number(safe(UnitPower,unit)),number(safe(UnitPowerMax,unit)) else a,b=number(safe(UnitHealth,unit)),number(safe(UnitHealthMax,unit)) end
        return a and b and b>0 and a/b*100 or nil
    end
    local fire=safe(GetTotemInfo,1)
    local enchant=safe(GetWeaponEnchantInfo)
    local s={ready=ready,known=known,combat=UnitAffectingCombat("player"),group=IsInGroup(),aoe=d.aoe,burst=d.burst,
       power=pct("player",true) or 0,hp=pct("target") or 50,selfhp=pct("player"),cp=number(safe(UnitPower,"player",4)) or number(safe(GetComboPoints,"player","target")) or 0,fire=fire,enchant=enchant,stealth=safe(IsStealthed),
       buff=function(n,k) return aura("player",n,"HELPFUL",k) end,
       debuff=function(n) return aura("target",n,"HARMFUL|PLAYER") end}
    if profile.class=="WARLOCK" then
        local classification=safe(UnitClassification,"target")
        s.durableTarget=classification=="elite" or classification=="rareelite" or classification=="worldboss"
        s.wand=hasWand()
        s.anyDebuff=function(n) return aura("target",n,"HARMFUL") end
        -- Unreadable mana must never cause a Life Tap recommendation.
        s.power=pct("player",true) or 100
    end
    local name,reason,nextSpell,energyDeficit
    local hostile=UnitExists("target") and UnitCanAttack("player","target") and not UnitIsDeadOrGhost("target")
    if hostile then
        -- safe() exposes only five results, so read interruptible flag separately.
        local function castingInterruptible(fn,flag)
            if not fn then return false end
            local ok, result=pcall(function()
                local values={fn("target")}
                local castName,v=values[1],values[flag]
                if issecretvalue and (issecretvalue(castName) or issecretvalue(v)) then return false end
                return castName~=nil and v==false
            end)
            return ok and result==true
        end
        s.interruptible=castingInterruptible(UnitCastingInfo,8) or castingInterruptible(UnitChannelInfo,7)
    end
    local prep,prepReason
    if not s.combat and d.prep~=false then prep,prepReason=R.Choose(profile.prepare,s) end
    prompt(prepRow,prep,prepReason,"Prep")
    local utility,utilityReason
    if d.utility~=false and not safe(UnitCastingInfo,"player") and not safe(UnitChannelInfo,"player") then utility,utilityReason=R.Choose(profile.utility,s) end
    utilityRow:ClearAllPoints()
    utilityRow:SetPoint("TOPLEFT",f,"BOTTOMLEFT",0,prep and -50 or -4)
    prompt(utilityRow,utility,utilityReason,"Utility")
    if hostile then
        if safe(UnitCastingInfo,"player") or safe(UnitChannelInfo,"player") then reason="Finish current cast"
        else
            local rules=R.Rules(profile,mode,d.aoe)
            name,reason=R.Choose(rules,s)
            if not name and profile.class=="ROGUE" then
                name,reason=R.ResourceFallback(rules,s,diagnostics)
            end
            if name and profile.forecast and d.forecast~=false and diagnostics[name]=="ready" then
                s.energy=number(safe(UnitPower,"player",3))
                s.comboPoints=number(safe(UnitPower,"player",4)) or number(safe(GetComboPoints,"player","target"))
                s.comboCap=number(safe(UnitPowerMax,"player",4))
                s.energyCost=energyCost
                s.forecastAvailability=forecastAvailability
                nextSpell,energyDeficit=R.Forecast(profile,rules,s,name)
            end
        end
    else reason="Select a hostile target" end
    if nextSpell then
        local offset=-4
        if prep then offset=offset-46 end
        if utility then offset=offset-46 end
        forecastRow:ClearAllPoints()
        forecastRow:SetPoint("TOPLEFT",f,"BOTTOMLEFT",0,offset)
        local note=energyDeficit>0 and ("May need "..energyDeficit.." more energy") or "If current action lands"
        prompt(forecastRow,nextSpell,note,"Next")
        forecastRow.icon:SetDesaturated(energyDeficit>0)
    else
        forecastRow:Hide()
    end
    if name=="Shoot" and safe(IsAutoRepeatSpell,book[name])==true then
        reason="Wand already firing"
    end
    icon:SetTexture(name and safe(C_Spell.GetSpellTexture,book[name]) or 134400)
    icon:SetDesaturated(name and (diagnostics[name]=="unverified" or diagnostics[name]=="low resource") or false)
    if name and diagnostics[name]=="unverified" then reason=(reason or "").." (API limited)" end
    title:SetText(name or "Wait / Auto attack"); detail:SetText(reason or "Recover resources / cooldowns")
    keyLabel:SetText(name and R.Binding(name) or "")
end
local event=CreateFrame("Frame")
event:RegisterEvent("PLAYER_LOGIN"); event:RegisterEvent("SPELLS_CHANGED"); event:RegisterEvent("PLAYER_ENTERING_WORLD")
for _,name in ipairs({"ACTIONBAR_SLOT_CHANGED","ACTIONBAR_PAGE_CHANGED","UPDATE_BINDINGS","UPDATE_BONUS_ACTIONBAR","PLAYER_TALENT_UPDATE","ACTIVE_TALENT_GROUP_CHANGED","UPDATE_SHAPESHIFT_FORM"}) do
    pcall(event.RegisterEvent,event,name)
end
event:SetScript("OnEvent",function(self,e)
    if e=="PLAYER_LOGIN" then
        ForeverRotationDB=ForeverRotationDB or {mode="auto"}
        local d=ForeverRotationDB; d.mode=d.mode or "auto"
        selectProfile()
        if d.point then f:ClearAllPoints(); f:SetPoint(d.point[1],UIParent,d.point[2],d.point[3],d.point[4]) end
        if not profile then f:Hide() end
    end
    if not ForeverRotationDB then return end
    if e=="PLAYER_LOGIN" or e=="PLAYER_ENTERING_WORLD" or e=="SPELLS_CHANGED" or e=="PLAYER_TALENT_UPDATE" or e=="ACTIVE_TALENT_GROUP_CHANGED" then
        selectProfile()
        if profile then scan() else f:Hide() end
    end
    R.RefreshBindings()
end)
local elapsed=0
event:SetScript("OnUpdate",function(_,dt)
    elapsed=elapsed+dt
    if elapsed<.15 then return end
    elapsed=0
    local ok,err=pcall(draw)
    if not ok then prepRow:Hide(); utilityRow:Hide(); forecastRow:Hide(); title:SetText("Advisor error"); detail:SetText("See chat /fr debug"); if not R.lastError then R.lastError=err; print("Forever Rotation: "..tostring(err)) end end
end)
f:Hide()
SLASH_FOREVERROTATION1="/fr"
SLASH_FOREVERROTATION2="/foreverrotation"
SlashCmdList.FOREVERROTATION=function(msg)
    local d=ForeverRotationDB; if not d then return end
    msg=msg:lower():match("^%s*(.-)%s*$")
    if msg=="test" then
        local ok,result=pcall(R.RunTests)
        print("FR tests: "..(ok and tostring(result) or "FAILED: "..tostring(result))); return
    elseif msg=="profiles" then
        local _,class=UnitClass("player")
        for id,p in pairs(R.profiles) do if p.class==class then print("FR profile: "..id.." ("..p.label..")") end end
        print("FR active: "..(profile and profile.id or "none").." ["..tostring(profileSource).."]"); return
    elseif msg:match("^profile ") then
        local id=msg:sub(9)
        local _,class=UnitClass("player")
        if id~="auto" and (not R.profiles[id] or R.profiles[id].class~=class) then print("FR: unknown profile for this class"); return end
        if id=="auto" then d.profile=nil else d.profile=id end
        selectProfile(); if profile then scan() else f:Hide() end
    elseif msg=="forecast" then
        d.forecast=d.forecast==false
        print("FR forecast: "..(d.forecast and "on" or "off"))
        return
    elseif msg=="prep" then d.prep=d.prep==false
    elseif msg=="utility" then d.utility=d.utility==false
    elseif msg=="debug" then
        scan()
        if not profile then print("Forever Rotation: no profile"); return end
        local mode=R.Mode(UnitLevel("player"),d.mode)
        print("FR v0.3.0: "..profile.id.." / "..mode.." / "..tostring(profileSource))
        if profile.class=="ROGUE" then
            print("FR CP="..tostring(number(safe(UnitPower,"player",4)) or number(safe(GetComboPoints,"player","target"))).." SnD="..tostring(aura("player","Slice and Dice","HELPFUL")))
        end
        local seen={}
        for _,rule in ipairs(R.Rules(profile,mode,d.aoe)) do
            if not seen[rule.spell] then
                seen[rule.spell]=true; ready(rule.spell)
                print("FR: "..rule.spell.." = "..tostring(diagnostics[rule.spell]))
            end
        end
        return
    elseif msg=="aoe" then d.aoe=not d.aoe
    elseif msg=="burst" then d.burst=not d.burst
    elseif msg=="lock" then d.lock=not d.lock
    elseif msg=="hide" then d.hidden=true
    elseif msg=="show" then d.hidden=false
    elseif msg=="auto" or msg=="leveling" or msg=="endgame" then d.mode=msg
    else print("Forever Rotation: /fr auto | leveling | endgame | aoe | burst | lock | hide | show | debug | test | profiles | profile <id> | prep | utility | forecast"); return end
    print("Forever Rotation: "..msg)
end
