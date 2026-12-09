-- verko. / pool v1.1-beta | by aunvek & GPT-6.2
-- Native Roblox LocalScript: self-contained practice table, no live game state.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local player = Players.LocalPlayer
if not player then return end
local pg = player:WaitForChild("PlayerGui")
local old = pg:FindFirstChild("VerkoPoolPractice")
if old then old:Destroy() end

local W,H,R,P,DT = 900,450,10,21,1/240
local pockets = {Vector2.new(0,0),Vector2.new(W/2,0),Vector2.new(W,0),Vector2.new(0,H),Vector2.new(W/2,H),Vector2.new(W,H)}
local function ball(id,x,y)
    return {id=id,p=Vector2.new(x,y),v=Vector2.zero,active=true}
end
local function setup(mode)
    local b = {ball(0,220,225)}
    if mode == 2 then
        table.insert(b,ball(1,570,180))
        table.insert(b,ball(8,700,320))
    elseif mode == 3 then
        table.insert(b,ball(1,650,155))
        table.insert(b,ball(8,730,320))
    else
        local ids = {1,9,2,10,8,3,4,11,12,5,13,6,14,7,15}
        local k=1
        for row=0,4 do
            for i=0,row do
                table.insert(b,ball(ids[k],650+row*20.3*math.sqrt(3)/2,225+(i-row/2)*20.3))
                k=k+1
            end
        end
    end
    return b
end
local function moving(b)
    for _,a in ipairs(b) do if a.active and a.v.Magnitude>0 then return true end end
    return false
end
local function shoot(b,angle,power)
    local cue=b[1]
    if not cue.active or moving(b) or power<=0 then return false end
    cue.v=Vector2.new(math.cos(angle),math.sin(angle))*math.clamp(power,0,100)*12
    return true
end
local function step(b)
    for _,a in ipairs(b) do
        if a.active then
            a.p=a.p+a.v*DT
            for _,p in ipairs(pockets) do
                if (a.p-p).Magnitude<P then a.active=false;a.v=Vector2.zero;break end
            end
            if a.active then
                local x,y,vx,vy=a.p.X,a.p.Y,a.v.X,a.v.Y
                if x<R then x=R;if vx<0 then vx=-vx*.82 end end
                if x>W-R then x=W-R;if vx>0 then vx=-vx*.82 end end
                if y<R then y=R;if vy<0 then vy=-vy*.82 end end
                if y>H-R then y=H-R;if vy>0 then vy=-vy*.82 end end
                a.p=Vector2.new(x,y);a.v=Vector2.new(vx,vy)
            end
        end
    end
    for pass=1,2 do
        for i=1,#b-1 do
            for j=i+1,#b do
                local a,c=b[i],b[j]
                if a.active and c.active then
                    local delta=c.p-a.p
                    local d=delta.Magnitude
                    if d<2*R then
                        local n=d>1e-8 and delta/d or Vector2.new(1,0)
                        local overlap=(2*R-d)/2+.001
                        a.p=a.p-n*overlap;c.p=c.p+n*overlap
                        local rel=(c.v-a.v):Dot(n)
                        if rel<0 then
                            local impulse=-1.96*rel/2
                            a.v=a.v-impulse*n;c.v=c.v+impulse*n
                        end
                    end
                end
            end
        end
    end
    for _,a in ipairs(b) do
        if a.active then
            local speed=a.v.Magnitude
            local nextSpeed=math.max(0,speed-180*DT)
            a.v=nextSpeed<1 and Vector2.zero or a.v*(nextSpeed/speed)
        end
    end
