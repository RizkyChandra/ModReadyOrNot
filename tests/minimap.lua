package.path="SoloKit/Scripts/?.lua;"..package.path
package.loaded.UEHelpers={}
local map=require("minimap")
local targets=require("targets")
local hud={goals={},scanAt=200}
local ctx={now=0,system={},player={},cam={}}
local player={X=0,Y=0,Z=75}
local yaw,queries,scans=0,0,0
function ctx.player:K2_GetActorLocation() return player end
function ctx.cam:GetCameraRotation() return {Yaw=yaw} end
local function actor(x,y,z)
    local a={pos={X=x,Y=y,Z=z or 75}}
    function a:K2_GetActorLocation() return self.pos end
    function a:GetAddress() return self end
    function a:IsSurrendered() return true end
    return a
end
local ahead,right,behind=actor(500,0),actor(0,1000),actor(-1500,0)
local people={{ahead,actor(2100,0),actor(0,0,330)},{right,behind,actor(0,0,-200)}}
function targets.list(_,group)
    scans=scans+1
    return people[group]
end
-- A wall five meters ahead, with a gap straight in front of the player.
function ctx.system:LineTraceSingle(who,start,finish,channel,complex,_,draw,hit,ignoreSelf)
    queries=queries+1
    assert(who==ctx.player and channel==0 and not complex and draw==0 and ignoreSelf)
    assert(start.Z==finish.Z)
    local dx,dy=finish.X-start.X,finish.Y-start.Y
    if dx<=0 then return false end
    local t=(500-start.X)/dx
    if t<=0 or t>1 or math.abs(start.Y+t*dy)<55 then return false end
    hit.Distance=t*math.sqrt(dx^2+dy^2)
    return true
end
local frame=map.sample(ctx,hud)
assert(scans==2 and queries==8 and #frame.pins==3)
local function near(a,b) return math.abs(a-b)<.001 end
local function check(i,x,y)
    local p=frame.pins[i]
    assert(near(p.X,x) and near(p.Y,y))
end
check(1,112,84)
check(2,168,112)
check(3,112,196)
assert(frame.pins[1].surrendered and not frame.pins[1].locked)
ctx.now=.01
assert(not map.sample(ctx,hud) and scans==2 and queries==8)
yaw=90
ahead.bIsFakeSurrender=true
for i=1,8 do
    ctx.now=i*.06
    frame=map.sample(ctx,hud,people[1],people[2],ahead)
end
check(1,84,112)
check(2,112,56)
check(3,196,112)
assert(frame.pins[1].locked and not frame.pins[1].surrendered)
assert(scans==2 and queries==72 and #frame.lines>8)
for _,line in ipairs(frame.lines) do
    assert(near(line[1].X,84) and near(line[2].X,84))
    assert((line[1].Y-112)*(line[2].Y-112)>0,"Do not draw across a doorway")
end
print("OK - heading, map bounds, floors, trace budget, doorway gaps and actor reuse")

-- The engine can reuse vector storage. A saved trail must copy positions.
for i=1,48 do
    player.X=i*100
    ctx.now=ctx.now+.1
    frame=map.sample(ctx,hud,{},{})
end
assert(#frame.history==36 and frame.history[1].X==1300 and #frame.trail==21)
player.X=0
ctx.now=ctx.now+.1
frame=map.sample(ctx,hud,{},{})
assert(#frame.history==1 and #frame.lines<8)
player.Z=425
ctx.now=ctx.now+.1
frame=map.sample(ctx,hud)
assert(#frame.history==1 and frame.history[1].Z==425 and #frame.pins==1)
print("OK - bounded trail, copied positions, teleport and floor changes")
