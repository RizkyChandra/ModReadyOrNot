-- Local, heading-up map. Samples stay in world space so rotating the camera
-- never requires a fresh sweep of the room.
local targets=require("targets")
local objectives=require("objectives")
local Map={size=224, cells=8}
local radius=Map.cells*500/2 -- each grid cell is five meters wide
local half=Map.size/2
local reach=radius*math.sqrt(2) -- cover the corners at every camera heading
local rays,batch=72,8
local clear={R=0,G=0,B=0,A=0}
local directions={}
for i=1,rays do
    local angle=(i-1)*2*math.pi/rays
    directions[i]={X=math.cos(angle),Y=math.sin(angle)}
end

local function view(origin,yaw)
    local angle=math.rad(yaw)
    local c,s=math.cos(angle)*half/radius,math.sin(angle)*half/radius
    return function(p)
        if not p or math.abs(p.Z-origin.Z)>225 then return end
        local dx,dy=p.X-origin.X,p.Y-origin.Y
        local x,y=dy*c-dx*s,-dx*c-dy*s
        if math.abs(x)<=half and math.abs(y)<=half then
            return {X=half+x,Y=half+y}
        end
    end
end

local function distance2(a,b)
    return (a.X-b.X)^2+(a.Y-b.Y)^2
end

-- Limit the collision queries per refresh. Keep only adjacent hits close
-- enough to describe the same surface, so gaps stay open at doorways.
local function sweep(ctx,map,origin,project)
    for _=1,batch do
        local i=map.cursor%rays+1
        map.cursor=i
        local dir=directions[i]
        local finish={X=origin.X+dir.X*reach,Y=origin.Y+dir.Y*reach,Z=origin.Z}
        local hit={}
        map.hits[i]=nil
        if ctx.system:LineTraceSingle(ctx.player,origin,finish,0,false,{},0,hit,true,clear,clear,0)
            and hit.Distance and hit.Distance>0 then
            local d=hit.Distance
            map.hits[i]={X=origin.X+dir.X*d,Y=origin.Y+dir.Y*d,Z=origin.Z,d=d}
        end
    end
    map.lines={}
    for i=1,rays do
        local a,b=map.hits[i],map.hits[i%rays+1]
        if a and b and distance2(a,b)<=math.max(55,.18*math.min(a.d,b.d))^2 then
            local p,q=project(a),project(b)
            if p and q then map.lines[#map.lines+1]={p,q} end
        end
    end
end

function Map.sample(ctx,hud,suspects,civilians,lock)
    local map=hud.mapState
    if map and ctx.now<map.nextSample then return end
    local pos=ctx.player:K2_GetActorLocation()
    local origin={X=pos.X,Y=pos.Y,Z=pos.Z}
    local project=view(origin,ctx.cam:GetCameraRotation().Yaw)
    local prev=map and map.history[#map.history]
    if not prev or distance2(prev,origin)>600^2 or math.abs(prev.Z-origin.Z)>225 then
        map={cursor=0,hits={},history={origin}}
        hud.mapState=map
    elseif distance2(prev,origin)>=100^2 then
        local history=map.history
        if #history>=36 then table.remove(history,1) end
        history[#history+1]=origin
    end
    map.nextSample=ctx.now+.05
    sweep(ctx,map,origin,project)
    map.trail,map.pins={},{}
    for _,p in ipairs(map.history) do
        local point=project(p)
        if point then map.trail[#map.trail+1]=point end
    end
    for _,goal in ipairs(objectives.list(ctx,hud)) do
        local point=project(objectives.position(goal))
        if point then
            point.goal=goal
            map.pins[#map.pins+1]=point
        end
    end
    -- Reuse the current ESP/aim actor lists when available. Minimap alone
    -- never requests a skeleton or changes an animation tick policy.
    for group,list in ipairs({suspects or targets.list(ctx,1),civilians or targets.list(ctx,2)}) do
        for _,actor in ipairs(list) do
            local point=project(actor:K2_GetActorLocation())
            if point then
                point.group=group
                point.locked=lock==actor:GetAddress()
                point.surrendered=group==1 and not actor.bIsFakeSurrender and actor:IsSurrendered()
                map.pins[#map.pins+1]=point
            end
        end
    end
    return map
end

return Map
