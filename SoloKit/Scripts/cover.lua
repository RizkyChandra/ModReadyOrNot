-- Read the game's collision and ammunition data. This is a
-- prediction for aim selection only. The game still resolves every shot.
local M={}
local clear={R=0,G=0,B=0,A=0}
-- Ready or Not's Projectile object channel is ECC_GameTraceChannel1.
-- Query object types so a visibility-only volume cannot hide the next wall.
local projectile=14
local objects={0,1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17}
local function valid(o) return o and o:IsValid() end

local function distance(a,b)
    return math.sqrt((a.X-b.X)^2+(a.Y-b.Y)^2+(a.Z-b.Z)^2)
end

-- Copy scalar data immediately. The next trace can invalidate out parameters.
local function scan(ctx,start,finish,ignore,length,back,parts)
    local hits={}
    ctx.system:LineTraceMultiForObjects(ctx.player,start,finish,objects,true,ignore,0,hits,true,clear,clear,0)
    for _,ref in ipairs(hits) do
        local hit=ref:get()
        local c=hit.Component:get()
        if not valid(c) then
            parts.unknown=true
        elseif c:GetCollisionResponseToChannel(projectile)==2 then
            local owner=c:GetOwner()
            if valid(owner) and owner:IsA("/Script/ReadyOrNot.ReadyOrNotCharacter") then
                parts.person=true
            else
                -- Different instances of one mesh may be separate obstacles.
                local key=c:GetAddress()..":"..hit.Item
                local part=parts[key]
                if not part then
                    part={}
                    parts[key]=part
                    parts[#parts+1]=part
                end
                local mat=hit.PhysMaterial:get()
                local surface=valid(mat) and mat.SurfaceType or nil
                if back then
                    part.exit=math.max(part.exit or 0,length-hit.Distance)
                    part.back=surface
                else
                    part.entry=math.min(part.entry or length,hit.Distance)
                    part.front=surface
                end
            end
        end
    end
end

local data
local function material(surface)
    if not surface or surface==0 then return end
    if not valid(data) then data=FindFirstOf("PenetrationData") end
    if valid(data) then return data:GetPenetrationData(surface) end
end

-- Estimate the cost of crossing each layer. Use the higher resistance of
-- the two faces. An open mesh with no exit has no measurable thickness.
local function cost(part,ammo)
    if not part.entry or not part.exit or part.exit<part.entry-.1 then return end
    local density=0
    for _,surface in ipairs({part.front or 0,part.back or 0}) do
        local m=material(surface)
        if not m then return end
        if not m.bIsPenetrable or (not ammo.bIgnoresArmour and ammo.PenetrationLevel<m.ArmourLevel) then
            return math.huge
        end
        if m.PenetrationDensity<=0 or m.PenetrationMultiplier<=0 then return end
        density=math.max(density,m.PenetrationDensity*m.PenetrationMultiplier)
    end
    -- Use a conservative millimetre budget for the game's penetration
    -- distance and a small minimum thickness for double-sided sheets.
    return math.max(.1,part.exit-part.entry)*10*density
end

local function evaluate(parts,weapon)
    -- Co-located and touching faces count as one continuous obstruction.
    local walls,last=0,-math.huge
    for _,part in ipairs(parts) do part.at=part.entry or part.exit end
    table.sort(parts,function(a,b) return a.at<b.at end)
    local ammo=valid(weapon) and weapon:IsLethalWeapon() and weapon.CurrentAmmoType
    local budget=ammo and ammo.PenetrationDistance or 0
    local blocked,unknown=false,parts.unknown
    for _,part in ipairs(parts) do
        if part.at>last+1 then walls=walls+1 end
        last=math.max(last,part.exit or part.at,part.at)
        if budget<=0 then
            blocked=true
        else
            local needed=cost(part,ammo)
            if needed then
                budget=budget-needed
                if budget<0 then blocked=true end
            else
                unknown=true
            end
        end
    end
    if parts.person then return walls,"NPC IN LINE" end
    if blocked then return walls,"EST. BLOCKED" end
    if unknown then return walls,"UNKNOWN" end
    return walls,walls==0 and "CLEAR" or "EST. PASS"
end

function M.check(ctx,start,point,target)
    local camera=start
    local weapon=ctx.player:GetEquippedWeapon()
    if valid(weapon) and valid(weapon.BulletSpawn) then
        start=weapon.BulletSpawn:K2_GetComponentLocation()
    end
    local length=distance(start,point)
    local parts,ignore={},{ctx.player,target}
    if valid(weapon) then ignore[3]=weapon end
    scan(ctx,start,point,ignore,length,false,parts)
    scan(ctx,point,start,ignore,length,true,parts)
    local walls,status=evaluate(parts,weapon)
    -- A lock needs a clear line of sight. Cover the ammunition could cross is
    -- reported, never aimed at, and the camera must see the point as well: a
    -- muzzle pushed through a thin wall can be clear while the officer is not.
    local clear=status=="CLEAR"
    if clear then
        local view={}
        scan(ctx,camera,point,ignore,distance(camera,point),false,view)
        if view.person then status,walls,clear="NPC IN LINE",0,false
        elseif #view>0 or view.unknown then status,walls,clear="NO LINE OF SIGHT",#view,false end
    end
    return {walls=walls,status=status,canAim=clear,meters=math.floor(length/100+.5)}
end

return M
