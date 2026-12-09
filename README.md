# verko. / pool

![verko.](assets/verko.svg)

**by aunvek & GPT-6.2**

## v1.6 Beta — table-space trajectory overlay

Experimental Luau overlay. No menu or separate table. Insert toggles lines; End closes the overlay.

White = cue ball; gold = object ball; cyan = cue ball after impact.

## Architecture

- Identifies the observed Balls/Ball0..Ball15 and TableModel/PoolTable_N meshes.
- Calculates collisions in a horizontal table-local plane using mesh dimensions and ball radius, then projects the result onto the screen.
- Reuses line and marker instances instead of recreating them every frame.
- Limits visual updates to 60 Hz, refreshes object discovery every two seconds, hides prediction while observed balls are moving, and cleans up render/input connections on exit.
- Estimates shot direction from recognized cue geometry or a pointer ray; retains pointer direction during power charging.
- Handles transient missing objects and render errors without repeatedly printing the same warning.

## Research and limitations

The studio's public [development log](https://devquo.games/) describes a 2D physics engine rendered in 3D, cue-ball spin, and changes to pocket positions and replication. The [official game page](https://www.roblox.com/games/116921506811323/8-Ball-Duels) lists equipment, trickshots and 9-ball mode, and warns of permanent bans for cheating.

The exact physics constants, cushion and pocket geometry, current cue orientation, power and spin are not verified. Cushion inset fractions and collision behavior are approximations. No multi-ball time simulation, calibrated force or spin model. No remotes or automated shots.

The new version has been source-reviewed, not runtime-tested in Roblox. Use only in an authorized environment. Review any remote code before running it.
