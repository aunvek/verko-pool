-- verko. / pool v1.2-beta | by aunvek & GPT-6.2
-- Manually calibrated, screen-space trajectory overlay. No live game internals.
if game.PlaceId ~= 116921506811323 and game.GameId ~= 10526463655 then
    warn("[verko/pool] unsupported experience")
    return
end
local Players=game:GetService("Players")
local UIS=game:GetService("UserInputService")
local RunService=game:GetService("RunService")
local player=Players.LocalPlayer
if not player then return end
local pg=player:WaitForChild("PlayerGui")
local old=pg:FindFirstChild("VerkoPoolOverlay")
if old then old:Destroy() end
local practice=pg:FindFirstChild("VerkoPoolPractice")
if practice then practice:Destroy() end
local function ui(class,parent,props)
    local item=Instance.new(class)
    for k,v in pairs(props or {}) do item[k]=v end
    item.Parent=parent
    return item
end
local white=Color3.fromRGB(247,242,227)
local red=Color3.fromRGB(149,35,46)
local gold=Color3.fromRGB(255,207,92)
local cyan=Color3.fromRGB(107,230,255)
local muted=Color3.fromRGB(169,160,158)
local gui=ui("ScreenGui",pg,{Name="VerkoPoolOverlay",IgnoreGuiInset=true,ResetOnSpawn=false,DisplayOrder=80,ZIndexBehavior=Enum.ZIndexBehavior.Global})
local canvas=ui("Frame",gui,{Size=UDim2.fromScale(1,1),BackgroundTransparency=1,Active=false,ZIndex=1})
local lines=ui("Frame",canvas,{Size=UDim2.fromScale(1,1),BackgroundTransparency=1,Active=false,ZIndex=2})
local capture=ui("Frame",gui,{Size=UDim2.fromScale(1,1),BackgroundTransparency=1,Active=true,Visible=false,ZIndex=3})
local panel=ui("Frame",gui,{Position=UDim2.new(0,12,1,-12),AnchorPoint=Vector2.new(0,1),Size=UDim2.fromOffset(244,238),BackgroundColor3=Color3.fromRGB(12,12,13),BorderSizePixel=0,Active=true,ZIndex=5})
local function label(text,x,y,w,h,size,color)
    return ui("TextLabel",panel,{Position=UDim2.fromOffset(x,y),Size=UDim2.fromOffset(w,h),Text=text,TextSize=size,TextColor3=color or white,Font=Enum.Font.Code,BackgroundTransparency=1,TextXAlignment=Enum.TextXAlignment.Left,ZIndex=6})
end
local header=label("verko.",10,5,180,30,24)
header.Active=true
label("pool / v1.2b",10,36,220,14,11,muted)
ui("Frame",panel,{Position=UDim2.fromOffset(10,55),Size=UDim2.fromOffset(224,2),BackgroundColor3=red,BorderSizePixel=0,ZIndex=6})
local status=label("Calibre a mesa para começar",10,61,224,34,11,muted)
status.TextWrapped=true
local function button(text,x,y,w,h,callback)
    local b=ui("TextButton",panel,{Position=UDim2.fromOffset(x,y),Size=UDim2.fromOffset(w,h),Text=text,TextSize=12,Font=Enum.Font.Code,TextColor3=white,BackgroundColor3=Color3.fromRGB(32,32,34),BorderSizePixel=0,ZIndex=6})
    b.Activated:Connect(callback)
    return b
end
local bounds,cue,aim,first=nil,nil,nil,nil
local targets={}
local radiusScale=.0125
local mode="idle"
local live=false
local dirty=true
local lastCursor=nil
local function setMode(m,msg)
    mode=m
    live=false
    capture.Visible=m~="idle"
    status.Text=msg
    dirty=true
end
local function radius()
    return bounds and (bounds.max.X-bounds.min.X)*radiusScale or 10
end
local function inside(p)
    return bounds and p.X>=bounds.min.X and p.X<=bounds.max.X and p.Y>=bounds.min.Y and p.Y<=bounds.max.Y
end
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
local function redraw()
    lines:ClearAllChildren()
    if not bounds then return end
    local r=radius()
    if r<=0 then return end
    if mode~="idle" then
        local a,b=bounds.min,bounds.max
        segment(a,Vector2.new(b.X,a.Y),muted,1)
        segment(Vector2.new(b.X,a.Y),b,muted,1)
        segment(b,Vector2.new(a.X,b.Y),muted,1)
        segment(Vector2.new(a.X,b.Y),a,muted,1)
    end
    for _,p in ipairs(targets) do circle(p,r,gold,false) end
    if not cue then return end
    circle(cue,r,white,false)
    if not aim or (aim-cue).Magnitude<1 then return end
    local low=bounds.min+Vector2.new(r,r)
    local high=bounds.max-Vector2.new(r,r)
    local start=Vector2.new(math.clamp(cue.X,low.X,high.X),math.clamp(cue.Y,low.Y,high.Y))
    local d=(aim-cue).Unit
    local contact,i,incoming=trace(start,d,white,r,nil,3)
    if contact and i then
        local offset=targets[i]-contact
        if offset.Magnitude>EPS then
            local n=offset.Unit
            -- Equal masses, idealized elastic collision, no spin.
            trace(targets[i],n,gold,r,i,2)
            local tangent=incoming-n*incoming:Dot(n)
            if tangent.Magnitude>.03 then trace(contact+tangent.Unit*.03,tangent.Unit,cyan,r,i,2) end
        end
    end
