local _, R = ...

function R.ReadEnergyCost(costs, field)
    if type(costs)~="table" then return end
    for _, entry in ipairs(costs) do
        local requiredAura = field(entry,"requiredAuraID")
        if field(entry,"type")==3 and (requiredAura==0 or field(entry,"hasRequiredAura")==true) then
            local cost=field(entry,"cost")
            if type(cost)=="number" and cost>=0 then return cost end
        end
    end
end

-- One step after the currently recommended cast, assuming it lands on the same target.
function R.Forecast(profile, rules, state, current)
    local effects = profile.forecast
    local effect = effects and effects[current]
    if not effect or not state.energy or not state.comboCap or not state.comboPoints then return end

    local currentCost = state.energyCost(current)
    if not currentCost or currentCost > state.energy then return end

    local projected = {}
    for key, value in pairs(state) do projected[key] = value end
    projected.cp = effect.finisher and 0 or math.min(state.comboCap, state.comboPoints + effect.combo)
    if effect.buff then
        projected.buff = function(name, stacks)
            if name == effect.buff and not stacks then return true end
            return state.buff(name, stacks)
        end
    end
    local energyLeft = state.energy - currentCost

    for _, rule in ipairs(rules) do
        local spell = rule.spell
        if (not rule.when or rule.when(projected)) and state.known(spell) then
            local availability = state.forecastAvailability(spell)
            if availability == "unknown" then return end
            if availability == "available" then
                if not effects[spell] then return end
                local cost = state.energyCost(spell)
                if not cost then return end
                return spell, math.max(0, cost - energyLeft)
            end
        end
    end
end
