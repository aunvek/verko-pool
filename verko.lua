-- verko. / pool v1.7-beta | by aunvek & GPT-6.2
-- Automatic best-effort trajectory overlay, no menu or manual calibration.
-- Ball and table names confirmed by user diagnostic; cushion offsets and aim remain estimates.
if game.PlaceId ~= 116921506811323 and game.GameId ~= 10526463655 then return end
local Players=game:GetService("Players")
local RunService=game:GetService("RunService")
local UIS=game:GetService("UserInputService")
local player=Players.LocalPlayer
if not player then return end
local pg=player:WaitForChild("PlayerGui")
for _,name in ipairs({"VerkoPoolOverlay","VerkoPoolPractice","VerkoPoolAuto"}) do
    local old=pg:FindFirstChild(name)
    if old then old:Destroy() end
end
local function ui(class,parent,props)
    local o=Instance.new(class)
    for k,v in pairs(props) do o[k]=v end
    o.Parent=parent
    return o
end
local gui=ui("ScreenGui",pg,{Name="VerkoPoolAuto",IgnoreGuiInset=true,ResetOnSpawn=false,DisplayOrder=80,ZIndexBehavior=Enum.ZIndexBehavior.Global})
local lines=ui("Frame",gui,{Size=UDim2.fromScale(1,1),BackgroundTransparency=1,Active=false,ZIndex=2})
local white=Color3.fromRGB(247,242,227)
local gold=Color3.fromRGB(255,207,92)
local cyan=Color3.fromRGB(107,230,255)
local bounds,cue,aim,targets=nil,nil,nil,{}
local enabled=true
local plane=nil
local linePool,markerPool={},{}
local lineUsed,markerUsed=0,0
local function projectPoint(p)
    if not plane then return nil end
    local world=plane.origin+plane.u*p.X+plane.v*p.Y
    local v=plane.cam:WorldToViewportPoint(world)
    if v.Z<=0 then return nil end
    return Vector2.new(v.X,v.Y)
end
local function resetDraw()
    lineUsed,markerUsed=0,0
end
local function finishDraw()
    for i=lineUsed+1,#linePool do linePool[i].Visible=false end
    for i=markerUsed+1,#markerPool do markerPool[i].frame.Visible=false end
end
local function segment(a,b,color,thickness)
    a,b=projectPoint(a),projectPoint(b)
    if not a or not b then return end
    local d=b-a
    if d.Magnitude<.1 then return end
    lineUsed=lineUsed+1
    local f=linePool[lineUsed]
    if not f then
        f=ui("Frame",lines,{AnchorPoint=Vector2.new(.5,.5),BackgroundTransparency=.12,BorderSizePixel=0,Active=false,ZIndex=2})
        linePool[lineUsed]=f
    end
    local mid=(a+b)/2
    f.Position=UDim2.fromOffset(mid.X,mid.Y)
    f.Size=UDim2.fromOffset(d.Magnitude,thickness or 2)
    f.Rotation=math.deg(math.atan2(d.Y,d.X))
    f.BackgroundColor3=color
    f.Visible=true
end
local function circle(p,r,color,filled)
    local center=projectPoint(p)
    if not center then return end
    local edge=projectPoint(p+Vector2.new(r,0))
    if not edge then return end
    local pixels=math.clamp((edge-center).Magnitude,1,40)
    markerUsed=markerUsed+1
    local obj=markerPool[markerUsed]
    if not obj then
        local f=ui("Frame",lines,{AnchorPoint=Vector2.new(.5,.5),BorderSizePixel=0,Active=false,ZIndex=2})
        ui("UICorner",f,{CornerRadius=UDim.new(1,0)})
        obj={frame=f,stroke=ui("UIStroke",f,{Thickness=1.5})}
        markerPool[markerUsed]=obj
    end
    local f=obj.frame
    f.Position=UDim2.fromOffset(center.X,center.Y)
    f.Size=UDim2.fromOffset(pixels*2,pixels*2)
    f.BackgroundColor3=color
    f.BackgroundTransparency=filled and .12 or 1
    obj.stroke.Color=color
    obj.stroke.Enabled=not filled
    f.Visible=true
