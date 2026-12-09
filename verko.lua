-- verko. / pool v1.8-beta | by aunvek & GPT-6.2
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
local bounds,cue,targets=nil,nil,{}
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
-- Estimated parameters, not extracted from the game.
local PHYS={rail=.78,railTangent=.96,ball=.94,drag=.65,maxSpeed=2.4,curve=1.15,maxTime=8,maxSteps=6000}
local function simulate(snapshot,rect,direction,power,yieldWork)
    local balls,paths,outcomes={},{},{}
    local width=rect.max.X-rect.min.X
    local drag=PHYS.drag*width
    local minR=math.huge
    for i,b in ipairs(snapshot) do
        balls[i]={id=b.id,p=b.p,r=b.r,v=Vector2.zero,active=true}
        paths[i]={b.p}
        minR=math.min(minR,b.r)
    end
    if #balls==0 or power<=0 or width<=EPS then return paths,outcomes,true end
    local speed=PHYS.maxSpeed*width*math.clamp(power,0,1)^PHYS.curve
    balls[1].v=direction.Unit*speed
    local lo,hi=rect.min,rect.max
    local mid=(lo.X+hi.X)/2
    local pockets=rect.pockets or {
        {p=lo,r=minR*2.25},{p=Vector2.new(mid,lo.Y),r=minR*2.25},
        {p=Vector2.new(hi.X,lo.Y),r=minR*2.25},{p=Vector2.new(lo.X,hi.Y),r=minR*2.25},
        {p=Vector2.new(mid,hi.Y),r=minR*2.25},{p=hi,r=minR*2.25}
    }
    local function sample(i,p,force)
        local path=paths[i]
        local last=path[#path]
        if (p-last).Magnitude<=(force and EPS or minR*1.8) then return end
        if #path>=192 then
            -- Keep the start and latest endpoint; never label a truncated point as final.
            path[#path]=p
        else table.insert(path,p) end
    end
    local function pocketHit(a,b)
        local d=b-a
        local dd=d:Dot(d)
        local earliest,hit=nil,nil
        for _,p in ipairs(pockets) do
            local rel=a-p.p
            local c=rel:Dot(rel)-p.r*p.r
            local t=nil
            if c<=0 then t=0
            elseif dd>EPS*EPS then
                local bb=rel:Dot(d)
                local disc=bb*bb-dd*c
                if bb<0 and disc>=0 then
                    local root=(-bb-math.sqrt(disc))/dd
                    if root>=0 and root<=1 then t=root end
                end
            end
            if t and (not earliest or t<earliest) then earliest,hit=t,a+d*t end
        end
        return hit
    end
    local elapsed=0
    local complete=false
    for n=1,PHYS.maxSteps do
        local maxV=0
        for _,b in ipairs(balls) do if b.active then maxV=math.max(maxV,b.v.Magnitude) end end
        if maxV<=EPS then complete=true;break end
        if elapsed>=PHYS.maxTime then break end
        local dt=math.min(1/180,minR*.22/maxV,PHYS.maxTime-elapsed)
        if dt<=0 then break end
        elapsed=elapsed+dt
        for i,b in ipairs(balls) do
            if b.active and b.v.Magnitude>EPS then
                local mag=b.v.Magnitude
                local nextSpeed=math.max(0,mag-drag*dt)
                local moveTime=math.min(dt,mag/drag)
                local proposed=b.p+b.v.Unit*((mag+nextSpeed)*.5*moveTime)
                local hit=pocketHit(b.p,proposed)
                if hit then
                    b.p=hit;b.active=false;b.v=Vector2.zero;outcomes[i]="pocket"
                    sample(i,hit,true)
                else
                    b.p=proposed
                    b.v=nextSpeed>EPS and b.v.Unit*nextSpeed or Vector2.zero
                    local x,y,vx,vy=b.p.X,b.p.Y,b.v.X,b.v.Y
                    local bounced=false
                    if x<lo.X+b.r then x=lo.X+b.r;if vx<0 then vx=-vx*PHYS.rail;vy=vy*PHYS.railTangent;bounced=true end end
                    if x>hi.X-b.r then x=hi.X-b.r;if vx>0 then vx=-vx*PHYS.rail;vy=vy*PHYS.railTangent;bounced=true end end
                    if y<lo.Y+b.r then y=lo.Y+b.r;if vy<0 then vy=-vy*PHYS.rail;vx=vx*PHYS.railTangent;bounced=true end end
                    if y>hi.Y-b.r then y=hi.Y-b.r;if vy>0 then vy=-vy*PHYS.rail;vx=vx*PHYS.railTangent;bounced=true end end
                    b.p=Vector2.new(x,y);b.v=Vector2.new(vx,vy)
                    if bounced or nextSpeed<=EPS then sample(i,b.p,true) end
                end
            end
        end
        -- Iterative contact resolution handles crowded racks and chained impacts.
        for pass=1,4 do
            local changed=false
            for i=1,#balls-1 do
                local a=balls[i]
                if a.active then
                    for j=i+1,#balls do
                        local b=balls[j]
                        if b.active then
                            local delta=b.p-a.p
                            local reach=a.r+b.r
                            local squared=delta:Dot(delta)
                            if squared<reach*reach then
                                local dist=math.sqrt(squared)
                                local normal=dist>EPS and delta/dist or Vector2.new(1,0)
                                local relative=(b.v-a.v):Dot(normal)
                                if relative<0 or (a.v.Magnitude>EPS or b.v.Magnitude>EPS) then
                                    local correction=math.max(0,reach-dist-EPS*.1)*.5
                                    a.p=a.p-normal*correction;b.p=b.p+normal*correction
                                    if relative<0 then
                                        sample(i,a.p,true);sample(j,b.p,true)
                                        local impulse=-(1+PHYS.ball)*relative*.5
                                        a.v=a.v-normal*impulse;b.v=b.v+normal*impulse
                                    end
                                    changed=true
                                end
                            end
                        end
                    end
                end
            end
            if not changed then break end
        end
        if n%8==0 then
            for i,b in ipairs(balls) do if b.active then sample(i,b.p,false) end end
        end
        if yieldWork and n%12==0 then yieldWork() end
    end
    for i,b in ipairs(balls) do
        sample(i,b.p,true)
        if not outcomes[i] then outcomes[i]=b.v.Magnitude<=EPS and "rest" or "partial" end
    end
    return paths,outcomes,complete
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
local candidates={balls={},tables={},sticks={},power={},pockets={},guides={}}
local function scan()
    local nextSet={balls={},tables={},sticks={},power={},pockets={},guides={}}
    for _,root in ipairs({workspace,pg}) do
        for _,o in ipairs(root:GetDescendants()) do
            if (o:IsA("BasePart") or o:IsA("Model") or o:IsA("GuiObject")) and not o:IsDescendantOf(gui) then
                local id=ballId(o)
                if id~=nil then table.insert(nextSet.balls,{o=o,id=id,root=root}) end
                if tableName(o) then table.insert(nextSet.tables,{o=o,root=root}) end
                if stickName(o) then table.insert(nextSet.sticks,{o=o,root=root}) end
                if root==workspace and o:IsA("BasePart") and norm(o.Name):match("^pocket%d+$") then table.insert(nextSet.pockets,o) end
                if root==pg and (o:IsA("TextLabel") or o:IsA("TextButton")) then table.insert(nextSet.power,o) end
                if root==pg and (o:IsA("Frame") or o:IsA("ImageLabel")) then
                    local ancestor=o.Parent
                    while ancestor and ancestor~=pg do
                        if ancestor.Name=="AimOverlay" then table.insert(nextSet.guides,o);break end
                        ancestor=ancestor.Parent
                    end
                end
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
local function screenToTable(cam,screen,p)
    local ray=cam:ViewportPointToRay(screen.X,screen.Y)
    if math.abs(ray.Direction.Y)<.00001 then return nil end
    local t=(p.origin.Y-ray.Origin.Y)/ray.Direction.Y
    if t<=0 then return nil end
    return toLocal(ray.Origin+ray.Direction*t,p)
end
local function mouseDirection(cam,world,p)
    local point=screenToTable(cam,UIS:GetMouseLocation(),p)
    if not point then return nil end
    local delta=point-toLocal(world,p)
    if delta.Magnitude<EPS then return nil end
    return delta.Unit
end
-- Only accept visible elongated native guide elements anchored near Ball0.
-- Native guide layout is not confirmed; reject conflicting candidates.
local function guideDirection(cam,ball,p,r)
    local center=project(cam,ball.Position)
    local edge=project(cam,ball.Position+cam.CFrame.RightVector*r)
    if not center or not edge then return nil end
    local px=(edge-center).Magnitude
    if px<1 then return nil end
    local winner,best,ambiguous=nil,math.huge,false
    for _,o in ipairs(candidates.guides) do
        if o.Parent and visibleGui(o) and (o:IsA("Frame") and o.BackgroundTransparency<.95 or o:IsA("ImageLabel") and o.ImageTransparency<.95) then
            local size=o.AbsoluteSize
            local long,short=math.max(size.X,size.Y),math.min(size.X,size.Y)
            if short>=.5 and long>=px*3 and short<=px*.65 and long/short>=8 then
                local angle=math.rad(o.AbsoluteRotation+(size.Y>size.X and 90 or 0))
                local axis=Vector2.new(math.cos(angle),math.sin(angle))
                local mid=o.AbsolutePosition+size/2
                local a,b=mid-axis*long/2,mid+axis*long/2
                local da,db=(a-center).Magnitude,(b-center).Magnitude
                local near,far=math.min(da,db),da<db and b or a
                if near<=px*1.8 then
                    local point=screenToTable(cam,far,p)
                    local delta=point and point-toLocal(ball.Position,p)
                    if delta and delta.Magnitude>r*2 then
                        local dir=delta.Unit
                        if winner and winner:Dot(dir)<.97 then ambiguous=true end
                        if near<best then winner,best=dir,near end
                    end
                end
            end
        end
    end
    return not ambiguous and winner or nil
end
-- Use the displayed percentage rather than treating mouse drag as power.
local powerLabel=nil
local function parsePower(o)
    if not o or not o.Parent or not visibleGui(o) then return nil end
    local text=o.Text:gsub("<[^>]+>",""):gsub(",",".")
    local percent=tonumber(text:match("^%s*(%d+%.?%d*)%s*%%%s*$"))
    if percent and percent>=0 and percent<=100 then return percent/100 end
end
local function readPower(cam)
    local cached=parsePower(powerLabel)
    if cached~=nil then return cached end
    local best,score=nil,-math.huge
    for _,o in ipairs(candidates.power) do
        if o.Parent and visibleGui(o) then
            local percent=parsePower(o)
            if percent~=nil then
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
                    if rank>score then best,score=percent,rank;powerLabel=o end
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
    -- Only use actual pocket geometry when all six plausible, unique centers are available.
    local measured={}
    for _,o in ipairs(candidates.pockets) do
        if o.Parent and math.abs(o.Position.Y-ball.Position.Y)<r*5 then
            local p=toLocal(o.Position,chosen)
            local nearEdge=math.min(math.abs(math.abs(p.X)-half.X),math.abs(math.abs(p.Y)-half.Y))<r*3
            if nearEdge and math.abs(p.X)<=half.X+r*3 and math.abs(p.Y)<=half.Y+r*3 then
                local duplicate=false
                for _,v in ipairs(measured) do if (v.p-p).Magnitude<r*2 then duplicate=true;break end end
                if not duplicate then table.insert(measured,{p=p,r=math.clamp(math.min(o.Size.X,o.Size.Z)/2,r*1.1,r*3)}) end
            end
        end
    end
    if #measured==6 then
        table.sort(measured,function(a,b) return a.p.Y==b.p.Y and a.p.X<b.p.X or a.p.Y<b.p.Y end)
        rect.pockets=measured
    end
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
    local direction,nearest=guideDirection(cam,ball,chosen,r),math.huge
    local fromGuide=direction~=nil
    for _,t in ipairs(candidates.sticks) do
        local o=t.o
        if not fromGuide and o.Parent and o:IsDescendantOf(workspace) and o:IsA("BasePart") and o.Transparency<.99 then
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
local cachedKey,cachedPaths,cachedOutcomes=nil,nil,nil
local job,jobKey=nil,nil
local function clearPrediction()
    cachedKey,cachedPaths,cachedOutcomes=nil,nil,nil
    job,jobKey=nil,nil
end
local function signature(rect,balls,d,power)
    local r=balls[1].r
    local q=math.max(EPS,r*.025)
    local parts={math.floor(power*200+.5),math.floor(d.X*700+.5),math.floor(d.Y*700+.5),math.floor(rect.min.X/q+.5),math.floor(rect.min.Y/q+.5),math.floor(rect.max.X/q+.5),math.floor(rect.max.Y/q+.5)}
    for _,b in ipairs(balls) do
        table.insert(parts,b.id);table.insert(parts,math.floor(b.p.X/q+.5));table.insert(parts,math.floor(b.p.Y/q+.5));table.insert(parts,math.floor(b.r/q+.5))
    end
    for _,p in ipairs(rect.pockets or {}) do
        table.insert(parts,math.floor(p.p.X/q+.5));table.insert(parts,math.floor(p.p.Y/q+.5));table.insert(parts,math.floor(p.r/q+.5))
    end
    return table.concat(parts,":")
end
local function redraw(cam)
    if not enabled then clearPrediction();return end
    local r,d,reason,power
    bounds,reason,cue,r,targets,d,power=detect(cam)
    if not bounds then
        clearPrediction()
        if reason~=lastReason and reason~="balls moving" then warn("[verko/pool v1.8] "..tostring(reason)) end
        lastReason=reason
        return
    end
    if power==nil then
        clearPrediction()
        if lastReason~="power missing" then warn("[verko/pool v1.8] power percentage not detected; extended paths hidden") end
        lastReason="power missing"
        return
    end
    if lastReason~="ok" and lastReason~="balls moving" then print("[verko/pool v1.8] table and power detected | balls "..#targets.." | pockets "..(bounds.pockets and "detected" or "estimated")) end
    lastReason="ok"
    if power<=0 then clearPrediction();return end
    local key=signature(bounds,targets,d,power)
    if key~=cachedKey then
        if jobKey~=key then
            -- Snapshot captured by this coroutine; discard stale jobs on input changes.
            local snapshot,rect,dir,p=targets,bounds,d,power
            job=coroutine.create(function() return simulate(snapshot,rect,dir,p,coroutine.yield) end)
            jobKey=key
            cachedKey,cachedPaths,cachedOutcomes=nil,nil,nil
        end
        local deadline=os.clock()+.0025
        repeat
            local ok,paths,outcomes=coroutine.resume(job)
            if not ok then clearPrediction();error(paths) end
            if coroutine.status(job)=="dead" then
                cachedPaths,cachedOutcomes,cachedKey=paths,outcomes,key
                job,jobKey=nil,nil
                break
            end
        until os.clock()>=deadline
    end
    if not cachedPaths or cachedKey~=key then return end
    local budget=320
    for i,path in ipairs(cachedPaths) do
        if #path>1 then
            local color=targets[i].id==0 and white or gold
            local from=path[1]
            for j=2,#path do
                local p=path[j]
                local nextPoint=path[j+1]
                local v=p-from
                local w=nextPoint and nextPoint-p
                if not w or v.Magnitude<EPS or w.Magnitude<EPS or v.Unit:Dot(w.Unit)<.9995 then
                    if budget<=0 then return end
                    segment(from,p,color,targets[i].id==0 and 2 or 1.5)
                    budget=budget-1
                    from=p
                end
            end
            local outcome=cachedOutcomes and cachedOutcomes[i]
            if outcome=="pocket" then circle(path[#path],targets[i].r*.45,cyan,false)
            elseif outcome=="rest" then circle(path[#path],targets[i].r*.24,color,true) end
        end
    end
end
print("[verko/pool] v1.8 loaded | bounded multi-ball solver")
scan()
local elapsed,scanTime=0,0
local render=RunService.RenderStepped:Connect(function(dt)
    elapsed=elapsed+dt;scanTime=scanTime+dt
    if scanTime>=2 then scanTime=0;local ok,err=pcall(scan);if not ok then warn("[verko/pool] scan: "..tostring(err)) end end
    if elapsed<1/60 then return end
    elapsed=0
    local cam=workspace.CurrentCamera
    resetDraw()
    if cam then
        local ok,err=pcall(redraw,cam)
        if not ok then
            resetDraw()
            if lastReason~="runtime error" then warn("[verko/pool v1.8] "..tostring(err));lastReason="runtime error" end
        end
    end
    finishDraw()
end)
local input=UIS.InputBegan:Connect(function(key,processed)
    if processed then return end
    if key.KeyCode==Enum.KeyCode.Insert then enabled=not enabled;lines.Visible=enabled;clearPrediction() end
    if key.KeyCode==Enum.KeyCode.End then gui:Destroy() end
end)
gui.Destroying:Connect(function() render:Disconnect();input:Disconnect() end)
