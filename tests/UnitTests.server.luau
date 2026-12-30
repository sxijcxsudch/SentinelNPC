-- Place in ServerScriptService after installing SentinelNPC, then press Play.
local library = game:GetService("ServerScriptService"):WaitForChild("SentinelNPC")
local Policy = require(library.Policy)
local Config = require(library.Config)
local cases = {
    {true, 3, 4, 0, 5, false, true, "Attack"},
    {true, 4, 4, 0, 5, false, true, "Attack"},
    {true, 20, 4, 0, 5, false, true, "Chase"},
    {false, math.huge, 4, 2, 5, false, true, "Investigate"},
    {false, math.huge, 4, 5, 5, false, true, "Patrol"},
    {false, math.huge, 4, 2, 5, true, true, "Patrol"},
    {false, math.huge, 4, 9, 5, false, false, "Idle"},
    {false, math.huge, 4, math.huge, 5, true, false, "Idle"},
}
local count = 0
for i, case in ipairs(cases) do
    local actual = Policy.decide(table.unpack(case, 1, 7))
    assert(actual == case[8], "Policy case " .. i .. ": " .. actual)
    count += 1
end

local default = Config.resolve()
assert(default.ChaseSpeed == 16)
assert(Config.resolve({ChaseSpeed = 22}).ChaseSpeed == 22)
assert(Config.resolve().ChaseSpeed == 16, "Defaults changed unexpectedly")
assert(not pcall(Config.resolve, {Unknown = 1}))
assert(not pcall(Config.resolve, {SightRange = -1}))
assert(not pcall(Config.resolve, {FieldOfView = 361}))
assert(not pcall(Config.resolve, {AgentCanJump = 1}))
assert(not pcall(Config.resolve, {AttackRange = 100}))
print("[SentinelNPC] Passed", count + 8, "assertions")
