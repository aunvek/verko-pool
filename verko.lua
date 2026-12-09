-- verko. / pool v1.6-beta | by aunvek & GPT-6.2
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
-- Calibrate the rectangle at the inner edge of the cushions; offset by ball radius.
local function rail(p,d,r)
    local low=bounds.min+Vector2.new(r,r)
    local high=bounds.max-Vector2.new(r,r)
    local tx,ty=math.huge,math.huge
    if d.X>EPS then tx=(high.X-p.X)/d.X elseif d.X< -EPS then tx=(low.X-p.X)/d.X end
    if d.Y>EPS then ty=(high.Y-p.Y)/d.Y elseif d.Y< -EPS then ty=(low.Y-p.Y)/d.Y end
    local t=math.min(tx,ty)
    if t< -EPS or t==math.huge then return nil end
    return math.max(0,t),math.abs(tx-t)<EPS,math.abs(ty-t)<EPS
end
local function ballHit(p,d,skip,r)
    local best,index=nil,nil
    for i,c in ipairs(targets) do
        if i~=skip then
            local offset=c-p
            local projection=offset:Dot(d)
            local discriminant=4*r*r-(offset:Dot(offset)-projection*projection)
            if projection>0 and discriminant>=0 then
                local t=projection-math.sqrt(discriminant)
                if t>=-EPS and (not best or t<best) then best=math.max(0,t);index=i end
            end
        end
    end
    return best,index
end
local function pocketNear(p,r)
    local a,b=bounds.min,bounds.max
    local mid=(a.X+b.X)/2
    for _,c in ipairs({a,Vector2.new(mid,a.Y),Vector2.new(b.X,a.Y),Vector2.new(a.X,b.Y),Vector2.new(mid,b.Y),b}) do
        if (p-c).Magnitude<r*2.7 then return true end
    end
    return false
end
local function trace(p,d,color,r,skip,maxBounces)
    for _=0,maxBounces do
        local t,flipX,flipY=rail(p,d,r)
        if not t then return nil end
        local hit,i=ballHit(p,d,skip,r)
        if hit and hit<=t then
            local q=p+d*hit
            segment(p,q,color,2)
            circle(q,r,color,false)
            return q,i,d
        end
        local q=p+d*t
        segment(p,q,color,2)
        if pocketNear(q,r) then circle(q,r*.35,gold,true);return nil end
        circle(q,r*.25,color,true)
        d=Vector2.new(flipX and -d.X or d.X,flipY and -d.Y or d.Y)
        p=q+d*math.max(EPS,r*.002)
    end
    return nil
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
local candidates={balls={},tables={},sticks={}}
local function scan()
    local nextSet={balls={},tables={},sticks={}}
    for _,root in ipairs({workspace,pg}) do
        for _,o in ipairs(root:GetDescendants()) do
            if (o:IsA("BasePart") or o:IsA("Model") or o:IsA("GuiObject")) and not o:IsDescendantOf(gui) then
                local id=ballId(o)
                if id~=nil then table.insert(nextSet.balls,{o=o,id=id,root=root}) end
                if tableName(o) then table.insert(nextSet.tables,{o=o,root=root}) end
                if stickName(o) then table.insert(nextSet.sticks,{o=o,root=root}) end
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
    local found={}
    local nextPositions={}
    local now=os.clock()
    for id,o in pairs(best) do
        local p=toLocal(o.Position,chosen)
        if math.abs(p.X)<=half.X+r and math.abs(p.Y)<=half.Y+r and math.abs(o.Position.Y-ball.Position.Y)<r*2 then
            nextPositions[o]=o.Position
            if previous[o] and (previous[o]-o.Position).Magnitude>r*.045 then motionUntil=now+.18 end
            if id~=0 then table.insert(found,p) end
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
    return rect,nil,c,r,found,direction
end
local function redraw(cam)
    if not enabled then return end
    local r,d,reason
    bounds,reason,cue,r,targets,d=detect(cam)
    if not bounds then
        if reason~=lastReason and reason~="balls moving" then warn("[verko/pool v1.6] "..tostring(reason)) end
        lastReason=reason
        warned=true
        return
    end
    if lastReason~="ok" and lastReason~="balls moving" then print("[verko/pool v1.6] table detected | targets "..#targets) end
    lastReason="ok"
    warned=false
    local low=bounds.min+Vector2.new(r,r)
    local high=bounds.max-Vector2.new(r,r)
    local start=Vector2.new(math.clamp(cue.X,low.X,high.X),math.clamp(cue.Y,low.Y,high.Y))
    local contact,i,incoming=trace(start,d,white,r,nil,3)
    if contact and i then
        local delta=targets[i]-contact
        if delta.Magnitude>EPS then
            local n=delta.Unit
            trace(targets[i],n,gold,r,i,2)
            local tangent=incoming-n*incoming:Dot(n)
            if tangent.Magnitude>.03 then trace(contact+tangent.Unit*math.max(EPS,r*.002),tangent.Unit,cyan,r,i,2) end
        end
    end
end
print("[verko/pool] v1.6 loaded | world-space geometry")
scan()
local elapsed,scanTime=0,0
local render=RunService.RenderStepped:Connect(function(dt)
    elapsed=elapsed+dt;scanTime=scanTime+dt
    if scanTime>=2 then scanTime=0;scan() end
    if elapsed<1/60 then return end
    elapsed=0
    local cam=workspace.CurrentCamera
    resetDraw()
    if cam then
        local ok,err=pcall(redraw,cam)
        if not ok then
            resetDraw()
            if lastReason~="runtime error" then warn("[verko/pool v1.6] "..tostring(err));lastReason="runtime error" end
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
