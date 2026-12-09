# verko. / pool

![verko.](assets/verko.svg)

**by aunvek & GPT-6.2**

v1.0 Beta — independent 2D pool practice simulator inspired by 8-ball pool. Does not connect to or read Roblox game state.

## Run

Download or clone the repository and open `index.html` in a browser. No dependencies or server needed. Choose a training layout, aim by clicking the table, adjust power and press Shoot. Reset after a scratch or to repeat a shot. Enable trajectory prediction to study cushions and collisions.

## Physics

Fixed 240 Hz steps, equal-mass ball collisions, cushion restitution, rolling deceleration and six pockets. Preview simulates a cloned board, so it cannot move the real balls. Simplified model: no spin, cue elevation, exact pocket geometry or official 8-ball rules. Not calibrated to 8 Ball Duels.

## Tests

Run `node tests.js` (Node.js installed). The initial physics checks were executed during development; the browser UI still requires manual testing.
