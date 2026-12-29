-- World coordinates are in centimeters.
local M = {}
local actors = require("actors")
local cover = require("cover")
local items = require("items")
local black = {R=0,G=0,B=0,A=0}
local groups = {"SuspectCharacter", "CivilianCharacter"}
M.zones = {"Head", "Chest", "Pelvis", "Left knee"}
local bones = {"Head", "spine_3", "pelvis", "calf_LE"}

local function valid(o) return o and o:IsValid() end

function M.active(a)
    return valid(a) and not a.bHidden and not a:IsDeadOrUnconscious()
        and not a:IsIncapacitated() and not a:IsArrested() and not a:IsBeingArrested()
end

function M.list(ctx, group)
    if group == 3 then return M.allies(ctx) end
    local list = {}
    for _,a in ipairs(FindAllOf(groups[group]) or {}) do
        if valid(a) and a:GetWorld():GetAddress() == ctx.world:GetAddress()
            and not a:IsPlayerControlled() and M.active(a)
            and ((group == 1 and a:IsSuspect()) or (group == 2 and a:IsCivilian())) then
            list[#list+1] = a
        end
    end
    return list
end

-- SWAT teammates and co-op officers, including downed ones so they can be
-- found for a revive. The game's own team decides who counts as an ally.
function M.allies(ctx)
    local list = {}
    for _,a in ipairs(actors(ctx,"ReadyOrNotCharacter")) do
        if not a:IsLocallyControlled() and not a.bHidden and a.IsOnSWATTeam and a:IsOnSWATTeam() then
            list[#list+1] = a
        end
    end
    return list
end

function M.point(a, zone)
    local m = a.Mesh
    if not valid(m) then return end
    local bone = FName(bones[zone])
    if m:GetBoneIndex(bone) < 0 then return end
    local p = m:GetSocketLocation(bone)
    -- The head joint is at the base of the skull.
    if zone == 1 then
        local top = FName("head_end")
        if m:GetBoneIndex(top) >= 0 then
            local t = m:GetSocketLocation(top)
            return {X=p.X*.64+t.X*.36, Y=p.Y*.64+t.Y*.36, Z=p.Z*.64+t.Z*.36}
        end
    end
    return p
end

local function trace(ctx, from, to, actor, detailed)
    local hit = {}
    if ctx.system:LineTraceSingle(ctx.player, from, to, 0, detailed,
        {ctx.player,actor}, 0, hit, true, black, black, 0.0) then
        return hit
    end
end

-- Check the current lock first, then work outwards from the reticle.
-- Only trace candidates inside the cone, stopping at the first usable path.
-- Surrendered suspects drop out unless the player opts them back in.
function M.aim(ctx, suspects, zone, lock, degrees, surrendered)
    local start = ctx.cam:GetCameraLocation()
    local dir = ctx.math:GetForwardVector(ctx.cam:GetCameraRotation())
    local cutoff = math.cos(math.rad(degrees))
    local candidates={}
    for _,a in ipairs(suspects) do
        if M.active(a) and (surrendered or not a:IsArrestedOrSurrendered()) then
            local point = M.point(a,zone)
            if point then
                local x,y,z = point.X-start.X, point.Y-start.Y, point.Z-start.Z
                local distance = math.sqrt(x*x+y*y+z*z)
                local dot = (dir.X*x+dir.Y*y+dir.Z*z)/math.max(distance,1)
                if dot >= cutoff then
                    local id=a:GetAddress()
                    candidates[#candidates+1]={actor=a,id=id,point=point,score=lock==id and 2 or dot,dot=dot}
                end
            end
        end
    end
    table.sort(candidates,function(a,b) return a.score>b.score end)
    local nearest,best
    for _,candidate in ipairs(candidates) do
        local path=cover.check(ctx,start,candidate.point,candidate.actor)
        if path.canAim then
            ctx.pc:SetControlRotation(ctx.math:FindLookAtRotation(start,candidate.point))
            return candidate.id,path
        end
        if not best or candidate.dot>best then
            nearest,best=path,candidate.dot
        end
    end
    return nil,nearest
end

-- F8 and the disarm half of F9 include unconscious, incapacitated and dead suspects.
-- IsArrested() can be false for an already cuffed body.
local function uncuffedSuspects(ctx)
    local list = {}
    for _,a in ipairs(actors(ctx,groups[1])) do
        if not a.bHidden and not a:IsPlayerControlled() and a:IsSuspect()
            and not a:IsArrested() and not a:IsBeingArrested()
            and not a.bArrestComplete and not a.bArrestedAsRagdoll
            and not a:IsArrestedAndDead() and not a:IsArrestedAndIncapacitated() then
            list[#list+1]=a
        end
    end
    return list
end
M.uncuffed = uncuffedSuspects

-- Civilians who are cuffed already, such as hostages, wait for their report.
-- F7 brings them over until the game records it, nearest of all.
local function waitingCivilians(ctx)
    local list = {}
    for _,a in ipairs(FindAllOf(groups[2]) or {}) do
        if valid(a) and a:GetWorld():GetAddress() == ctx.world:GetAddress()
            and not a:IsPlayerControlled() and not a.bHidden and not a:IsDeadOrUnconscious()
            and a:IsCivilian() and (a:IsArrested()==true or a.bArrestComplete==true)
            and not a.bHasBeenReported then
            list[#list+1] = a
        end
    end
    return list
end

-- IsArrested() can lag behind bArrestComplete, so go by address.
local function civilians(ctx)
    local list,seen = waitingCivilians(ctx),{}
    for _,a in ipairs(list) do seen[a:GetAddress()]=true end
    for _,a in ipairs(M.list(ctx,2)) do
        if not seen[a:GetAddress()] then list[#list+1]=a end
    end
    return list
end

function M.disarm(ctx)
    local dropped,armed,unknown = 0,0,0
    for _,a in ipairs(uncuffedSuspects(ctx)) do
        local carrying = items.hasWeapon(a)
        if carrying then
            armed = armed+1
            -- The game's weapon drop also detaches concealed weapons and
            -- marks them as evidence. Check the result against the ESP.
            a.InventoryComp:ThrowAllWeapons()
            if items.hasWeapon(a)==false then dropped=dropped+1 end
        elseif carrying==nil then
            unknown = unknown+1
        end
    end
    return dropped,armed,unknown
end

local function room(placed,x,y,radius)
    for _,p in ipairs(placed) do
        if (p.x-x)^2+(p.y-y)^2 < (p.radius+radius)^2 then return false end
    end
    return true
end

-- A ragdoll's pelvis can have rolled a long way from its collision capsule.
-- Translate the pose as a whole, keeping its orientation and health state.
local function moveBody(a,x,y,z)
    local mesh=a.Mesh
    local pelvis=FName("pelvis")
    if not valid(mesh) or mesh:GetBoneIndex(pelvis)<0 then
        local height=a.CapsuleComponent:GetScaledCapsuleHalfHeight()
        return a:K2_TeleportTo({X=x,Y=y,Z=z+height+3},a:K2_GetActorRotation())
    end
    local root=a:K2_GetActorLocation()
    local hip=mesh:GetSocketLocation(pelvis)
    local dest={X=root.X+x-hip.X,Y=root.Y+y-hip.Y,Z=root.Z+z+20-hip.Z}
    if not a:K2_TeleportTo(dest,a:K2_GetActorRotation()) then return false end
    if not valid(mesh:GetAttachParent()) then
        local pos=mesh:K2_GetComponentLocation()
        hip=mesh:GetSocketLocation(pelvis)
        mesh:K2_SetWorldLocation({X=pos.X+x-hip.X,Y=pos.Y+y-hip.Y,Z=pos.Z+z+20-hip.Z},false,{},true)
    end
    if mesh:IsSimulatingPhysics(pelvis) then
        local zero={X=0,Y=0,Z=0}
        mesh:SetAllPhysicsLinearVelocity(zero,false)
        mesh:SetAllPhysicsAngularVelocityInDegrees(zero,false)
    end
    return true
end

local function ground(ctx,a,base,x,y,floor)
    local probe={X=x,Y=y,Z=floor+75}
    local hit=trace(ctx,probe,{X=x,Y=y,Z=floor-85},a,false)
    if hit and hit.ImpactNormal.Z>=.72 and not trace(ctx,base,probe,a,false) then
        return hit.ImpactPoint.Z
    end
end

-- Try separate places on the ground, starting in front of the player.
function M.gather(ctx, group)
    local list = group==1 and uncuffedSuspects(ctx) or group==2 and civilians(ctx) or M.list(ctx,group)
    local base = ctx.player:K2_GetActorLocation()
    local yaw = math.rad(ctx.pc:GetControlRotation().Yaw)
    local floor = base.Z - ctx.player.CapsuleComponent:GetScaledCapsuleHalfHeight()
    local placed, checked = {}, {}
    for _,a in ipairs(list) do
        local ragdoll = group==1 and a:IsInRagdoll()
        local prone = group==1 and (ragdoll or a:IsIncapacitated() or a:IsDeadOrUnconscious())
        local space = prone and 102 or 48
        local height = not ragdoll and a.CapsuleComponent:GetScaledCapsuleHalfHeight()
        local done = false
        for ring=1,6 do
            local radius = 85+ring*110
            local n = math.floor(2*math.pi*radius/108)
            for i=0,n-1 do
                local key = ring*100+i
                if not checked[key] then
                    local offset = math.ceil(i/2) * (i%2==0 and 1 or -1)
                    local angle = yaw + offset*2*math.pi/n
                    local x,y = base.X+radius*math.cos(angle), base.Y+radius*math.sin(angle)
                    if room(placed,x,y,space) then
                        local z=ground(ctx,a,base,x,y,floor)
                        if not z then
                            checked[key]=true
                        elseif ragdoll then
                            done=moveBody(a,x,y,z)
                        else
                            local pos = {X=x,Y=y,Z=z+height+3}
                            local face = {Pitch=0, Yaw=math.deg(angle)+180, Roll=0}
                            done=a:K2_TeleportTo(pos,face)
                        end
                        if done then
                            checked[key]=true
                            placed[#placed+1]={x=x,y=y,radius=space}
                            break
                        end
                    end
                end
            end
            if done then break end
        end
    end
    return #placed,#list
end

function M.surrender(ctx)
    local count,total = 0,0
    for group=1,2 do
        for _,a in ipairs(M.list(ctx,group)) do
            total = total+1
            if not a:IsArrestedOrSurrendered() then a:Surrender() end
            if a:IsArrestedOrSurrendered() then count=count+1 end
        end
    end
    return count,total
end

return M
