local ESP = {}
local items = require("items")

-- Ready or Not 5.3 exposes ECharacterEmotion, ECombatState and EAIAwarenessState.
-- Surrender and incapacitating actions take precedence over facial expressions.
function ESP.status(a)
    if a.bIsFakeSurrender then return "FAKE SURRENDER" end
    if a:IsPlayingDead() then return "PLAYING DEAD" end
    if a:IsBeingTakenHostage() then return "HOSTAGE" end
    if a:IsTakingHostage() then return "HOSTAGE TAKER" end
    if a:IsSurrendered() then return "SURRENDER" end
    if a:IsStunned() then return "STUNNED" end
    if a:IsComplying() then return "COMPLYING" end
    if a.bAimingAtTarget then return "AIMING" end
    if a.bDrawingWeapon or a.bIsRaisingWeapon then return "DRAWING" end
    if a.CurrentEmotion == 4 then return "FEAR" end -- ECharacterEmotion::Afraid
    local combat = a.CombatState
    if a.bIsFleeing or combat == 2 then return "FLEEING" end
    if combat == 5 then return "ARMED" end
    if combat == 4 then return "IN COVER" end
    if combat == 3 then return "HESITATING" end
    local ai = a.Controller
    local awareness = ai and ai:IsValid() and ai.AwarenessState
    if awareness == 2 or a.CurrentEmotion == 5 then return "ALERT" end
    if awareness == 1 or combat == 1 then return "SUSPICIOUS" end
    if a.CurrentEmotion == 1 then return "ANGRY" end
    if combat == 0 or awareness == 0 then return "UNAWARE" end
    return "UNKNOWN"
end

function ESP.health(a)
    local hp, max = a:GetCurrentHealth(), a:GetMaxHealth()
    if not hp or not max or max <= 0 then return nil end
    return math.floor(math.min(1, math.max(0, hp / max)) * 100 + .5)
end

-- The suspect readout's AI fields mean something else on an officer, so
-- allies keep a plain state. DOWN covers anyone who needs a revive.
function ESP.allyStatus(a)
    if a:IsDeadOrUnconscious() or a:IsIncapacitated() then return "DOWN" end
    return "ALLY"
end

local function weaponLabel(a,group,status,guest)
    if group~=1 or (status~="SURRENDER" and status~="FAKE SURRENDER") then return end
    local armed=items.hasWeapon(a)
    -- An empty inventory on a guest may simply be missing host data.
    if guest and not armed then return end
    if armed~=nil then return armed and "ARMED" or "UNARMED" end
end

local bones = {
    "head_end", "Head", "neck_1", "spine_3", "spine_1", "pelvis",
    "upperarm_LE", "lowerarm_LE", "hand_LE",
    "upperarm_RI", "lowerarm_RI", "hand_RI",
    "thigh_LE", "calf_LE", "foot_LE",
    "thigh_RI", "calf_RI", "foot_RI",
}
-- Indices into bones. Skip individual segments with missing endpoints.
ESP.links = {
    {1,2},{2,3},{3,4},{4,5},{5,6},
    {3,7},{7,8},{8,9}, {3,10},{10,11},{11,12},
    {6,13},{13,14},{14,15}, {6,16},{16,17},{17,18},
}

local names = {}
-- Use a single view basis per frame. UMG projection rounds each joint to
-- a screen pixel, which can make small skeletons jump when the camera moves.
local function camera(ctx,width,height,scale)
    local cam=ctx.pc.PlayerCameraManager
    local pos,rot=cam:GetCameraLocation(),cam:GetCameraRotation()
    local ox,oy,oz=pos.X,pos.Y,pos.Z
    local p,y,r=math.rad(rot.Pitch),math.rad(rot.Yaw),math.rad(rot.Roll)
    local sp,cp,sy,cy,sr,cr=math.sin(p),math.cos(p),math.sin(y),math.cos(y),math.sin(r),math.cos(r)
    local fx,fy,fz=cp*cy,cp*sy,sp
    local rx,ry,rz=sr*sp*cy-cr*sy,sr*sp*sy+cr*cy,-sr*cp
    local ux,uy,uz=-cr*sp*cy-sr*sy,-cr*sp*sy+sr*cy,cr*cp
    local w,h=width/2,height/2
    -- Sample the projection once to respect the current zoom and aspect ratio.
    local ref={X=ox+100*fx+50*rx,Y=oy+100*fy+50*ry,Z=oz+100*fz+50*rz}
    local screen={}
    local focal=w/math.tan(math.rad(cam:GetFOVAngle())/2)
    if ctx.pc:ProjectWorldLocationToScreen(ref,screen,false) and screen.X/scale>w then
        focal=2*(screen.X/scale-w)
    end
    return function(pt)
        local x,y,z=pt.X-ox,pt.Y-oy,pt.Z-oz
        local depth=x*fx+y*fy+z*fz
        if depth<=0 then return end
        local s=focal/depth
        return {X=w+(x*rx+y*ry+z*rz)*s,Y=h-(x*ux+y*uy+z*uz)*s}
    end
