-- Run from repo root: lua tests/run.lua
local R={}
for _,path in ipairs({"Engine.lua","Forecast.lua","Profiles/Shaman.lua","Profiles/Rogue.lua","Profiles/Warlock.lua","Tests.lua"}) do
    assert(loadfile(path))("ForeverRotation",R)
end
print(R.RunTests())
