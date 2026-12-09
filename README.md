# verko. / pool

![verko.](assets/verko.svg)

**by aunvek & GPT-6.2**

## v1.5 Beta — automatic trajectory overlay

Experimental Luau overlay that draws directly over the existing 8 Ball Duels table. No menu, separate table or manual marking.

```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/aunvek/verko-pool/main/verko.lua"))()
```

Insert toggles the lines; End closes the overlay. White = cue ball, gold = object ball, cyan = cue ball after impact.

## Compatibility

Automatic discovery uses conservative object-name and geometry heuristics for visible Workspace or PlayerGui objects. A user diagnostic confirmed visible MeshParts named Ball0 through Ball15 (as present in the match) under Balls, and PoolTable_1 under TableModel. The detector now recognizes numbered table meshes and estimates apparent ball radii from world-space dimensions. Actual cushion boundaries and cue direction remain unverified. If no matching table/balls are found, the overlay remains hidden and emits a warning. Aim uses a recognized cue stick or an estimated cursor direction. Rectangular screen-space collision model, no spin or force calibration. Does not automate shots or access remotes.

Runtime compatibility has not been tested. Use only where permitted. Review source before running remote code.


v1.5 uses the observed Balls/Ball0 and TableModel/PoolTable_N naming directly and reports the specific failed detection stage in the console. Runtime remains unverified.