end
local objectives = require("objectives")

-- Distant, occluded NPCs can stop ticking their mesh altogether. Refresh
-- only the meshes in view, leaving AI and movement tick rates alone.
-- The game switches animation policies as NPCs approach, including during
-- teleports. AlwaysTickPose (1) supersedes a distant NPC's dormant settings.
local function observe(entry,mesh)
    local option=mesh.VisibilityBasedAnimTickOption
    if option==1 and entry.option>=2 then
        entry.interval,entry.enabled=0,true
    end
    if option~=0 then entry.option=option end
    return option
end

local function refresh(entry,mesh)
    if observe(entry,mesh)~=0 then mesh.VisibilityBasedAnimTickOption=0 end
    if mesh.bEnableUpdateRateOptimizations then mesh.bEnableUpdateRateOptimizations=false end
    local interval=mesh:GetComponentTickInterval()
    if interval>0 then
        entry.interval=interval
        mesh:SetComponentTickIntervalAndCooldown(0)
    end
    if not mesh:IsComponentTickEnabled() then
        entry.enabled=false
        mesh:SetComponentTickEnabled(true)
    end
end

local function restore(entry)
    local mesh=entry.mesh
    if not mesh:IsValid() then return end
    if observe(entry,mesh)==0 then mesh.VisibilityBasedAnimTickOption=entry.option end
    if not mesh.bEnableUpdateRateOptimizations then mesh.bEnableUpdateRateOptimizations=entry.optimize end
    if mesh:GetComponentTickInterval()==0 and entry.interval>0 then
        mesh:SetComponentTickIntervalAndCooldown(entry.interval)
    end
    if not entry.enabled then mesh:SetComponentTickEnabled(false) end
end

function ESP.release(hud)
    if hud.poses then
        for _,entry in pairs(hud.poses) do restore(entry) end
        hud.poses=nil
    end
    if not hud.mapState then hud.goals=nil end
end

local function pose(hud,mesh)
    local id=mesh:GetAddress()
    local entry=hud.poses[id]
    if not entry then
        local present={}
        for i,name in ipairs(bones) do
            names[i]=names[i] or FName(name)
            if mesh:GetBoneIndex(names[i])>=0 then present[i]=names[i] end
        end
        entry={mesh=mesh,bones=present,option=mesh.VisibilityBasedAnimTickOption,
               optimize=mesh.bEnableUpdateRateOptimizations,enabled=mesh:IsComponentTickEnabled(),
               interval=mesh:GetComponentTickInterval()}
        hud.poses[id]=entry
    end
    entry.used=true
    refresh(entry,mesh)
    return entry.bones
end

-- Clip long, close-up tripwires to the viewport. The device itself may
-- already be out of view while the wire still crosses the screen.
local function projectWire(wire,project,width,height)
    local a,b=project(wire[1]),project(wire[2])
    if not a or not b then return end
    local dx,dy=b.X-a.X,b.Y-a.Y
    local lo,hi=0,1
    local function clip(start,delta,limit)
        if delta==0 then return start>=0 and start<=limit end
        local t1,t2=-start/delta,(limit-start)/delta
        lo=math.max(lo,math.min(t1,t2))
        hi=math.min(hi,math.max(t1,t2))
        return lo<=hi
    end
    if clip(a.X,dx,width) and clip(a.Y,dy,height) then
        return {{X=a.X+lo*dx,Y=a.Y+lo*dy},{X=a.X+hi*dx,Y=a.Y+hi*dy}}
    end
