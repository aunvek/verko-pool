-- verko. / pool | read-only object discovery
-- Run while a table and balls are visible. Output is limited to geometry candidates.
local Players=game:GetService("Players")
local player=Players.LocalPlayer
local cam=workspace.CurrentCamera
if not player or not cam then warn("[verko/diag] no camera/player");return end
local pg=player:WaitForChild("PlayerGui")
local viewport=cam.ViewportSize
local function norm(s) return string.lower(s):gsub("[^%w]","") end
local function visible(o)
    local p=o
    while p and p~=pg do
        if p:IsA("GuiObject") and not p.Visible then return false end
        if p:IsA("ScreenGui") and not p.Enabled then return false end
        p=p.Parent
    end
    return p==pg
end
local function geometry(o)
    if o:IsA("GuiObject") then
        if not visible(o) then return end
        return o.AbsolutePosition+o.AbsoluteSize/2,o.AbsoluteSize
    end
    if not o:IsA("BasePart") or o.Transparency>=.99 then return end
    local p,on=cam:WorldToViewportPoint(o.Position)
    if not on or p.Z<=0 then return end
    local lo,hi=Vector2.new(math.huge,math.huge),Vector2.new(-math.huge,-math.huge)
    for x=-1,1,2 do for y=-1,1,2 do for z=-1,1,2 do
        local v=cam:WorldToViewportPoint(o.CFrame:PointToWorldSpace(Vector3.new(x*o.Size.X/2,y*o.Size.Y/2,z*o.Size.Z/2)))
        if v.Z<=0 then return end
        lo=Vector2.new(math.min(lo.X,v.X),math.min(lo.Y,v.Y))
        hi=Vector2.new(math.max(hi.X,v.X),math.max(hi.Y,v.Y))
    end end end
    return Vector2.new(p.X,p.Y),hi-lo
end
local groups,large,hints={},{},{}
for _,root in ipairs({workspace,pg}) do
    for _,o in ipairs(root:GetDescendants()) do
        if o:IsA("BasePart") or o:IsA("GuiObject") then
            local p,s=geometry(o)
            if p and s and p.X>=0 and p.X<=viewport.X and p.Y>=0 and p.Y<=viewport.Y then
                local n=norm(o.Name)
                local ratio=s.X/math.max(s.Y,1)
                local entry={o=o,p=p,s=s}
                if s.X>=viewport.X*.25 and s.Y>=viewport.Y*.15 and ratio>=1.4 and ratio<=2.8 then
                    table.insert(large,entry)
                end
                if s.X>=viewport.X*.005 and s.X<=viewport.X*.055 and s.Y>=viewport.X*.005 and s.Y<=viewport.X*.055 and ratio>=.65 and ratio<=1.55 and o.Parent then
                    local g=groups[o.Parent]
                    if not g then g={};groups[o.Parent]=g end
                    table.insert(g,entry)
                end
                if n:find("ball",1,true) or n:find("cue",1,true) or n:find("atlantis",1,true) or n:find("felt",1,true) or n:find("pool",1,true) or n:find("cloth",1,true) then
                    table.insert(hints,entry)
                end
            end
        end
    end
end
local function describe(e)
    local o=e.o
    return string.format("%s / %s | %s | xy %.0f,%.0f | size %.0f,%.0f",o.Parent and o.Parent.Name or "?",o.Name,o.ClassName,e.p.X,e.p.Y,e.s.X,e.s.Y)
end
local ranked={}
for parent,g in pairs(groups) do
    if #g>=2 then
        local count=#g
        local score=count<=16 and count or math.max(0,32-count)
        table.insert(ranked,{parent=parent,items=g,score=score})
    end
end
table.sort(ranked,function(a,b) return a.score>b.score end)
table.sort(large,function(a,b) return a.s.X*a.s.Y>b.s.X*b.s.Y end)
print("[verko/diag] BEGIN | viewport "..tostring(viewport))
for i=1,math.min(3,#ranked) do
    local g=ranked[i]
    print("[verko/diag] BALL GROUP "..i.." | "..g.parent.Name.." | count "..#g.items)
    for j=1,math.min(16,#g.items) do print("[verko/diag] "..describe(g.items[j])) end
end
for i=1,math.min(8,#large) do print("[verko/diag] TABLE? "..describe(large[i])) end
for i=1,math.min(12,#hints) do print("[verko/diag] HINT "..describe(hints[i])) end
print("[verko/diag] END | groups "..#ranked.." | table candidates "..#large)
