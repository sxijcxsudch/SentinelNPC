local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local Perception = {}

function Perception.rootOf(character)
    if typeof(character) ~= "Instance" or not character:IsA("Model") or not character:IsDescendantOf(Workspace) then
        return nil
    end
    local humanoid = character:FindFirstChildOfClass("Humanoid")
    local root = character:FindFirstChild("HumanoidRootPart")
    if humanoid and humanoid.Health > 0 and root and root:IsA("BasePart") then
        return root
    end
    return nil
end

function Perception.playerCharacters()
    local characters = {}
    for _, player in ipairs(Players:GetPlayers()) do
        if player.Character then
            table.insert(characters, player.Character)
        end
    end
    return characters
end

function Perception.canSee(npc, root, character, target, config)
    local delta = target.Position - root.Position
    local distance = delta.Magnitude
    if distance > config.SightRange then
        return false, distance
    end
    local flat = Vector3.new(delta.X, 0, delta.Z)
    local look = root.CFrame.LookVector
    local flatLook = Vector3.new(look.X, 0, look.Z)
    if config.FieldOfView < 360 and flat.Magnitude > 0.01 and flatLook.Magnitude > 0.01 then
        if flatLook.Unit:Dot(flat.Unit) < math.cos(math.rad(config.FieldOfView / 2)) then
            return false, distance
        end
    end
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    params.FilterDescendantsInstances = {npc}
    params.IgnoreWater = true
    local origin = root.Position + Vector3.new(0, 1.5, 0)
    local direction = target.Position - origin
    if direction.Magnitude < 0.01 then
        return true, distance
    end
    local hit = Workspace:Raycast(origin, direction, params)
    return hit == nil or hit.Instance:IsDescendantOf(character), distance
end

function Perception.find(npc, root, config, candidates, preferred)
    -- Keep a visible target instead of switching every tick.
    local best, bestDistance = nil, math.huge
    for _, candidate in ipairs(candidates) do
        if candidate ~= npc then
            local target = Perception.rootOf(candidate)
            if target then
                local visible, distance = Perception.canSee(npc, root, candidate, target, config)
                if visible then
                    if candidate == preferred then
                        return candidate, target, distance
                    end
                    if distance < bestDistance then
                        best, bestDistance = candidate, distance
                    end
                end
            end
        end
    end
    return best, Perception.rootOf(best), bestDistance
end

return Perception