end

local function clusterable(goal)
    return not goal.trap and not goal.cache and not goal.evidence and not (goal.report and goal.soft==nil)
end

-- Nothing is drawn beyond this many meters. Opacity falls linearly to its
-- floor as a target nears the limit, in steps so a walking player does not
-- repaint every marker each frame.
ESP.range,ESP.floor=150,.2
function ESP.opacity(meters)
    if meters>ESP.range then return end
    return math.floor((ESP.floor+(1-ESP.floor)*(1-meters/ESP.range))*20+.5)/20
end

local function drawGoals(ctx,hud,width,height,project)
    local visible={}
    local playerPos
    for _,goal in ipairs(objectives.list(ctx,hud)) do
        local location,physical=objectives.position(goal)
        if location then
            local p=project(location)
            local wire=goal.wire and projectWire(goal.wire,project,width,height)
            if not p or p.X<0 or p.X>width or p.Y<0 or p.Y>height then
                p=wire and wire[1]
            end
            if p then
                local distance
                if physical then
                    playerPos=playerPos or ctx.player:K2_GetActorLocation()
                    distance=math.sqrt((location.X-playerPos.X)^2+(location.Y-playerPos.Y)^2+(location.Z-playerPos.Z)^2)
                else
                    distance=ctx.player:GetDistanceTo(goal.actor)
                end
                local meters=math.floor(distance/100+.5)
                local alpha=ESP.opacity(meters)
                -- Some tasks offer several interactions around the same prop.
                local duplicate
                if alpha and clusterable(goal) and meters>10 then
                    for _,v in ipairs(visible) do
                        if clusterable(v.goal) and v.goal.name==goal.name and v.goal.soft==goal.soft
                            and math.abs(p.X-v.p.X)<45 and math.abs(p.Y-v.p.Y)<30 then
                            if meters<v.meters then v.p,v.meters,v.alpha=p,meters,alpha end
                            duplicate=true
                            break
                        end
                    end
                end
                if alpha and not duplicate then
                    visible[#visible+1]={goal=goal,p=p,meters=meters,wire=wire,alpha=alpha}
                end
            end
        end
    end
    for i,v in ipairs(visible) do hud:objective(i,v.goal,v.p,v.meters,width,height,v.wire,v.alpha) end
    return #visible
end

function ESP.draw(ctx,hud,suspects,civilians,allies,lock)
    local layout, pc = hud.layout, ctx.pc
    local size = layout:GetViewportSize(pc)
    local scale = layout:GetViewportScale(pc)
    local count = 0
    if scale <= 0 then hud:hideAfter(0) return end
    local width,height = size.X/scale,size.Y/scale
    local project = camera(ctx,width,height,scale)
    hud.poses=hud.poses or {}
    for group,list in ipairs({suspects,civilians,allies}) do
        for _,a in ipairs(list) do
            -- Skip distant NPCs before projecting any of their joints.
            local meters=math.floor(ctx.player:GetDistanceTo(a)/100+.5)
            local alpha=ESP.opacity(meters)
            if alpha then
                local center=project(a:K2_GetActorLocation())
                if center and center.X>=-120 and center.X<=width+120 and center.Y>=-120 and center.Y<=height+400 then
                    local mesh,joints = a.Mesh,{}
                    if mesh and mesh:IsValid() then
                        local present=pose(hud,mesh)
                        for i,name in pairs(present) do
                            joints[i]=project(mesh:GetSocketLocation(name))
                        end
                    end
                    local head = joints[1] or joints[2] or center
                    if head.X>=0 and head.X<=width and head.Y>=-100 and head.Y<=height then
                        count = count+1
                        local status=group==3 and ESP.allyStatus(a) or ESP.status(a)
                        hud:mark(count, {
                            joints=joints, head=head, group=group, locked=lock==a:GetAddress(),
                            status=status, weapon=weaponLabel(a,group,status,ctx.guest), hp=ESP.health(a),
                            meters=meters, alpha=alpha
                        },width,height)
                    end
                end
            end
        end
    end
    for id,entry in pairs(hud.poses) do
        if not entry.used then
            restore(entry)
            hud.poses[id]=nil
        else entry.used=false end
    end
    hud:hideAfter(count,drawGoals(ctx,hud,width,height,project))
end
return ESP
