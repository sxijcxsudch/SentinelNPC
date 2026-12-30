-- A pure decision function, independent of Roblox services.
local Policy = {}

function Policy.decide(visible, distance, attackRange, secondsSinceSeen, memoryDuration, reachedLastSeen, hasPatrol)
    if visible then
        if distance <= attackRange then
            return "Attack"
        end
        return "Chase"
    end
    if secondsSinceSeen < memoryDuration and not reachedLastSeen then
        return "Investigate"
    end
    return if hasPatrol then "Patrol" else "Idle"
end

return table.freeze(Policy)
