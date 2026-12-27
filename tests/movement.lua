package.path="SoloKit/Scripts/?.lua;"..package.path
local movement=require("movement").new()
function FName(key) return key end
local function valid(self) return not self.destroyed end
local m={IsValid=valid,MovementMode=2,WalkableFloorZ=.7}
local c={IsValid=valid,collision=3}
local p={IsValid=valid,CharacterMovement=m,CapsuleComponent=c,RunSpeed=280,pos={X=0,Y=0,Z=92}}
local pressed,rot={},{Pitch=0,Yaw=0}
local ctx={player=p,pc={},cam={},world={},system={},game={},now=0}
function m:StopMovementImmediately() self.stopped=true end
function m:SetMovementMode(mode) self.MovementMode=mode end
function c:GetCollisionEnabled() return self.collision end
function c:SetCollisionEnabled(mode) self.collision=mode end
function c:GetScaledCapsuleRadius() return 40 end
function c:GetScaledCapsuleHalfHeight() return 90 end
function p:K2_GetActorLocation() return self.pos end
function p:K2_SetActorLocation(pos,sweep,_,teleport)
    assert(not sweep and teleport and c.collision==0)
    if self.blocked then return false end
    self.pos=pos
    return true
end
function ctx.cam:GetCameraRotation() return rot end
function ctx.pc:IsInputKeyDown(k) return pressed[k.KeyName] end
function ctx.world:K2_GetWorldSettings() return {KillZ=-1000} end
function ctx.game:GetWorldDeltaSeconds() return self.dt end
function ctx.system:CapsuleTraceSingleByProfile(player,from,to,r,h,profile,_,ignore,_,hit)
    assert(player==p and ignore[1]==p and r==40 and h==90 and profile=="Pawn")
    if from.Z<0 or to.Z>90 then return false end
    hit.Location={Z=90}
    hit.Distance=from.X>100 and 0 or from.Z-90
    hit.ImpactNormal={Z=from.Y>100 and .2 or 1}
    return true
end
local function step(dt)
    ctx.game.dt=dt
    ctx.now=ctx.now+dt
    movement:step(ctx)
end
local function near(a,b) assert(math.abs(a-b)<.001) end

for _,speed in ipairs({1.5,2,3,1}) do
    movement:cycle(p)
    assert(movement.speed==speed and p.RunSpeed==280*speed)
end
p.bMovementLocked=true
movement:toggle(ctx)
assert(not movement.flight and c.collision==3)
p.bMovementLocked=false
movement:toggle(ctx)
assert(movement.flight and m.stopped and m.MovementMode==0 and c.collision==0)
pressed={W=true,D=true}
step(.05)
near(math.sqrt(p.pos.X^2+p.pos.Y^2),25)
local x,y=p.pos.X,p.pos.Y
rot.Yaw=90
pressed={W=true}
step(.05)
near(p.pos.X,x)
near(p.pos.Y,y+25)
rot.Pitch=90
step(.05)
near(p.pos.Z,117)
pressed={LeftControl=true}
step(.05)
near(p.pos.Z,92)
pressed={SpaceBar=true}
movement:cycle(p)
step(1) -- Limit movement after a hitch.
near(p.pos.Z,167)
movement:toggle(ctx)
near(p.pos.Z,92.15)
assert(c.collision==3 and m.MovementMode==2 and p.RunSpeed==420)
movement:reset()

-- Pressing Delete twice at rest must restore the capsule even when a
-- zero-distance teleport would report that nothing moved.
movement:toggle(ctx)
p.blocked=true
movement:toggle(ctx)
assert(not movement.flight and m.MovementMode==2 and c.collision==3)
p.blocked=false

-- Remember the last walkable point when crossing a wall, steep face or void.
for _,unsafe in ipairs({{X=150,Y=0,Z=92},{X=0,Y=120,Z=92},{X=0,Y=0,Z=-200}}) do
    p.pos={X=0,Y=0,Z=92}
    movement:toggle(ctx)
    rot={Yaw=0,Pitch=0}
    pressed={W=true}
    step(.1)
    p.pos=unsafe
    movement:toggle(ctx)
    near(p.pos.X,50)
    near(p.pos.Z,92.15)
    assert(not movement.flight and c.collision==3)
end
movement:toggle(ctx)
pressed={LeftControl=true}
for i=1,30 do step(.1) end
near(p.pos.Z,-800)
p.blocked=true
movement:toggle(ctx)
assert(movement.flight)
p.blocked=false
movement:cycle(p)
p.RunSpeed=190 -- A new game-owned speed must survive restoration.
movement:reset()
assert(p.RunSpeed==190 and c.collision==3 and m.MovementMode==2)
assert(not movement.flight and movement.speed==1)
print("OK - speed cycle, flight direction and timing, landing, fallback, and restoration")
