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
    if not C_UnitAuras or not C_UnitAuras.GetAuraDataByIndex then return false end
    for i=1,40 do
        local a=safe(C_UnitAuras.GetAuraDataByIndex,unit,i,filter)
        if not a then break end
        if field(a,"name")==name and (not stacks or (number(field(a,"applications")) or 0)>=stacks) then return true end
    end
    return false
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
    wipe(book); wipe(ranks)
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
local function known(name)
    if book[name] then return true end
    local info=safe(C_Spell.GetSpellInfo,name)
    local id=field(info,"spellID")
    if not id then return false end
    local bank=Enum and Enum.SpellBookSpellBank and Enum.SpellBookSpellBank.Player
    local yes=safe(C_SpellBook and C_SpellBook.IsSpellKnown,id,bank)
    if yes~=true then yes=safe(IsPlayerSpell,id) end
    if yes~=true then yes=safe(IsSpellKnown,id) end
    if yes==true then book[name]=id; return true end
    return false
end
local function ready(name)
    if not known(name) then diagnostics[name]="not learned"; return false end
    -- Resolve by name: the API selects the learned rank. Numeric ID is a fallback.
    local id=book[name]
    local usable,noPower=safe(C_Spell.IsSpellUsable,name)
    if usable==nil then usable,noPower=safe(C_Spell.IsSpellUsable,id) end
    if issecretvalue and issecretvalue(noPower) then noPower=nil end
    if name=="Garrote" and usable==nil and safe(IsStealthed)~=true then diagnostics[name]="stealth availability unknown"; return false end
    if usable==false then diagnostics[name]=noPower==true and "low resource" or "not usable"; return false end
    local cd=safe(C_Spell.GetSpellCooldown,name) or safe(C_Spell.GetSpellCooldown,id)
    local active,gcd=field(cd,"isActive"),field(cd,"isOnGCD")
    local start,duration=number(field(cd,"startTime")),number(field(cd,"duration"))
    if active==true and gcd==false then diagnostics[name]="cooldown"; return false end
    if active~=false and gcd~=true and start and duration and duration>1.6 and start+duration>GetTime() then
        diagnostics[name]="cooldown"; return false
    end
    if safe(C_Spell.IsSpellInRange,name,"target")==false then diagnostics[name]="out of range"; return false end
    -- A hidden cooldown or usability is not proof that the spell is unavailable.
    diagnostics[name]=(usable==nil or (active==nil and not start)) and "unverified" or "ready"
    return true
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
local profile
local function draw()
    if not profile or not ForeverRotationDB then return end
    local d=ForeverRotationDB
    if d.hidden then f:Hide(); return end
    f:Show()
    local level=UnitLevel("player"); local mode=d.mode=="auto" and (level>=60 and "endgame" or "leveling") or d.mode
    header:SetText(profile.label.." | "..mode.." | "..(d.aoe and "AoE" or "ST"))
    local function pct(unit,power)
        local a,b
        if power then a,b=number(safe(UnitPower,unit)),number(safe(UnitPowerMax,unit)) else a,b=number(safe(UnitHealth,unit)),number(safe(UnitHealthMax,unit)) end
        return a and b and b>0 and a/b*100 or 0
    end
    local fire=safe(GetTotemInfo,1)
    local enchant=safe(GetWeaponEnchantInfo)
    local s={ready=ready,known=known,combat=UnitAffectingCombat("player"),group=IsInGroup(),aoe=d.aoe,burst=d.burst,
       power=pct("player",true),hp=pct("target"),cp=number(safe(UnitPower,"player",4)) or number(safe(GetComboPoints,"player","target")) or 0,fire=fire,enchant=enchant,stealth=safe(IsStealthed),
       buff=function(n,k) return aura("player",n,"HELPFUL",k) end,
       debuff=function(n) return aura("target",n,"HARMFUL|PLAYER") end}
    local name,reason
    if UnitExists("target") and UnitCanAttack("player","target") and not UnitIsDeadOrGhost("target") then
        if safe(UnitCastingInfo,"player") or safe(UnitChannelInfo,"player") then reason="Finish current cast"
        else
            local rules=d.aoe and mode=="endgame" and profile.aoe or profile[mode]
            name,reason=R.Choose(rules,s)
            if not name and profile.class=="ROGUE" then
                for _,rule in ipairs(rules) do
                    if (not rule.when or rule.when(s)) and known(rule.spell) and diagnostics[rule.spell]=="low resource" then
                        name,reason=rule.spell,"Pool energy"; break
                    end
                end
            end
        end
    else reason="Select a hostile target" end
    icon:SetTexture(name and safe(C_Spell.GetSpellTexture,book[name]) or 134400)
    icon:SetDesaturated(name and (diagnostics[name]=="unverified" or diagnostics[name]=="low resource") or false)
    if name and diagnostics[name]=="unverified" then reason=(reason or "").." (API limited)" end
    title:SetText(name or "Wait / Auto attack"); detail:SetText(reason or "Recover resources / cooldowns")
end
local event=CreateFrame("Frame")
event:RegisterEvent("PLAYER_LOGIN"); event:RegisterEvent("SPELLS_CHANGED"); event:RegisterEvent("PLAYER_ENTERING_WORLD")
event:SetScript("OnEvent",function(self,e)
    if e=="PLAYER_LOGIN" then
        ForeverRotationDB=ForeverRotationDB or {mode="auto"}
        local d=ForeverRotationDB; d.mode=d.mode or "auto"
        local _,class=UnitClass("player")
        for _,p in pairs(R.profiles) do if p.class==class then profile=p; break end end
        if d.point then f:ClearAllPoints(); f:SetPoint(d.point[1],UIParent,d.point[2],d.point[3],d.point[4]) end
        if not profile then f:Hide() end
    end
    if profile then scan() end
end)
local elapsed=0
event:SetScript("OnUpdate",function(_,dt)
    elapsed=elapsed+dt
    if elapsed<.15 then return end
    elapsed=0
    local ok,err=pcall(draw)
    if not ok then f:Hide(); if not R.lastError then R.lastError=err; print("Forever Rotation: "..tostring(err)) end end
end)
f:Hide()
SLASH_FOREVERROTATION1="/fr"
SLASH_FOREVERROTATION2="/foreverrotation"
SlashCmdList.FOREVERROTATION=function(msg)
    local d=ForeverRotationDB; if not d then return end
    msg=msg:lower():match("^%s*(.-)%s*$")
    if msg=="debug" then
        scan()
        if not profile then print("Forever Rotation: no profile"); return end
        local mode=d.mode=="auto" and (UnitLevel("player")>=60 and "endgame" or "leveling") or d.mode
        local seen={}
        for _,rule in ipairs(profile[mode]) do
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
    else print("Forever Rotation: /fr auto | leveling | endgame | aoe | burst | lock | hide | show | debug"); return end
    print("Forever Rotation: "..msg)
end