end
local function predict(b,angle,power)
    local copy,paths={},{}
    for i,a in ipairs(b) do
        copy[i]=table.clone(a)
        if a.active then paths[i]={a.p} end
    end
    if not shoot(copy,angle,power) then return paths end
    for n=1,1920 do
        if not moving(copy) then break end
        step(copy)
        if n%16==0 or not moving(copy) then
            for i,path in pairs(paths) do
                local p=copy[i].p
                if (p-path[#path]).Magnitude>3 then table.insert(path,p) end
            end
        end
    end
    return paths
end
local function ui(class,parent,props)
    local o=Instance.new(class)
    for k,v in pairs(props or {}) do o[k]=v end
    o.Parent=parent
    return o
end
local bg=Color3.fromRGB(12,12,13)
local red=Color3.fromRGB(149,35,46)
local ink=Color3.fromRGB(232,225,217)
local muted=Color3.fromRGB(163,155,153)
local gui=ui("ScreenGui",pg,{Name="VerkoPoolPractice",ResetOnSpawn=false,DisplayOrder=40,ZIndexBehavior=Enum.ZIndexBehavior.Sibling})
local panel=ui("Frame",gui,{AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),Size=UDim2.fromScale(.92,.9),BackgroundColor3=bg,BorderSizePixel=0})
ui("UISizeConstraint",panel,{MaxSize=Vector2.new(960,680)})
local function label(parent,txt,pos,size,sz,color)
    return ui("TextLabel",parent,{Text=txt,Position=pos,Size=size,TextSize=sz or 14,Font=Enum.Font.Code,TextColor3=color or ink,BackgroundTransparency=1,TextXAlignment=Enum.TextXAlignment.Left})
end
local function button(txt,pos,size,action,primary)
    local b=ui("TextButton",panel,{Text=txt,Position=pos,Size=size,TextColor3=ink,TextSize=14,TextScaled=true,Font=Enum.Font.Code,BackgroundColor3=primary and red or Color3.fromRGB(33,33,35),BorderSizePixel=0})
    ui("UITextSizeConstraint",b,{MinTextSize=10,MaxTextSize=15})
    b.Activated:Connect(action)
    return b
end
label(panel,"verko.",UDim2.fromScale(.025,.01),UDim2.fromScale(.5,.06),26)
label(panel,"pool / by aunvek & GPT-6.2",UDim2.fromScale(.025,.07),UDim2.fromScale(.7,.04),11,muted)
ui("Frame",panel,{Position=UDim2.fromScale(.025,.12),Size=UDim2.new(.95,0,0,2),BackgroundColor3=red,BorderSizePixel=0})
local board=ui("Frame",panel,{AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.43),Size=UDim2.fromScale(.95,.56),BackgroundColor3=Color3.fromRGB(22,77,62),BorderSizePixel=0,ClipsDescendants=true,Active=true})
ui("UIAspectRatioConstraint",board,{AspectRatio=2,AspectType=Enum.AspectType.FitWithinMaxSize})
local function dot(parent,p,r,color,z)
    local f=ui("Frame",parent,{AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(p.X/W,p.Y/H),Size=UDim2.fromScale(2*r/W,2*r/H),BackgroundColor3=color,BorderSizePixel=0,ZIndex=z})
    ui("UICorner",f,{CornerRadius=UDim.new(1,0)})
    return f
end
for _,p in ipairs(pockets) do dot(board,p,P,Color3.fromRGB(7,9,10),2) end
local trail=ui("Frame",board,{Size=UDim2.fromScale(1,1),BackgroundTransparency=1,ZIndex=3})
local ballLayer=ui("Frame",board,{Size=UDim2.fromScale(1,1),BackgroundTransparency=1,ZIndex=4})
local colors={Color3.fromRGB(245,240,230),Color3.fromRGB(228,186,52),Color3.fromRGB(40,121,201),Color3.fromRGB(198,46,57),Color3.fromRGB(121,73,167),Color3.fromRGB(229,126,39),Color3.fromRGB(38,146,91),Color3.fromRGB(142,56,59),Color3.fromRGB(21,21,25)}
local mode,angle,power,preview,shots=1,0,65,true,0
local modes={"Abertura","Corte","Tabela"}
local balls=setup(mode)
local views={}
local function buildBalls()
    ballLayer:ClearAllChildren()
    table.clear(views)
    for i,b in ipairs(balls) do
        local color=colors[(b.id>8 and b.id-8 or b.id)+1]
        local f=dot(ballLayer,b.p,R,color,5)
        if b.id>0 then
            ui("TextLabel",f,{Size=UDim2.fromScale(1,1),BackgroundTransparency=1,Text=tostring(b.id),TextScaled=true,Font=Enum.Font.GothamBold,TextColor3=Color3.new(1,1,1),ZIndex=6})
        end
        views[i]=f
    end
end
local function line(a,b,color,thick)
    local d=b-a
    if d.Magnitude<.01 then return end
    local mid=(a+b)/2
    ui("Frame",trail,{AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(mid.X/W,mid.Y/H),Size=UDim2.fromScale(d.Magnitude/W,thick/H),Rotation=math.deg(math.atan2(d.Y,d.X)),BackgroundColor3=color,BackgroundTransparency=.3,BorderSizePixel=0,ZIndex=3})
