-- SentinelNPC: server-side NPC decision and movement controller.
local Config = require(script.Config)
local Perception = require(script.Perception)
local Navigator = require(script.Navigator)
local Policy = require(script.Policy)

local Sentinel = {}
Sentinel.__index = Sentinel

function Sentinel.new(model, options)
    options = options or {}
    assert(typeof(model) == "Instance" and model:IsA("Model"), "Expected an NPC model")
    local humanoid = model:FindFirstChildOfClass("Humanoid")
    local root = model:FindFirstChild("HumanoidRootPart")
    assert(humanoid and root and root:IsA("BasePart"), "NPC requires Humanoid and HumanoidRootPart")
    assert(not root.Anchored, "NPC HumanoidRootPart must be unanchored")
    local config = Config.resolve(options.Config)
    local patrol = table.clone(options.PatrolPoints or {})
    for _, point in ipairs(patrol) do
        assert(typeof(point) == "Vector3", "PatrolPoints must contain Vector3 values")
    end
    assert(options.TargetProvider == nil or type(options.TargetProvider) == "function", "TargetProvider must be a function")
    assert(options.OnAttack == nil or type(options.OnAttack) == "function", "OnAttack must be a function")
    assert(options.OnStateChanged == nil or type(options.OnStateChanged) == "function", "OnStateChanged must be a function")
    return setmetatable({
        Model = model, State = "Idle", Target = nil,
        _root = root, _humanoid = humanoid, _config = config, _patrol = patrol,
        _patrolIndex = 1, _navigator = Navigator.new(root, humanoid, config),
        _targetProvider = options.TargetProvider or Perception.playerCharacters,
        _onAttack = options.OnAttack, _onStateChanged = options.OnStateChanged,
        _lastSeen = nil, _lastSeenAt = -math.huge, _lastAttack = -math.huge,
        _running = false, _destroyed = false, _generation = 0,
        _originalSpeed = humanoid.WalkSpeed,
    }, Sentinel)
end

function Sentinel:_setState(state)
    if self.State == state then return end
    local previous = self.State
    self.State = state
    self.Model:SetAttribute("SentinelState", state)
    if self._onStateChanged then
        -- Observer errors cannot stop the AI loop. Callbacks should not yield.
        local ok, err = pcall(self._onStateChanged, state, previous)
        if not ok then warn("[SentinelNPC] State callback:", err) end
    end
end

function Sentinel:_tick()
    local config, root, humanoid = self._config, self._root, self._humanoid
    local now = os.clock()
    local candidates = self._targetProvider()
    assert(type(candidates) == "table", "TargetProvider must return an array of Models")
    local target, targetRoot, distance = Perception.find(self.Model, root, config, candidates, self.Target)
    local visible = target ~= nil
    if visible then
        self.Target = target
        self._lastSeen = targetRoot.Position
        self._lastSeenAt = now
    end
    local reached = not self._lastSeen or (root.Position - self._lastSeen).Magnitude <= config.ArrivalRadius
    local state = Policy.decide(visible, distance, config.AttackRange,
        now - self._lastSeenAt, config.LoseSightAfter, reached, #self._patrol > 0)
    local previous = self.State
    self:_setState(state)
    if not self._running then return end
    if state == "Attack" then
        if previous ~= state then self._navigator:stop() end
        if now - self._lastAttack >= config.AttackCooldown then
            self._lastAttack = now
            if self._onAttack then
                local ok, err = pcall(self._onAttack, self.Model, target)
                if not ok then warn("[SentinelNPC] Attack callback:", err) end
            end
        end
    elseif state == "Chase" then
        humanoid.WalkSpeed = config.ChaseSpeed
        self._navigator:update(targetRoot.Position)
    elseif state == "Investigate" then
        humanoid.WalkSpeed = config.PatrolSpeed
        self._navigator:update(self._lastSeen)
    elseif state == "Patrol" then
        self.Target, self._lastSeen = nil, nil
        humanoid.WalkSpeed = config.PatrolSpeed
        if self._navigator:update(self._patrol[self._patrolIndex]) == "Arrived" then
            self._patrolIndex = self._patrolIndex % #self._patrol + 1
        end
    else
        self.Target, self._lastSeen = nil, nil
        if previous ~= state then self._navigator:stop() end
    end
end

function Sentinel:Start()
    assert(not self._destroyed, "Cannot start destroyed controller")
    if self._running then return self end
    self._running = true
    self._generation += 1
    local generation = self._generation
    self._originalSpeed = self._humanoid.WalkSpeed
    self.Model:SetAttribute("SentinelState", self.State)
    -- Give the server ownership of the NPC assembly where Roblox permits it.
    pcall(function() self._root:SetNetworkOwner(nil) end)
    task.spawn(function()
        while self._running and self._generation == generation and self.Model:IsDescendantOf(workspace)
            and self._humanoid.Health > 0 do
            local ok, err = pcall(function() self:_tick() end)
            if not ok then
                warn("[SentinelNPC] Controller stopped:", err)
                break
            end
            task.wait(self._config.TickInterval)
        end
        if self._generation == generation then self:Stop() end
    end)
    return self
end

function Sentinel:Stop()
    if not self._running then return end
    self._running = false
    self._generation += 1
    self._navigator:stop()
    self._humanoid.WalkSpeed = self._originalSpeed
    self.Target, self._lastSeen = nil, nil
    self._lastSeenAt = -math.huge
    self:_setState("Idle")
end

function Sentinel:Destroy()
    if self._destroyed then return end
    self._destroyed = true
    self:Stop()
end

return Sentinel
