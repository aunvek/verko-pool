# verko. / pool

![verko.](assets/verko.svg)

**by aunvek & GPT-6.2**

## v1.1 Beta — Roblox Luau

Self-contained pool practice simulator with a native Roblox interface. All balls and trajectories are simulated separately from the live game.

## Loader

```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/aunvek/verko-pool/main/verko.lua"))()
```

This loader requires an environment that supports both HttpGet and loadstring. Review the source before executing remote code. In standard Roblox Studio, copy verko.lua into a LocalScript in StarterPlayerScripts in an experience you own and press Play instead.

## Controls

Click or tap the practice table to aim, adjust force with +/- and press TACAR. Insert toggles the panel.

Six pockets, collisions, cushion rebounds, friction, 240 Hz fixed simulation steps, trajectory preview, three practice layouts and reset.

## Status

The Luau version is not runtime-tested. Physics is approximate and not calibrated to 8 Ball Duels. This script does not inspect or modify the live game table or automate live shots.
