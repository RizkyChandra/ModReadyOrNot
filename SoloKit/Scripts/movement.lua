-- Only change the local pawn. The game still calculates aim, equipment and
-- injury penalties from RunSpeed and controls the clock for everyone else.
local Movement = {}
Movement.__index = Movement
local speeds = {1,1.5,2,3}
local NONE,WALK,NAV_WALK,FALL = 0,1,2,3
local clear = {R=0,G=0,B=0,A=0}
local function valid(o) return o and o:IsValid() end

function Movement.new()
    return setmetatable({speed=1},Movement)
end

local function restoreSpeed(self)
    local b=self.boost
    self.boost,self.speed=nil,1
    if b and valid(b.player) and b.player.RunSpeed==b.applied then
        b.player.RunSpeed=b.base
    end
end

function Movement:cycle(player)
    local b=self.boost
    if not b then
        if not player.RunSpeed or player.RunSpeed<=0 then return "Speed boost unavailable" end
        b={player=player,base=player.RunSpeed,index=1}
        self.boost=b
    end
    b.index=b.index+1
    if not speeds[b.index] then
        restoreSpeed(self)
        return "Speed boost off"
    end
    self.speed=speeds[b.index]
    player.RunSpeed=b.base*self.speed
    b.applied=player.RunSpeed
    return "Speed boost   /   "..self.speed.."x"
end

-- Sweep the player's full capsule, ignoring the player. A zero-distance
-- hit starts in solid geometry and cannot be used as a landing point.
local function landing(ctx,f,pos)
    local hit={}
    local from={X=pos.X,Y=pos.Y,Z=pos.Z+3}
    local to={X=pos.X,Y=pos.Y,Z=math.max(f.bottom,pos.Z-6000)}
    if not ctx.system:CapsuleTraceSingleByProfile(ctx.player,from,to,f.radius,f.height,
        f.profile,false,{ctx.player},0,hit,true,clear,clear,0) then return end
    if hit.Distance<=0 or hit.ImpactNormal.Z<f.move.WalkableFloorZ then return end
    return {X=pos.X,Y=pos.Y,Z=hit.Location.Z+2.15}
end

local function restoreFlight(self)
    local f=self.flight
    if not f then return end
    if valid(f.capsule) and f.capsule:GetCollisionEnabled()==0 then
        f.capsule:SetCollisionEnabled(f.collision)
    end
    if valid(f.move) and f.move.MovementMode==NONE then
        f.move:SetMovementMode(f.mode,0)
    end
    self.flight=nil
end

-- Losing the pawn or session should never teleport an old or remote player.
function Movement:reset()
    restoreFlight(self)
    restoreSpeed(self)
end

function Movement:toggle(ctx)
    local p=ctx.player
    if self.flight then
        local f=self.flight
        local pos=p:K2_GetActorLocation()
        local floor=landing(ctx,f,pos)
        local dest=floor or landing(ctx,f,f.safe) or f.start
        -- Unreal returns false for a move that leaves the capsule in place.
        local here=math.abs(pos.X-dest.X)<.1 and math.abs(pos.Y-dest.Y)<.1
            and math.abs(pos.Z-dest.Z)<.1
        if not here and not p:K2_SetActorLocation(dest,false,{},true) then
            return "Noclip on   /   Move into open space"
        end
        restoreFlight(self)
        return floor and "Noclip off" or "Noclip off   /   Returned to safe ground"
    end
    local m,c=p.CharacterMovement,p.CapsuleComponent
    if not valid(m) or not valid(c) or p.bMovementLocked or c:GetCollisionEnabled()==0
        or (m.MovementMode~=WALK and m.MovementMode~=NAV_WALK and m.MovementMode~=FALL) then
        return "Noclip unavailable"
    end
    local pos=p:K2_GetActorLocation()
    local start={X=pos.X,Y=pos.Y,Z=pos.Z}
    local f={move=m,capsule=c,mode=m.MovementMode,collision=c:GetCollisionEnabled(),
             start=start,safe=start,radius=c:GetScaledCapsuleRadius(),height=c:GetScaledCapsuleHalfHeight(),
             profile=FName("Pawn"),bottom=ctx.world:K2_GetWorldSettings().KillZ+200,nextCheck=0}
    self.flight=f
    m:StopMovementImmediately()
    m:SetMovementMode(NONE,0)
    c:SetCollisionEnabled(0)
    return "Noclip on   /   WASD   Space up   Ctrl down"
end

local keys={}
local function down(pc,key)
    if not keys[key] then keys[key]={KeyName=FName(key)} end
    return pc:IsInputKeyDown(keys[key]) and 1 or 0
end

function Movement:step(ctx)
    local f=self.flight
    if not f then return end
    if not valid(f.move) or not valid(f.capsule) or f.move.MovementMode~=NONE
        or f.capsule:GetCollisionEnabled()~=0 then
        restoreFlight(self)
        return "Noclip off"
    end
    local pc=ctx.pc
    local forward=down(pc,"W")-down(pc,"S")
    local right=down(pc,"D")-down(pc,"A")
    local up=down(pc,"SpaceBar")-down(pc,"LeftControl")
    if forward==0 and right==0 and up==0 then return end
    local rot=ctx.cam:GetCameraRotation()
    local yaw,pitch=math.rad(rot.Yaw),math.rad(rot.Pitch)
    local x=forward*math.cos(pitch)*math.cos(yaw)-right*math.sin(yaw)
    local y=forward*math.cos(pitch)*math.sin(yaw)+right*math.cos(yaw)
    local z=forward*math.sin(pitch)+up
    local length=math.sqrt(x*x+y*y+z*z)
    if length<.001 then return end
    local dt=math.min(.1,ctx.game:GetWorldDeltaSeconds(ctx.world))
    local step=500*self.speed*dt/math.max(1,length)
    local pos=ctx.player:K2_GetActorLocation()
    local nextPos={X=pos.X+x*step,Y=pos.Y+y*step,Z=math.max(f.bottom,pos.Z+z*step)}
    if ctx.player:K2_SetActorLocation(nextPos,false,{},true) and ctx.now>=f.nextCheck then
        f.nextCheck=ctx.now+.1
        f.safe=landing(ctx,f,nextPos) or f.safe
    end
end

return Movement
