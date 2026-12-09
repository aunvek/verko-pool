# verko. / pool

![verko.](assets/verko.svg)

**by aunvek & GPT-6.2**

## v1.8 Beta

Experimental trajectory model in Luau. No menu or separate table. Insert toggles lines; End closes the overlay.

White = cue ball; gold = other moving balls; cyan ring = predicted pocket. A final marker is omitted for a ball that has not stopped within the simulation limit.

## Improvements

- Table-local geometry and independent ball radii.
- Adaptive small integration steps, trapezoidal friction integration, four contact-resolution passes, finite energy, swept pocket detection, and tangential cushion loss.
- Uses six plausible visible pocket centers if found; otherwise uses estimated geometry. Prefers a plausible visible native aim-guide segment, then recognized cue geometry, then pointer direction.
- Caches the visible power label, including decimal formatting. No extended paths at zero or unknown power.
- Cooperative simulation with a soft CPU budget; cancels stale jobs on changes in quantized shot inputs. Reuses visual instances and bounds the number of path segments.
- Does not automate shots, send remotes or modify live physics.

## Regression harness

Run `lua tests.lua` from the repository root with Lua 5.4. The harness extracts the actual solver from verko.lua and checks nine scenarios with a Vector2 compatibility shim. The harness is supplied but has not been executed for this release. Source checks only; Roblox integration remains untested.

## Research and limitations

[Devquo development log](https://devquo.games/) describes the custom 2D physics engine rendered in 3D. [Dr. Dave's technical proofs](https://drdavepoolinfo.com/technical-proof/) explain rolling resistance and inelastic impacts. [Pooltool documentation](https://pooltool.readthedocs.io/en/latest/autoapi/pooltool/physics/index.html) describes separate collision/friction models. These references inform modeling, not the game's exact constants.

Force curve, cushion inset, friction, restitution and fallback pocket sizes are estimates. Native aim-guide element identification is heuristic. Spin and cue-specific force multipliers are not calibrated. The time budget is soft, not a guaranteed frame-time bound. Live accuracy and performance require measured validation. Use only where permitted and review remote source before running.
