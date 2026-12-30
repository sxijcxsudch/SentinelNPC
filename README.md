# SentinelNPC

An independent server-side NPC controller for Roblox experiences, written in Luau. It combines line-of-sight detection, target tracking, pathfinding, patrol routes, and a configurable capture callback.

**Status:** Initial development preview (0.1.0). The code and tests are provided, but the integration has not yet been executed in Roblox Studio. No production usage, adoption metrics, or external contributors are claimed.

## Features

- Five explicit states: Idle, Patrol, Chase, Investigate, Attack.
- Configurable range and horizontal field of view; walls can block detection.
- Last-known-position memory rather than tracking targets through walls.
- Roblox PathfindingService navigation, blocked-path replanning, and stuck recovery.
- Server-side NPC ownership when supported by the rig.
- Pluggable target provider, state-change hook, and attack callback.
- No third-party libraries or external HTTP requests.

## Installation

### Option A — Roblox Studio only

1. Open a blank baseplate in Roblox Studio.
2. In ServerScriptService, insert a ModuleScript named `SentinelNPC`.
3. Paste the contents of `src/SentinelNPC/init.luau` into it.
4. Inside that ModuleScript, insert four child ModuleScripts named exactly `Config`, `Policy`, `Perception`, and `Navigator`. Paste each matching .luau file into its corresponding ModuleScript.
5. Insert an R6 or R15 humanoid rig into Workspace and name it `Guard`. Ensure its root and rig are unanchored, it is alive, and its floor is walkable.
6. In ServerScriptService, insert a Script named `GuardExample`, and paste `examples/Guard.server.luau`.
7. Press Play. Walk in front of the guard and then behind a solid wall. Observe its state through the Output window and the NPC's `SentinelState` attribute.

The demo reports captures without applying damage. The two patrol points require open floor in the positive Z direction.

### Option B — Rojo

With Rojo installed and its Roblox Studio plugin connected, run `rojo serve` in this repository and connect Studio to the server. The default project maps the library into ServerScriptService. Install the example and rig manually as above. Select a blank development place before syncing.

## Minimal usage

```lua
local Sentinel = require(game.ServerScriptService.SentinelNPC)
local guard = workspace.Guard
local controller = Sentinel.new(guard, {
    PatrolPoints = {
        Vector3.new(0, 3, 0),
        Vector3.new(0, 3, 25),
    },
    Config = {
        SightRange = 50,
        FieldOfView = 130,
        ChaseSpeed = 15,
    },
    OnAttack = function(npc, target)
        print(npc.Name, "caught", target.Name)
    end,
})
controller:Start()
guard.Destroying:Connect(function()
    controller:Destroy()
end)
```

Choose patrol positions near your rig's root height and on reachable ground.

## API

| Function / property | Description |
| --- | --- |
| `Sentinel.new(model, options?)` | Construct a controller for a living humanoid rig. |
| `controller:Start()` | Start the server update loop; repeated starts are ignored. |
| `controller:Stop()` | Stop movement, release path resources, and restore original WalkSpeed. |
| `controller:Destroy()` | Permanently stop the controller. |
| `controller.State` | Current public state string. Read only by convention. |
| `controller.Target` | Current model reference, possibly retained while investigating. |
| `options.PatrolPoints` | Array of Vector3 positions. Defaults to no patrol. |
| `options.Config` | Table of setting overrides. |
| `options.TargetProvider` | Optional non-yielding function returning an array of target Models; defaults to player characters. |
| `options.OnAttack` | Non-yielding function receiving (npcModel, targetModel). Called at most once per AttackCooldown while detection succeeds. |
| `options.OnStateChanged` | Non-yielding function receiving (newState, previousState). |

### Settings

Distances are studs; times are seconds.

| Key | Default |
| --- | ---: |
| SightRange | 65 |
| FieldOfView (degrees) | 120 |
| LoseSightAfter | 5 |
| AttackRange | 4 |
| AttackCooldown | 1.2 |
| PatrolSpeed | 9 |
| ChaseSpeed | 16 |
| TickInterval | 0.15 |
| RepathInterval | 0.8 |
| GoalMoveThreshold | 5 |
| ArrivalRadius | 3 |
| StuckTimeout | 1.5 |
| AgentRadius | 2 |
| AgentHeight | 5 |
| AgentCanJump | true |
| AgentCanClimb | false |

Keep ArrivalRadius smaller than AttackRange, and tune agent dimensions to match your NPC. Vision uses queryable geometry, so ensure obstacles have CanQuery enabled.

## State transitions

```mermaid
flowchart TD
    A[Tick: inspect targets] --> B{Visible target?}
    B -->|Yes| C{Within attack range?}
    C -->|Yes| D[Attack callback]
    C -->|No| E[Chase]
    B -->|No| F{Recent last-known position not reached?}
    F -->|Yes| G[Investigate]
    F -->|No| H{Patrol route?}
    H -->|Yes| I[Patrol]
    H -->|No| J[Idle]
```

## Testing

Install `tests/UnitTests.server.luau` as a temporary Script in ServerScriptService. Press Play and inspect Output. The script includes decision-state and configuration assertions. Remove the test script after running.

Manual integration checklist:
- [ ] Guard patrols between reachable points.
- [ ] Guard notices a player entering its field of view.
- [ ] A solid wall blocks detection.
- [ ] Guard searches only the last known position when sight is lost.
- [ ] Guard navigates around a wall and replans after a new obstruction.
- [ ] Guard does not spam the capture hook during cooldown.
- [ ] Stop halts motion and Destroy disconnects path callbacks.
- [ ] Multiple guards behave acceptably in a local multiplayer test.

## Limitations and roadmap

This preview uses simple target selection and one update loop per NPC. Hearing, group coordination, advanced cover, animations, combat validation and high-NPC-count scheduling are outside the initial scope. Environments with moving obstacles, stairs, complex terrain or custom rigs require testing and tuning. Applications should implement their own server-side damage, team and game-state checks before adding combat.

## Contributing

See CONTRIBUTING.md for the development workflow. Any future project maintainer should review submissions and accurately describe adoption and usage. This repository is the public source distribution of SentinelNPC.

## License

MIT license — see LICENSE. The copyright holder may be updated by the person authorized to release the project.
