-- verko. / pool v1.5-beta | by aunvek & GPT-6.2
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
local function segment(a,b,color,thickness)
    local d=b-a
    if d.Magnitude<.01 then return end
    local mid=(a+b)/2
    ui("Frame",lines,{AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromOffset(mid.X,mid.Y),Size=UDim2.fromOffset(d.Magnitude,thickness or 2),Rotation=math.deg(math.atan2(d.Y,d.X)),BackgroundColor3=color,BackgroundTransparency=.12,BorderSizePixel=0,Active=false,ZIndex=2})
end
local function circle(p,r,color,filled)
    local f=ui("Frame",lines,{AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromOffset(p.X,p.Y),Size=UDim2.fromOffset(r*2,r*2),BackgroundColor3=color,BackgroundTransparency=filled and .12 or 1,BorderSizePixel=0,Active=false,ZIndex=2})
    ui("UICorner",f,{CornerRadius=UDim.new(1,0)})
    if not filled then ui("UIStroke",f,{Color=color,Thickness=1.5}) end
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
        if pocketNear(q,r) then circle(q,4,gold,true);return nil end
        circle(q,3,color,true)
        d=Vector2.new(flipX and -d.X or d.X,flipY and -d.Y or d.Y)
        p=q+d*.02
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
local function detect(cam)
    -- Use the exact observed schema, without requiring the same generic root
    -- classification or every ball to be inside the projected mesh box.
    local groups={}
    local count=0
    for _,item in ipairs(candidates.balls) do
        local o=item.o
        if o.Parent and o.Parent.Name=="Balls" and o:IsA("BasePart") and o.Name:match("^Ball%d+$") then
            local p,visible=project(cam,o.Position)
            if p and visible then
                local g=groups[o.Parent]
                if not g then g={};groups[o.Parent]=g end
                g[item.id]=o
                count=count+1
            end
        end
    end
    local best,bestCount=nil,0
    for _,g in pairs(groups) do
        if g[0] then
            local n=0
            for _ in pairs(g) do n=n+1 end
            if n>bestCount then best,bestCount=g,n end
        end
    end
    if not best then return nil,"Ball0 missing | visible balls "..count end
    local c=project(cam,best[0].Position)
    local r=sphereRadius(best[0],cam)
    if not r or r<2 or r>cam.ViewportSize.X*.05 then
        local _,a,b=screenObject(best[0],cam)
        if a and b then r=math.min((b-a).X,(b-a).Y)/2 end
    end
    if not r or r<2 then return nil,"Ball0 radius unavailable" end
    local rect,score=nil,math.huge
    local tableCount=0
    for _,t in ipairs(candidates.tables) do
        local o=t.o
        if o.Parent and o.Parent.Name=="TableModel" and o:IsA("BasePart") and o.Name:match("^PoolTable_%d+$") then
            tableCount=tableCount+1
            local _,a,b=screenObject(o,cam)
            if a and b then
                local size=b-a
                if size.X>size.Y and size.X>r*10 and size.Y>r*5 and c.X>=a.X-r and c.X<=b.X+r and c.Y>=a.Y-r and c.Y<=b.Y+r then
                    local rank=size.X*size.Y
                    if rank<score then
                        local inset=Vector2.new(size.X*.047,size.Y*.085)
                        rect={min=a+inset,max=b-inset}
                        score=rank
                    end
                end
            end
        end
    end
    if not rect then return nil,"PoolTable mesh not projected near Ball0 | meshes "..tableCount end
    local found={}
    for id,o in pairs(best) do
        if id~=0 then
            local p=project(cam,o.Position)
            if p and p.X>=rect.min.X-r and p.X<=rect.max.X+r and p.Y>=rect.min.Y-r and p.Y<=rect.max.Y+r then table.insert(found,p) end
        end
    end
    local direction,nearest=nil,math.huge
    for _,t in ipairs(candidates.sticks) do
        if t.o.Parent and t.o:IsDescendantOf(workspace) then
            local p=screenObject(t.o,cam)
            if p then
                local delta=c-p
                local distance=delta.Magnitude
                if distance>r*1.5 and distance<r*35 and distance<nearest then
                    direction=delta.Unit;nearest=distance
                end
            end
        end
    end
    if not direction then
        local delta=UIS:GetMouseLocation()-c
        direction=delta.Magnitude>1 and delta.Unit or Vector2.new(1,0)
    end
    return rect,nil,c,r,found,direction
end
local function redraw(cam)
    lines:ClearAllChildren()
    if not enabled then return end
    local r,d,reason
    bounds,reason,cue,r,targets,d=detect(cam)
    if not bounds then
        if reason~=lastReason then warn("[verko/pool v1.5] "..tostring(reason));lastReason=reason end
        warned=true
        return
    end
    if warned or lastReason=="" then print("[verko/pool v1.5] table detected | targets "..#targets) end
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
            if tangent.Magnitude>.03 then trace(contact+tangent.Unit*.03,tangent.Unit,cyan,r,i,2) end
        end
    end
end
print("[verko/pool] v1.5 loaded")
scan()
local elapsed,scanTime=0,0
local render=RunService.RenderStepped:Connect(function(dt)
    elapsed=elapsed+dt;scanTime=scanTime+dt
    if scanTime>=2 then scanTime=0;scan() end
    if elapsed<1/30 then return end
    elapsed=0
    local cam=workspace.CurrentCamera
    if cam then redraw(cam) else lines:ClearAllChildren() end
end)
local input=UIS.InputBegan:Connect(function(key,processed)
    if processed then return end
    if key.KeyCode==Enum.KeyCode.Insert then enabled=not enabled;lines.Visible=enabled end
    if key.KeyCode==Enum.KeyCode.End then gui:Destroy() end
end)
gui.Destroying:Connect(function() render:Disconnect();input:Disconnect() end)
