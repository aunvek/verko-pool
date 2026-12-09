# verko. / pool

![verko.](assets/verko.svg)

**by aunvek & GPT-6.2**

## Roblox / Luau — v1.1 Beta

`verko.lua` is a self-contained native Roblox LocalScript for a practice pool table.

1. Open an experience you own in Roblox Studio.
2. Create a LocalScript in StarterPlayer > StarterPlayerScripts.
3. Paste the contents of [verko.lua](verko.lua).
4. Press Play. Click or tap the practice table to aim, adjust force with +/- and press TACAR. Insert toggles the panel.

Includes six pockets, equal-mass collisions, cushions, friction, 240 Hz fixed simulation steps, trajectory preview, three practice layouts and reset. All balls and trajectories are simulated locally in a separate ScreenGui. It does not inspect or modify the live 8 Ball Duels table, automate live shots, or connect to its remotes.

The Roblox port is not yet runtime-tested in Studio. Physics is approximate, without spin or official 8-ball rules, and not calibrated to 8 Ball Duels.

## Browser edition — v1.0 Beta

The original browser simulator is retained: open `index.html` locally. Run `node tests.js` to check the JavaScript physics. The eight initial JavaScript checks passed; they are not tests of the Luau port.
