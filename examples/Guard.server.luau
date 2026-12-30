local Sentinel = require(game:GetService("ServerScriptService"):WaitForChild("SentinelNPC"))
local guard = workspace:WaitForChild("Guard", 10)
if not guard then
    warn("Create an unanchored humanoid rig named Guard in Workspace")
    return
end

local controller = Sentinel.new(guard, {
    PatrolPoints = {
        guard.HumanoidRootPart.Position,
        guard.HumanoidRootPart.Position + Vector3.new(0, 0, 20),
    },
    Config = { SightRange = 55, ChaseSpeed = 15 },
    OnStateChanged = function(state)
        print("Guard:", state)
    end,
    OnAttack = function(_, target)
        -- Non-damaging example. Add your own game-specific combat rules.
        print("Guard caught", target.Name)
    end,
})

controller:Start()
guard.Destroying:Connect(function()
    controller:Destroy()
end)
