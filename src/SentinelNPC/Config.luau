-- Default settings are in studs and seconds.
local Config = {}

local defaults = {
    SightRange = 65,
    FieldOfView = 120,
    LoseSightAfter = 5,
    AttackRange = 4,
    AttackCooldown = 1.2,
    PatrolSpeed = 9,
    ChaseSpeed = 16,
    TickInterval = 0.15,
    RepathInterval = 0.8,
    GoalMoveThreshold = 5,
    ArrivalRadius = 3,
    StuckTimeout = 1.5,
    AgentRadius = 2,
    AgentHeight = 5,
    AgentCanJump = true,
    AgentCanClimb = false,
}

function Config.resolve(overrides)
    local result = table.clone(defaults)
    for key, value in pairs(overrides or {}) do
        assert(defaults[key] ~= nil, "Unknown setting: " .. tostring(key))
        assert(type(value) == type(defaults[key]), "Incorrect setting type: " .. key)
        if type(value) == "number" then
            assert(value > 0 and value < math.huge, "Setting must be positive and finite: " .. key)
        end
        result[key] = value
    end
    assert(result.FieldOfView <= 360, "FieldOfView must not exceed 360")
    assert(result.AttackRange <= result.SightRange, "AttackRange must not exceed SightRange")
    return table.freeze(result)
end

return Config