end
local EPS=.001
-- Independent approximate 2-D model. All coefficients are estimates.
local PHYS={rail=.78,ball=.94,drag=.65,maxSpeed=2.4,curve=1.15,maxTime=8,maxSteps=4000}
local function simulate(snapshot,rect,direction,power)
    local balls,paths={},{}
    local width=rect.max.X-rect.min.X
    local drag=PHYS.drag*width
    local minR=math.huge
    for i,b in ipairs(snapshot) do
        balls[i]={id=b.id,p=b.p,r=b.r,v=Vector2.zero,active=true}
        paths[i]={b.p}
        minR=math.min(minR,b.r)
    end
    if #balls==0 or power<=0 then return paths end
    local speed=PHYS.maxSpeed*width*math.clamp(power,0,1)^PHYS.curve
    balls[1].v=direction*speed
    local dt=math.min(1/120,minR*.4/math.max(speed,EPS))
    local lo,hi=rect.min,rect.max
    local mid=(lo.X+hi.X)/2
    local pockets={lo,Vector2.new(mid,lo.Y),Vector2.new(hi.X,lo.Y),Vector2.new(lo.X,hi.Y),Vector2.new(mid,hi.Y),hi}
    local function sample(i,p,force)
        local path=paths[i]
        if #path>=160 then return end
        local last=path[#path]
        if (p-last).Magnitude>(force and EPS or minR*1.4) then table.insert(path,p) end
    end
    for n=1,math.min(PHYS.maxSteps,math.ceil(PHYS.maxTime/dt)) do
        local any=false
        for i,b in ipairs(balls) do
            if b.active and b.v.Magnitude>EPS then
                any=true
                b.p=b.p+b.v*dt
                for _,p in ipairs(pockets) do
                    if (b.p-p).Magnitude<b.r*2.25 then
                        sample(i,b.p,true)
                        b.active=false
                        b.v=Vector2.zero
                        break
                    end
                end
                if b.active then
                    local x,y,vx,vy=b.p.X,b.p.Y,b.v.X,b.v.Y
                    local bounced=false
                    if x<lo.X+b.r then x=lo.X+b.r;if vx<0 then vx=-vx*PHYS.rail;bounced=true end end
                    if x>hi.X-b.r then x=hi.X-b.r;if vx>0 then vx=-vx*PHYS.rail;bounced=true end end
                    if y<lo.Y+b.r then y=lo.Y+b.r;if vy<0 then vy=-vy*PHYS.rail;bounced=true end end
                    if y>hi.Y-b.r then y=hi.Y-b.r;if vy>0 then vy=-vy*PHYS.rail;bounced=true end end
                    b.p=Vector2.new(x,y)
                    b.v=Vector2.new(vx,vy)
                    if bounced then sample(i,b.p,true) end
                end
            end
        end
        if not any then break end
        for pass=1,2 do
            for i=1,#balls-1 do
                local a=balls[i]
                if a.active then
                    for j=i+1,#balls do
                        local b=balls[j]
                        if b.active then
                            local delta=b.p-a.p
                            local dist=delta.Magnitude
                            local reach=a.r+b.r
                            if dist<reach then
                                local normal=dist>EPS and delta/dist or Vector2.new(1,0)
                                local relative=(b.v-a.v):Dot(normal)
                                local correction=(reach-dist)*.5
                                a.p=a.p-normal*correction
                                b.p=b.p+normal*correction
                                if relative<0 then
                                    sample(i,a.p,true)
                                    sample(j,b.p,true)
                                    local impulse=-(1+PHYS.ball)*relative*.5
                                    a.v=a.v-normal*impulse
                                    b.v=b.v+normal*impulse
                                end
                            end
                        end
                    end
                end
            end
        end
        for i,b in ipairs(balls) do
            if b.active then
                local mag=b.v.Magnitude
                local remaining=math.max(0,mag-drag*dt)
                b.v=remaining>EPS and b.v*(remaining/mag) or Vector2.zero
                if n%6==0 or (mag>EPS and remaining<=EPS) then sample(i,b.p,remaining<=EPS) end
            end
        end
    end
    for i,b in ipairs(balls) do sample(i,b.p,true) end
    return paths
end
-- Names are conservative hints, not a confirmed schema of 8 Ball Duels.
local function norm(s) return string.lower(s):gsub("[^%w]","") end
local function ballId(o)
    local n=norm(o.Name)
    if n=="cueball" or n=="whiteball" or n=="ballwhite" or n=="ballcue" or n=="cueball0" then return 0 end
    local num=tonumber(n:match("^ball(%d+)$") or n:match("^(%d+)ball$") or n:match("^poolball(%d+)$"))
    if not num and o.Parent then
        local p=norm(o.Parent.Name)
        if p=="balls" or p=="poolballs" or p=="ballfolder" then
            num=tonumber(n)
            if n=="white" or n=="cue" then num=0 end
        end
    end
    if num and num>=0 and num<=15 then return num end
end
local function tableName(o)
    local n=norm(o.Name)
    return (o:IsA("BasePart") and o.Parent and o.Parent.Name=="TableModel" and n:match("^pooltable%d+$")~=nil) or n=="cloth" or n=="felt" or n=="playfield" or n=="playingsurface" or n=="tablesurface" or n=="tablefelt" or n=="tablecloth" or n=="pooltable"
end
local function stickName(o)
    local n=norm(o.Name)
    return n=="cuestick" or n=="poolcue" or n=="stick" or n=="cue" or n:match("^atlantistier%d+$")~=nil
end
local function visibleGui(o)
    local p=o
    while p and p~=pg do
        if p:IsA("GuiObject") and not p.Visible then return false end
        if p:IsA("ScreenGui") and not p.Enabled then return false end
        p=p.Parent
    end
    return p==pg
end
local function project(cam,p)
    local v,visible=cam:WorldToViewportPoint(p)
    if v.Z<=0 then return nil end
    return Vector2.new(v.X,v.Y),visible
end
local function screenObject(o,cam)
    if not o.Parent then return nil end
    if o:IsA("GuiObject") then
        if not visibleGui(o) or o.AbsoluteSize.X<2 or o.AbsoluteSize.Y<2 then return nil end
        local a=o.AbsolutePosition
        local b=a+o.AbsoluteSize
        return (a+b)/2,a,b
    end
    local cf,size
    if o:IsA("BasePart") then
        if o.Transparency>=.99 then return nil end
        cf,size=o.CFrame,o.Size
    elseif o:IsA("Model") then
        cf,size=o:GetBoundingBox()
    else return nil end
    if size.Magnitude<.001 then return nil end
    local center,visible=project(cam,cf.Position)
    if not center or not visible then return nil end
    local lo,hi=Vector2.new(math.huge,math.huge),Vector2.new(-math.huge,-math.huge)
    for x=-1,1,2 do for y=-1,1,2 do for z=-1,1,2 do
        local p=project(cam,cf:PointToWorldSpace(Vector3.new(size.X*x/2,size.Y*y/2,size.Z*z/2)))
        if not p then return nil end
        lo=Vector2.new(math.min(lo.X,p.X),math.min(lo.Y,p.Y))
        hi=Vector2.new(math.max(hi.X,p.X),math.max(hi.Y,p.Y))
    end end end
    return center,lo,hi
end
-- Estimate apparent sphere radius using world-space dimensions, not rotated box corners.
local function sphereRadius(o,cam)
    if not o:IsA("BasePart") then return nil end
    local s=o.Size
    local r=math.min(s.X,s.Y,s.Z)/2
    if r<=0 then return nil end
    local a=project(cam,o.Position-cam.CFrame.RightVector*r)
    local b=project(cam,o.Position+cam.CFrame.RightVector*r)
    local c=project(cam,o.Position-cam.CFrame.UpVector*r)
    local d=project(cam,o.Position+cam.CFrame.UpVector*r)
    if not (a and b and c and d) then return nil end
    return ((b-a).Magnitude+(d-c).Magnitude)/4
end
local candidates={balls={},tables={},sticks={},power={}}
local function scan()
    local nextSet={balls={},tables={},sticks={},power={}}
    for _,root in ipairs({workspace,pg}) do
        for _,o in ipairs(root:GetDescendants()) do
            if (o:IsA("BasePart") or o:IsA("Model") or o:IsA("GuiObject")) and not o:IsDescendantOf(gui) then
                local id=ballId(o)
                if id~=nil then table.insert(nextSet.balls,{o=o,id=id,root=root}) end
                if tableName(o) then table.insert(nextSet.tables,{o=o,root=root}) end
                if stickName(o) then table.insert(nextSet.sticks,{o=o,root=root}) end
                if root==pg and (o:IsA("TextLabel") or o:IsA("TextButton")) then table.insert(nextSet.power,o) end
            end
        end
    end
    candidates=nextSet
end
local warned=false
local lastReason=""
local previous={}
local motionUntil=0
local chargeDirection=nil
local function tablePlane(o,ball,cam)
    local cf,size=o.CFrame,o.Size
    local axes={
        {axis=cf.RightVector,span=size.X},
        {axis=cf.UpVector,span=size.Y},
        {axis=cf.LookVector,span=size.Z}
    }
    table.sort(axes,function(a,b) return math.abs(a.axis.Y)<math.abs(b.axis.Y) end)
    local a,b=axes[1],axes[2]
    if a.span<b.span then a,b=b,a end
    local u=Vector3.new(a.axis.X,0,a.axis.Z)
    local v=Vector3.new(b.axis.X,0,b.axis.Z)
    if u.Magnitude<.9 or v.Magnitude<.9 or math.abs(u.Unit:Dot(v.Unit))>.1 then return nil end
    local origin=Vector3.new(o.Position.X,ball.Position.Y,o.Position.Z)
    return {origin=origin,u=u.Unit,v=v.Unit,w=a.span,h=b.span,cam=cam}
end
local function toLocal(world,p)
    local q=world-p.origin
    return Vector2.new(q:Dot(p.u),q:Dot(p.v))
end
local function mouseDirection(cam,world,p)
    local mouse=UIS:GetMouseLocation()
    local ray=cam:ViewportPointToRay(mouse.X,mouse.Y)
    if math.abs(ray.Direction.Y)<.00001 then return nil end
    local t=(p.origin.Y-ray.Origin.Y)/ray.Direction.Y
    if t<=0 then return nil end
    local delta=toLocal(ray.Origin+ray.Direction*t,p)-toLocal(world,p)
    if delta.Magnitude<EPS then return nil end
    return delta.Unit
end
-- Use the displayed percentage rather than treating mouse drag as power.
local function readPower(cam)
    local best,score=nil,-math.huge
    for _,o in ipairs(candidates.power) do
        if o.Parent and visibleGui(o) then
            local percent=tonumber(o.Text:match("^%s*(%d+%.?%d*)%s*%%%s*$"))
            if percent and percent>=0 and percent<=100 then
                local p=o.AbsolutePosition+o.AbsoluteSize/2
                local ancestor=o
                local relevant,named=false,false
                while ancestor and ancestor~=pg do
                    local n=norm(ancestor.Name)
                    if n=="poolgameui" then relevant=true end
                    if n:find("power",1,true) or n:find("force",1,true) then named=true end
                    ancestor=ancestor.Parent
                end
                if relevant and (named or (p.X<cam.ViewportSize.X*.15 and p.Y>cam.ViewportSize.Y*.3)) then
                    local rank=(named and 1000 or 0)-p.X
                    if rank>score then best,score=percent/100,rank end
                end
            end
        end
    end
    return best
end
local function detect(cam)
    local groups={}
    for _,item in ipairs(candidates.balls) do
        local o=item.o
        if o.Parent and o.Parent.Name=="Balls" and o:IsA("BasePart") and o.Name:match("^Ball%d+$") and o.Transparency<.99 then
            local _,visible=project(cam,o.Position)
            if visible then
                local g=groups[o.Parent]
                if not g then g={};groups[o.Parent]=g end
                g[item.id]=o
            end
        end
    end
    local best,chosen,bestCount,bestScore=nil,nil,0,math.huge
    for _,g in pairs(groups) do
        if g[0] then
            local count=0
            for _ in pairs(g) do count=count+1 end
            for _,t in ipairs(candidates.tables) do
                local o=t.o
                if o.Parent and o.Parent.Name=="TableModel" and o:IsA("BasePart") and o.Name:match("^PoolTable_%d+$") then
                    local p=tablePlane(o,g[0],cam)
                    if p then
                        local pos=toLocal(g[0].Position,p)
                        local vertical=math.abs(g[0].Position.Y-o.Position.Y)
                        local score=vertical+pos.Magnitude*.01
                        if math.abs(pos.X)<=p.w*.52 and math.abs(pos.Y)<=p.h*.52 and (count>bestCount or (count==bestCount and score<bestScore)) then
                            best,chosen,bestCount,bestScore=g,p,count,score
                        end
                    end
                end
            end
        end
    end
    if not best then previous={};chargeDirection=nil;return nil,"waiting for visible Balls/Ball0 and TableModel" end
    local ball=best[0]
    local size=ball.Size
    local r=math.min(size.X,size.Y,size.Z)/2
    if r<=EPS or r>=math.min(chosen.w,chosen.h)*.15 then return nil,"invalid ball dimensions" end
    local c=toLocal(ball.Position,chosen)
    -- Mesh includes the outer rails. Fractions are estimates, not game constants.
    local half=Vector2.new(chosen.w*(.5-.047),chosen.h*(.5-.085))
    if half.X<=r or half.Y<=r then return nil,"invalid table bounds" end
    local rect={min=-half,max=half}
    local found={{id=0,p=c,r=r}}
    local nextPositions={}
    local now=os.clock()
    for id,o in pairs(best) do
        local p=toLocal(o.Position,chosen)
        if math.abs(p.X)<=half.X+r and math.abs(p.Y)<=half.Y+r and math.abs(o.Position.Y-ball.Position.Y)<r*2 then
            nextPositions[o]=o.Position
            if previous[o] and (previous[o]-o.Position).Magnitude>r*.045 then motionUntil=now+.18 end
            if id~=0 then
                local size=o.Size
                local rr=math.min(size.X,size.Y,size.Z)/2
                if rr>EPS and rr<r*1.8 and rr>r*.5 then table.insert(found,{id=id,p=p,r=rr}) end
            end
        end
    end
    previous=nextPositions
    if now<motionUntil then chargeDirection=nil;return nil,"balls moving" end
    local direction,nearest=nil,math.huge
    for _,t in ipairs(candidates.sticks) do
        local o=t.o
        if o.Parent and o:IsDescendantOf(workspace) and o:IsA("BasePart") and o.Transparency<.99 then
            local delta=c-toLocal(o.Position,chosen)
            local distance=delta.Magnitude
            if distance>r*1.5 and distance<r*35 and distance<nearest then
                direction=delta.Unit;nearest=distance
            end
        end
    end
    if direction then chargeDirection=direction
    elseif UIS:IsMouseButtonPressed(Enum.UserInputType.MouseButton1) then
        direction=chargeDirection or mouseDirection(cam,ball.Position,chosen)
        chargeDirection=direction
    else
        direction=mouseDirection(cam,ball.Position,chosen)
        chargeDirection=direction
    end
    if not direction then return nil,"aim unavailable" end
    plane=chosen
    table.sort(found,function(a,b) return a.id<b.id end)
    return rect,nil,c,r,found,direction,readPower(cam)
end
local cachedKey,cachedPaths=nil,nil
local function signature(rect,balls,d,power)
    local r=balls[1].r
    local q=math.max(EPS,r*.04)
    local parts={math.floor(power*100+.5),math.floor(d.X*500+.5),math.floor(d.Y*500+.5),math.floor(rect.min.X/q+.5),math.floor(rect.min.Y/q+.5),math.floor(rect.max.X/q+.5),math.floor(rect.max.Y/q+.5)}
    for _,b in ipairs(balls) do
        table.insert(parts,b.id)
        table.insert(parts,math.floor(b.p.X/q+.5))
        table.insert(parts,math.floor(b.p.Y/q+.5))
        table.insert(parts,math.floor(b.r/q+.5))
    end
    return table.concat(parts,":")
end
local function redraw(cam)
    if not enabled then return end
    local r,d,reason,power
    bounds,reason,cue,r,targets,d,power=detect(cam)
    if not bounds then
        if reason~=lastReason and reason~="balls moving" then warn("[verko/pool v1.7] "..tostring(reason)) end
        lastReason=reason
        return
    end
    if power==nil then
        if lastReason~="power missing" then warn("[verko/pool v1.7] power percentage not detected; extended paths hidden") end
        lastReason="power missing"
        return
    end
    if lastReason~="ok" and lastReason~="balls moving" then print("[verko/pool v1.7] table and power detected | balls "..#targets) end
    lastReason="ok"
    -- Zero force means no extra prediction: keep the game's native aim guide.
    if power<=0 then cachedKey=nil;cachedPaths=nil;return end
    local key=signature(bounds,targets,d,power)
    if key~=cachedKey then
        cachedPaths=simulate(targets,bounds,d,power)
        cachedKey=key
    end
    if not cachedPaths then return end
    -- Keep at most 480 visible segments, merge nearly straight runs.
    local budget=480
    for i,path in ipairs(cachedPaths) do
        if #path>1 then
            local color=targets[i].id==0 and white or gold
            local from=path[1]
            for j=2,#path do
                local p=path[j]
                local nextPoint=path[j+1]
                local v=p-from
                local w=nextPoint and nextPoint-p
                if not w or v.Magnitude<EPS or w.Magnitude<EPS or v.Unit:Dot(w.Unit)<.999 then
                    if budget<=0 then return end
                    segment(from,p,color,2)
                    budget=budget-1
                    from=p
                end
            end
            circle(path[#path],targets[i].r*.24,color,true)
        end
    end
end
print("[verko/pool] v1.7 loaded | power-aware multi-ball physics")
scan()
local elapsed,scanTime=0,0
local render=RunService.RenderStepped:Connect(function(dt)
    elapsed=elapsed+dt;scanTime=scanTime+dt
    if scanTime>=2 then scanTime=0;scan() end
    if elapsed<1/30 then return end
    elapsed=0
    local cam=workspace.CurrentCamera
    resetDraw()
    if cam then
        local ok,err=pcall(redraw,cam)
        if not ok then
            resetDraw()
            if lastReason~="runtime error" then warn("[verko/pool v1.7] "..tostring(err));lastReason="runtime error" end
        end
    end
    finishDraw()
end)
local input=UIS.InputBegan:Connect(function(key,processed)
    if processed then return end
    if key.KeyCode==Enum.KeyCode.Insert then enabled=not enabled;lines.Visible=enabled end
    if key.KeyCode==Enum.KeyCode.End then gui:Destroy() end
end)
gui.Destroying:Connect(function() render:Disconnect();input:Disconnect() end)
