# verko. / pool

![verko.](assets/verko.svg)

**by aunvek & GPT-6.2**

## v1.7 Beta — finite-energy multi-ball prediction

Experimental Luau overlay, without a menu or a separate table. Insert toggles lines; End closes the overlay.

White = cue ball; gold = other moving balls. Endpoint markers show simulated final positions, not guaranteed outcomes.

## Changes

- Reads the visible power percentage from the pool interface. If it is absent or zero, no extended path is displayed.
- Simulates all detected balls, with individual estimated radii, velocity, friction, energy loss, cushion reflections, pocket capture and chained equal-mass collisions.
- Uses adaptive bounded integration steps, a finite time horizon, cached trajectories and reusable visual instances. Visual refresh is capped at 30 Hz to limit computation.
- Maintains the table-local plane and hides predictions while real balls are moving.
- Does not send shot commands or modify the game's state.

## Verification and limitations

Seven numerical tests of the simulation logic passed under Lua 5.4 with a Vector2 compatibility shim: zero power, increasing distance with power, chain collisions, untouched stationary ball, unchanged input snapshot, cushion bounce and pocket capture. These tests do not validate the Roblox integration.

The studio's [public development log](https://devquo.games/) confirms a custom 2D physics engine rendered in 3D. The [equipment catalog](https://8ballduels-wiki.wiki/wiki/equipment/) reports different cue attributes but no exact conversion formula. The simulation's power curve, drag, restitution, cushion offsets and pocket capture radius are estimates. Spin and cue-specific force multipliers are not calibrated. Exact native cue direction and percentage-label detection remain untested in-game. No measured frame-time or accuracy guarantee.

Use only in authorized environments. Review remote code before running. Runtime compatibility is unverified.
