local _, R = ...
local function safe(fn,...)
    if not fn then return end
    local ok,a,b=pcall(fn,...)
    if ok and not (issecretvalue and (issecretvalue(a) or issecretvalue(b))) then return a,b end
end
local bars={
    {"ActionButton","ACTIONBUTTON"}, {"MultiBarBottomLeftButton","MULTIACTIONBAR1BUTTON"},
    {"MultiBarBottomRightButton","MULTIACTIONBAR2BUTTON"}, {"MultiBarRightButton","MULTIACTIONBAR3BUTTON"},
    {"MultiBarLeftButton","MULTIACTIONBAR4BUTTON"}, {"MultiBar5Button","MULTIACTIONBAR5BUTTON"},
    {"MultiBar6Button","MULTIACTIONBAR6BUTTON"}, {"MultiBar7Button","MULTIACTIONBAR7BUTTON"}
}
local cache={}
function R.RefreshBindings()
    cache={}
    for _,bar in ipairs(bars) do
        for i=1,12 do
            local button=_G[bar[1]..i]
            if button and safe(button.IsVisible,button) then
                local slot=safe(button.GetAttribute,button,"action") or button.action
                if type(slot)=="number" and not (issecretvalue and issecretvalue(slot)) then
                    local kind,id=safe(GetActionInfo,slot)
                    if kind=="spell" and id then
                        local name=safe(C_Spell and C_Spell.GetSpellName,id)
                        local key=safe(GetBindingKey,bar[2]..i) or safe(GetBindingKey,"CLICK "..bar[1]..i..":LeftButton")
                        if name and key and not cache[name] then cache[name]=key end
                    end
                end
            end
        end
    end
end
function R.Binding(name) return cache[name] end
