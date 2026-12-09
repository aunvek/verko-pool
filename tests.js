const assert=require("node:assert/strict"),P=require("./physics.js");
const rack=P.setup();assert.equal(rack.length,16);assert.equal(new Set(rack.map(b=>b.id)).size,16);
let b=[P.ball(0,100,225),P.ball(1,200,225)];const before=JSON.stringify(b),paths=P.predict(b,0,55);assert.equal(JSON.stringify(b),before);assert.ok(paths[1].length>2);assert.ok(P.shoot(b,0,55));for(let i=0;i<150;i++)P.step(b);assert.ok(b[1].x>200);
b=[P.ball(0,40,220)];P.shoot(b,Math.PI,30);for(let i=0;i<80;i++)P.step(b);assert.ok(b[0].vx>0);
b=[P.ball(0,450,40)];P.shoot(b,-Math.PI/2,30);for(let i=0;i<80;i++)P.step(b);assert.ok(!b[0].active);
b=P.setup("cut");P.shoot(b,.2,100);for(let i=0;i<2400;i++)P.step(b);assert.ok(!P.moving(b));
console.log("Pool physics checks passed");