end
button("Calibrar",10,100,108,26,function()
    bounds,cue,aim,first=nil,nil,nil,nil
    table.clear(targets)
    setMode("corner1","Toque no canto interno superior esquerdo")
end)
button("Branca",124,100,110,26,function()
    if not bounds then status.Text="Calibre primeiro";return end
    setMode("cue","Toque no centro da bola branca")
end)
button("Adicionar bolas",10,132,108,26,function()
    if not bounds then status.Text="Calibre primeiro";return end
    setMode("targets","Marque os centros; clique Concluir")
end)
button("Concluir",124,132,110,26,function() setMode("idle","Marcação concluída") end)
button("Limpar bolas",10,164,108,26,function()
    table.clear(targets);setMode("idle","Bolas-alvo removidas")
end)
button("Fixar mira",124,164,110,26,function()
    if not cue then status.Text="Marque a branca primeiro";return end
    setMode("aim","Toque na direção da tacada")
end)
button("Mira mouse",10,196,108,26,function()
    if not cue then status.Text="Marque a branca primeiro";return end
    if live then setMode("idle","Mira congelada") else
        setMode("idle","Mira acompanha o mouse");live=true;lastCursor=nil
    end
end)
button("Fechar",124,196,110,26,function() gui:Destroy() end)
local function mark(p)
    if mode=="corner1" then first=p;setMode("corner2","Toque no canto interno inferior direito")
    elseif mode=="corner2" then
        if p.X-first.X<100 or p.Y-first.Y<70 then status.Text="Canto inválido; tente novamente";return end
        bounds={min=first,max=p};setMode("cue","Toque no centro da bola branca")
    elseif mode=="cue" then
        if not inside(p) then return end
        cue=p;aim=nil;setMode("idle","Branca marcada; adicione bolas")
    elseif mode=="targets" then
        if not inside(p) then return end
        local r=radius()
        if cue and (p-cue).Magnitude<r*1.6 then return end
        for i,c in ipairs(targets) do
            if (p-c).Magnitude<r then table.remove(targets,i);dirty=true;return end
        end
        if #targets<15 then table.insert(targets,p);dirty=true end
        status.Text=tostring(#targets).." bolas marcadas; Concluir"
    elseif mode=="aim" then
        if (p-cue).Magnitude>1 then aim=p;setMode("idle","Trajetória fixada") end
    end
end
capture.InputBegan:Connect(function(input)
    if input.UserInputType==Enum.UserInputType.MouseButton1 or input.UserInputType==Enum.UserInputType.Touch then
        mark(Vector2.new(input.Position.X,input.Position.Y))
    end
end)
local connections={}
local dragStart,dragPosition,dragInput
header.InputBegan:Connect(function(input)
    if input.UserInputType==Enum.UserInputType.MouseButton1 or input.UserInputType==Enum.UserInputType.Touch then
        dragInput=input
        dragStart=Vector2.new(input.Position.X,input.Position.Y)
        dragPosition=panel.AbsolutePosition
    end
end)
connections[3]=UIS.InputChanged:Connect(function(input)
    if not dragInput then return end
    if input.UserInputType==Enum.UserInputType.MouseMovement or input==dragInput then
        local delta=Vector2.new(input.Position.X,input.Position.Y)-dragStart
        local pos=dragPosition+delta
        local size=canvas.AbsoluteSize
        panel.AnchorPoint=Vector2.zero
        panel.Position=UDim2.fromOffset(math.clamp(pos.X,0,math.max(0,size.X-panel.AbsoluteSize.X)),math.clamp(pos.Y,0,math.max(0,size.Y-panel.AbsoluteSize.Y)))
    end
end)
connections[4]=UIS.InputEnded:Connect(function(input)
    if input==dragInput then dragInput=nil end
end)
local lastSize=canvas.AbsoluteSize
connections[1]=RunService.RenderStepped:Connect(function()
    local size=canvas.AbsoluteSize
    if size~=lastSize then
        lastSize=size
        if bounds then
            bounds,cue,aim=nil,nil,nil
            table.clear(targets)
            setMode("idle","Tela mudou; calibre novamente")
        end
    end
    if live and cue then
        local p=UIS:GetMouseLocation()
        if not lastCursor or (p-lastCursor).Magnitude>1.5 then aim=p;lastCursor=p;dirty=true end
    end
    if dirty then dirty=false;redraw() end
end)
connections[2]=UIS.InputBegan:Connect(function(input,processed)
    if processed then return end
    if input.KeyCode==Enum.KeyCode.Insert then
        panel.Visible=not panel.Visible
        if not panel.Visible and mode~="idle" then setMode("idle","Marcação cancelada") end
    elseif input.KeyCode==Enum.KeyCode.Escape and mode~="idle" then setMode("idle","Marcação cancelada") end
end)
gui.Destroying:Connect(function()
    for _,c in ipairs(connections) do c:Disconnect() end
end)
