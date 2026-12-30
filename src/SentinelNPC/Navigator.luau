local PathfindingService = game:GetService("PathfindingService")

-- Roblox path waypoints often sit near floor level, below the rig root.
local function reachedWaypoint(root, position)
    local delta = root.Position - position
    return Vector3.new(delta.X, 0, delta.Z).Magnitude <= 2.5
        and math.abs(delta.Y) <= 5
end

local Navigator = {}
Navigator.__index = Navigator

function Navigator.new(root, humanoid, config)
    return setmetatable({
        root = root, humanoid = humanoid, config = config,
        path = nil, blockedConnection = nil, waypoints = {}, index = 1,
        goal = nil, plannedGoal = nil, lastPlan = -math.huge,
        lastProgress = os.clock(), lastPosition = root.Position,
        blocked = false, generation = 0,
    }, Navigator)
end

function Navigator:_clearPath()
    if self.blockedConnection then
        self.blockedConnection:Disconnect()
        self.blockedConnection = nil
    end
    if self.path then
        self.path:Destroy()
        self.path = nil
    end
    self.waypoints = {}
    self.index = 1
end

function Navigator:stop()
    self.generation += 1
    self:_clearPath()
    self.goal = nil
    self.plannedGoal = nil
    self.blocked = false
    self.lastPlan = -math.huge
    self.humanoid:MoveTo(self.root.Position)
end

function Navigator:_plan(goal, now)
    self:_clearPath()
    self.lastPlan = now
    self.plannedGoal = goal
    self.blocked = false
    self.lastProgress = now
    self.lastPosition = self.root.Position
    local generation = self.generation
    local path = PathfindingService:CreatePath({
        AgentRadius = self.config.AgentRadius,
        AgentHeight = self.config.AgentHeight,
        AgentCanJump = self.config.AgentCanJump,
        AgentCanClimb = self.config.AgentCanClimb,
        WaypointSpacing = 4,
    })
    local ok = pcall(function()
        path:ComputeAsync(self.root.Position, goal)
    end)
    if self.generation ~= generation then
        path:Destroy()
        return false
    end
    if not ok or path.Status ~= Enum.PathStatus.Success then
        path:Destroy()
        self.humanoid:MoveTo(self.root.Position)
        return false
    end
    self.path = path
    self.waypoints = path:GetWaypoints()
    self.index = 1
    self.blockedConnection = path.Blocked:Connect(function(index)
        if index >= self.index then
            self.blocked = true
        end
    end)
    return true
end

function Navigator:update(goal)
    local now = os.clock()
    self.goal = goal
    if (self.root.Position - goal).Magnitude <= self.config.ArrivalRadius then
        self:stop()
        return "Arrived"
    end
    if (self.root.Position - self.lastPosition).Magnitude >= 0.75 then
        self.lastPosition = self.root.Position
        self.lastProgress = now
    end
    local movedGoal = not self.plannedGoal or (goal - self.plannedGoal).Magnitude >= self.config.GoalMoveThreshold
    local stuck = now - self.lastProgress >= self.config.StuckTimeout
    local exhausted = self.index > #self.waypoints
    local needsPlan = movedGoal or self.blocked or stuck or exhausted or not self.path
    if needsPlan and now - self.lastPlan >= self.config.RepathInterval then
        if not self:_plan(goal, now) then
            return "Waiting"
        end
    end
    local waypoint = self.waypoints[self.index]
    -- Skip only already-reached waypoints; do not jump to the final destination.
    while waypoint and reachedWaypoint(self.root, waypoint.Position) do
        self.index += 1
        waypoint = self.waypoints[self.index]
    end
    if not waypoint then
        -- Path ends near the goal; try the latest goal only when the path succeeded.
        if self.path then
            self.humanoid:MoveTo(goal)
        end
        return "Waiting"
    end
    if waypoint.Action == Enum.PathWaypointAction.Jump then
        self.humanoid.Jump = true
    end
    self.humanoid:MoveTo(waypoint.Position)
    return "Moving"
end

return Navigator
