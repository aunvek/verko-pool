# verko. / pool

![verko.](assets/verko.svg)

**by aunvek & GPT-6.2**

## v1.2 Beta — 8 Ball Duels trajectory overlay

Native Luau screen-space overlay for manually marked positions. No separate practice table.

```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/aunvek/verko-pool/main/verko.lua"))()
```

Requires an environment supporting HttpGet and loadstring. Review source before running remote code. The script checks the 8 Ball Duels experience IDs.

## Controls

1. Open the table and press Calibrar. Mark the upper-left and lower-right inner cushion corners.
2. Mark the white ball center. Press Adicionar bolas and mark the other ball centers, then Concluir. Tapping an already marked target removes it.
3. Press Fixar mira and mark the shot direction, or Mira mouse to follow the cursor.
4. White line = cue ball before collision; gold = object ball; cyan = cue ball after collision. Insert toggles the panel; drag the header to move it.
5. After each shot, mark the new white ball position and clear/re-mark the other balls. Recalibrate if the table changes size or position.

## Limitations

Manual markings, approximate ball radius, idealized equal-mass collision and cushion reflections. No automatic ball detection, actual cue angle or power reading, spin or calibrated real-game physics. Each branch stops at the next object collision or its bounce limit; not a full multi-ball simulation. The overlay does not send shots or access game remotes. Runtime compatibility in 8 Ball Duels has not been verified. Use in environments where such overlays are permitted.