end
local status=label(panel,"",UDim2.fromScale(.025,.72),UDim2.fromScale(.95,.05),12,muted)
status.TextScaled=true
ui("UITextSizeConstraint",status,{MinTextSize=9,MaxTextSize=14})
local modeBtn,powerBtn,previewBtn,angleBtn,shotBtn
local function refresh()
    trail:ClearAllChildren()
    local busy=moving(balls)
    local cue=balls[1]
    local left=0
    for _,a in ipairs(balls) do if a.id~=0 and a.active then left=left+1 end end
    status.Text=(busy and "Em movimento" or cue.active and "Pronto" or "Branca encaçapada: reinicie").." | Bolas: "..left.." | Tacadas: "..shots
    modeBtn.Text=modes[mode]
    powerBtn.Text="Força "..power.."%"
    previewBtn.Text=preview and "Trajetória ON" or "Trajetória OFF"
    angleBtn.Text=string.format("%.0f°",math.deg(angle))
    shotBtn.AutoButtonColor=not busy and cue.active
    if busy or not cue.active then return end
    local direction=Vector2.new(math.cos(angle),math.sin(angle))
    line(cue.p-direction*105,cue.p-direction*23,Color3.fromRGB(220,188,150),3)
    if preview then
        local paths=predict(balls,angle,power)
        local budget=420
        for i,path in pairs(paths) do
            local color=i==1 and Color3.fromRGB(240,240,230) or Color3.fromRGB(255,184,130)
            for j=2,#path do
                if budget<=0 then break end
                line(path[j-1],path[j],color,1.5)
                budget=budget-1
            end
        end
    end
end
local acc=0
local function reset()
    balls=setup(mode);angle=0;shots=0;acc=0
    buildBalls();refresh()
end
modeBtn=button("Abertura",UDim2.fromScale(.025,.79),UDim2.fromScale(.22,.075),function() mode=mode%3+1;reset() end)
powerBtn=button("Força 65%",UDim2.fromScale(.31,.79),UDim2.fromScale(.22,.075),function() end)
powerBtn.Active=false
button("-",UDim2.fromScale(.255,.79),UDim2.fromScale(.05,.075),function() if not moving(balls) then power=math.max(5,power-5);refresh() end end)
button("+",UDim2.fromScale(.54,.79),UDim2.fromScale(.05,.075),function() if not moving(balls) then power=math.min(100,power+5);refresh() end end)
previewBtn=button("Trajetória ON",UDim2.fromScale(.60,.79),UDim2.fromScale(.375,.075),function() preview=not preview;refresh() end)
angleBtn=button("0°",UDim2.fromScale(.025,.88),UDim2.fromScale(.22,.075),function() end)
angleBtn.Active=false
shotBtn=button("TACAR",UDim2.fromScale(.255,.88),UDim2.fromScale(.35,.075),function() if shoot(balls,angle,power) then shots=shots+1;refresh() end end,true)
button("Reiniciar",UDim2.fromScale(.615,.88),UDim2.fromScale(.36,.075),reset)
button("×",UDim2.fromScale(.91,.02),UDim2.fromScale(.065,.075),function() gui:Destroy() end)
board.InputBegan:Connect(function(input)
    if input.UserInputType~=Enum.UserInputType.MouseButton1 and input.UserInputType~=Enum.UserInputType.Touch then return end
    if moving(balls) or not balls[1].active then return end
    local p=Vector2.new(input.Position.X,input.Position.Y)-board.AbsolutePosition
    local size=board.AbsoluteSize
    if size.X<=0 or size.Y<=0 then return end
    local d=Vector2.new(p.X/size.X*W,p.Y/size.Y*H)-balls[1].p
    if d.Magnitude>1 then angle=math.atan2(d.Y,d.X);refresh() end
end)
local connections={}
connections[1]=RunService.RenderStepped:Connect(function(dt)
    local busy=moving(balls)
    if busy then
        acc=acc+math.min(dt,.1)
        while acc>=DT do step(balls);acc=acc-DT end
        for i,a in ipairs(balls) do
            views[i].Visible=a.active
            views[i].Position=UDim2.fromScale(a.p.X/W,a.p.Y/H)
        end
        if not moving(balls) then acc=0;refresh() end
    end
end)
connections[2]=UIS.InputBegan:Connect(function(input,processed)
    if not processed and input.KeyCode==Enum.KeyCode.Insert then panel.Visible=not panel.Visible end
end)
gui.Destroying:Connect(function() for _,c in ipairs(connections) do c:Disconnect() end end)
buildBalls()
refresh()
