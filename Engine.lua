local _, R = ...
R.profiles = {}
function R.Register(p)
    assert(p.id and p.class and p.leveling and p.endgame)
    R.profiles[p.id] = p
end
function R.Choose(rules, s)
    for _, rule in ipairs(rules) do
        if (not rule.when or rule.when(s)) and s.ready(rule.spell) then
            return rule.spell, rule.reason
        end
    end
end
