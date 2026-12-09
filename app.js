// verko. / pool — standalone practice UI
"use strict";
const P=PoolPhysics,$=id=>document.getElementById(id);
const canvas=$("table"),ctx=canvas.getContext("2d");
const colors=["#f5f0e6","#e4ba34","#2879c9","#c62e39","#7949a7","#e57e27","#26925b","#8e383b","#151519"];
let balls=P.setup(),paths={},shots=0,last=performance.now(),acc=0;
const angle=()=>Number($("angle").value)*Math.PI/180,power=()=>Number($("power").value);
function refresh(){const moving=P.moving(balls),cue=balls.find(b=>b.id===0&&b.active);$("aOut").value=Number($("angle").value).toFixed(1)+"°";$("pOut").value=power()+"%";$("shoot").disabled=moving||!cue;$("angle").disabled=moving;$("power").disabled=moving;$("remaining").textContent="Bolas: "+balls.filter(b=>b.active&&b.id!==0).length;$("shots").textContent="Tacadas: "+shots;$("status").textContent=moving?"Em movimento":cue?"Pronto":"Bola branca encaçapada — reinicie";paths=!moving&&cue&&$("preview").checked?P.predict(balls,angle(),power()):{}}
function reset(){balls=P.setup($("layout").value);shots=0;acc=0;$("angle").value=0;refresh()}
function draw(){ctx.fillStyle="#164d3e";ctx.fillRect(0,0,P.W,P.H);ctx.strokeStyle="#ffffff18";ctx.lineWidth=1;ctx.beginPath();ctx.moveTo(225,0);ctx.lineTo(225,P.H);ctx.stroke();for(const [x,y] of P.pockets){ctx.fillStyle="#07090a";ctx.beginPath();ctx.arc(x,y,P.P,0,Math.PI*2);ctx.fill()}
 for(const [id,path] of Object.entries(paths)){if(path.length<2)continue;ctx.beginPath();ctx.moveTo(...path[0]);for(const p of path.slice(1))ctx.lineTo(...p);ctx.setLineDash([6,6]);ctx.strokeStyle=Number(id)===0?"#ffffffb0":"#ffc2a080";ctx.lineWidth=1.7;ctx.stroke();ctx.setLineDash([])}
 const cue=balls.find(b=>b.id===0&&b.active);if(cue&&!P.moving(balls)){ctx.strokeStyle="#e3c49f";ctx.lineWidth=3;ctx.beginPath();ctx.moveTo(cue.x-Math.cos(angle())*23,cue.y-Math.sin(angle())*23);ctx.lineTo(cue.x-Math.cos(angle())*105,cue.y-Math.sin(angle())*105);ctx.stroke()}
 for(const b of balls){if(!b.active)continue;ctx.save();ctx.translate(b.x,b.y);ctx.beginPath();ctx.arc(0,0,P.R,0,Math.PI*2);ctx.fillStyle=b.id>8?"#eee9df":colors[b.id];ctx.fill();ctx.clip();if(b.id>8){ctx.fillStyle=colors[b.id-8];ctx.fillRect(-P.R,-5,P.R*2,10)}if(b.id!==0){ctx.fillStyle="#f0ebe1";ctx.beginPath();ctx.arc(0,0,5,0,Math.PI*2);ctx.fill();ctx.fillStyle="#151515";ctx.font="bold 7px sans-serif";ctx.textAlign="center";ctx.textBaseline="middle";ctx.fillText(String(b.id),0,0)}ctx.restore();ctx.beginPath();ctx.arc(b.x,b.y,P.R,0,Math.PI*2);ctx.strokeStyle="#0007";ctx.lineWidth=1;ctx.stroke()}
}
function fire(){if(P.shoot(balls,angle(),power())){shots++;refresh()}}
canvas.addEventListener("pointerdown",e=>{if(P.moving(balls))return;const cue=balls.find(b=>b.id===0&&b.active);if(!cue)return;const r=canvas.getBoundingClientRect(),s=getComputedStyle(canvas),l=parseFloat(s.borderLeftWidth)||0,t=parseFloat(s.borderTopWidth)||0,w=r.width-l-(parseFloat(s.borderRightWidth)||0),h=r.height-t-(parseFloat(s.borderBottomWidth)||0);const x=(e.clientX-r.left-l)*P.W/w,y=(e.clientY-r.top-t)*P.H/h;if(Math.hypot(x-cue.x,y-cue.y)<1)return;$("angle").value=Math.atan2(y-cue.y,x-cue.x)*180/Math.PI;refresh()});
for(const id of ["angle","power","preview"])$(id).addEventListener("input",refresh);
$("layout").addEventListener("change",reset);$("reset").addEventListener("click",reset);$("shoot").addEventListener("click",fire);
function loop(now){const wasMoving=P.moving(balls);acc+=Math.min(.1,(now-last)/1000);last=now;while(acc>=P.DT){if(P.moving(balls))P.step(balls);acc-=P.DT}if(wasMoving&&!P.moving(balls))refresh();draw();requestAnimationFrame(loop)}
refresh();requestAnimationFrame(loop);
