// verko. / pool v1.0-beta — by aunvek & GPT-6.2
function makePhysics(){
 const W=900,H=450,R=10,P=21,DT=1/240,MAX=1200;
 const pockets=[[0,0],[W/2,0],[W,0],[0,H],[W/2,H],[W,H]];
 function ball(id,x,y){return {id,x,y,vx:0,vy:0,active:true}}
 function setup(mode="rack"){
  const b=[ball(0,220,225)];
  if(mode==="bank")return [...b,ball(1,650,155),ball(8,730,320)];
  if(mode==="cut")return [...b,ball(1,570,180),ball(8,700,320)];
  const ids=[1,9,2,10,8,3,4,11,12,5,13,6,14,7,15];let k=0;
  for(let row=0;row<5;row++)for(let i=0;i<=row;i++)b.push(ball(ids[k++],650+row*(R*2+0.3)*Math.sqrt(3)/2,225+(i-row/2)*(R*2+0.3)));
  return b;
 }
 function clone(b){return b.map(x=>({...x}))}
 function shoot(b,angle,power){const c=b.find(x=>x.id===0&&x.active);if(!c||!Number.isFinite(angle)||!Number.isFinite(power)||moving(b))return false;const s=Math.max(0,Math.min(100,power))*MAX/100;if(s===0)return false;c.vx=Math.cos(angle)*s;c.vy=Math.sin(angle)*s;return true}
 function moving(b){return b.some(x=>x.active&&Math.hypot(x.vx,x.vy)>0)}
 function step(b,dt=DT){
  for(const a of b){if(!a.active)continue;a.x+=a.vx*dt;a.y+=a.vy*dt;
   if(pockets.some(([x,y])=>Math.hypot(a.x-x,a.y-y)<P)){a.active=false;a.vx=a.vy=0;continue}
   if(a.x<R){a.x=R;if(a.vx<0)a.vx*=-.82}if(a.x>W-R){a.x=W-R;if(a.vx>0)a.vx*=-.82}
   if(a.y<R){a.y=R;if(a.vy<0)a.vy*=-.82}if(a.y>H-R){a.y=H-R;if(a.vy>0)a.vy*=-.82}
  }
  for(let pass=0;pass<2;pass++)for(let i=0;i<b.length;i++)for(let j=i+1;j<b.length;j++){
   const a=b[i],c=b[j];if(!a.active||!c.active)continue;let dx=c.x-a.x,dy=c.y-a.y,d=Math.hypot(dx,dy);if(d>=2*R)continue;
   const nx=d>1e-8?dx/d:1,ny=d>1e-8?dy/d:0,over=(2*R-d)/2+.001;
   a.x-=nx*over;a.y-=ny*over;c.x+=nx*over;c.y+=ny*over;
   const rel=(c.vx-a.vx)*nx+(c.vy-a.vy)*ny;
   if(rel<0){const impulse=-(1+.96)*rel/2;a.vx-=impulse*nx;a.vy-=impulse*ny;c.vx+=impulse*nx;c.vy+=impulse*ny}
  }
  for(const a of b){if(!a.active)continue;const speed=Math.hypot(a.vx,a.vy),next=Math.max(0,speed-180*dt);if(next<1){a.vx=a.vy=0}else{a.vx*=next/speed;a.vy*=next/speed}}
  return b;
 }
 function predict(b,angle,power,seconds=8){const copy=clone(b);const paths=Object.fromEntries(copy.filter(a=>a.active).map(a=>[a.id,[[a.x,a.y]]]));if(!shoot(copy,angle,power))return paths;for(let i=0;i<Math.min(2400,Math.ceil(seconds/DT))&&moving(copy);i++){step(copy);if(i%8===0||!moving(copy))for(const a of copy){const path=paths[a.id];if(!path)continue;const last=path[path.length-1];if(Math.hypot(a.x-last[0],a.y-last[1])>1)path.push([a.x,a.y])}}return paths}
 return {W,H,R,P,DT,pockets,ball,setup,clone,shoot,moving,step,predict};
}
const PoolPhysics = makePhysics();
if (typeof module !== 'undefined') module.exports = PoolPhysics;
