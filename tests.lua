-- Standalone Lua 5.4 regression harness for the exact solver in verko.lua.
-- Run: lua tests.lua from the repository root. No Roblox or network required.
local f=assert(io.open("verko.lua","r"))
local source=f:read("*a");f:close()
local first=assert(source:find("local EPS=.001",1,true))
local last=assert(source:find("-- Names are conservative hints",first,true))
local V={}
local mt={}
function V.new(x,y) return setmetatable({X=x,Y=y},mt) end
V.zero=V.new(0,0)
function mt.__index(v,k)
    if k=="Magnitude" then return math.sqrt(v.X*v.X+v.Y*v.Y) end
    if k=="Unit" then local m=v.Magnitude;return m>0 and V.new(v.X/m,v.Y/m) or V.zero end
    if k=="Dot" then return function(a,b) return a.X*b.X+a.Y*b.Y end end
end
function mt.__add(a,b) return V.new(a.X+b.X,a.Y+b.Y) end
function mt.__sub(a,b) return V.new(a.X-b.X,a.Y-b.Y) end
function mt.__mul(a,b)
    if type(a)=="number" then return V.new(a*b.X,a*b.Y) end
    return V.new(a.X*b,a.Y*b)
end
function mt.__div(a,b) return V.new(a.X/b,a.Y/b) end
function mt.__unm(a) return V.new(-a.X,-a.Y) end
local env=setmetatable({Vector2=V},{__index=_G})
env.math=setmetatable({clamp=function(x,a,b) return math.max(a,math.min(b,x)) end},{__index=math})
local solver=assert(load(source:sub(first,last-1).."\nreturn simulate","solver","t",env))()
local rect={min=V.new(0,0),max=V.new(100,50)}
local function ball(id,x,y) return {id=id,p=V.new(x,y),r=1} end
local function endp(p) return p[#p] end
local function run(b,p,d) return solver(b,rect,d or V.new(1,0),p) end
local checks=0
local function check(c,name) assert(c,name);checks=checks+1;print("PASS "..name) end
local p=run({ball(0,20,25)},0)
check(#p[1]==1,"zero power")
local low=run({ball(0,20,25)},.1)
local high=run({ball(0,20,25)},.2)
check(endp(high[1]).X>endp(low[1]).X and endp(low[1]).X>20,"power monotonic in unobstructed path")
local b={ball(0,20,25),ball(1,30,25),ball(2,40,25),ball(3,70,40)}
p=run(b,.55)
check(#p[2]>1 and #p[3]>1,"chained impacts")
check(#p[4]==1,"uncontacted ball stays still")
check(b[1].p.X==20 and b[2].p.X==30 and b[1].v==nil,"snapshot unchanged")
p=run({ball(0,95,25)},.5)
local bounced=false
for i=2,#p[1] do if p[1][i].X<p[1][i-1].X then bounced=true end end
check(bounced,"cushion bounce")
local _,outcomes=run({ball(0,50,5)},.4,V.new(0,-1))
check(outcomes[1]=="pocket","swept side pocket")
p,outcomes=run({ball(0,20,25),ball(1,45,25)},1)
check(#p[2]>1,"high-speed contact")
local co=coroutine.create(function() return solver({ball(0,20,25)},rect,V.new(1,0),.2,coroutine.yield) end)
local yields,async=0,nil
repeat
    local ok,result=coroutine.resume(co);assert(ok,result)
    if coroutine.status(co)=="dead" then async=result else yields=yields+1 end
until coroutine.status(co)=="dead"
check(yields>0 and math.abs(endp(async[1]).X-endp(high[1]).X)<1e-8,"cooperative solver agrees with synchronous")
print(checks.." checks passed")
