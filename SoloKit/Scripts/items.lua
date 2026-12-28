-- The ESP and both recovery commands use the same evidence eligibility checks.
local actors=require("actors")
local M={}
local zero={X=0,Y=0,Z=0}
local clear={R=0,G=0,B=0,A=0}
local function valid(o) return o and o:IsValid() end

local function available(a)
    if a.bHidden or not valid(a.RootComponent) or valid(a:GetOwner()) or valid(a:GetAttachParentActor()) then
        return false
    end
    local ev=a.EvidenceComponent
    if not valid(ev) then return false end
    local state=ev:GetEvidenceState()
    return (state==0 or state==3) and not ev.bEvidenceExtracted and not ev:IsBeingCollected()
        and not ev:IsEvidenceCollected() and ev:CanBeCollected()
end
M.available = available

local function contains(name,keys)
    for _,k in ipairs(keys) do
        if name:find(k,1,true) then return true end
    end
    return false
end
local weaponNames={"glock","pistol","rifle","shotgun","firearm","knife","knives","machete","sledgehammer","melee"}
local contraband={"contraband","drugs","drugparaphernalia","cocaine","weaponstorage","weapon_container","lantern_weapons"}

-- EItemType 1 through 11 includes IT_Melee (10).
local function isWeapon(item)
    return item.ItemType>=1 and item.ItemType<=11 and item:IsA("/Script/ReadyOrNot.BaseWeapon")
end

-- Empty hands can hide a backup weapon. LastEquippedWeapon can still point
-- to dropped evidence, so only inspect the current inventory.
function M.hasWeapon(actor)
    local inv=actor.InventoryComp
    if not valid(inv) then return nil end
    local held=inv.InventoryItems
    if not held then return nil end
    local complete=true
    for i=1,#held do
        local item=held[i]
        if not valid(item) then
            complete=false
        elseif item.bInInventory and not item.bDropping and isWeapon(item) then
            return true
        end
    end
    if complete then return false end
end

function M.evidence(ctx)
    local result={}
    for _,a in ipairs(actors(ctx,"BaseItem")) do
        if not a.bInInventory and not a.bDropping and available(a) then
            local weapon=isWeapon(a)
            result[#result+1]={actor=a,mesh=a.ItemMesh,name=a.ItemName and a.ItemName:ToString(),weapon=weapon}
        end
    end
    -- Some missions use dedicated evidence pickups instead of inventory items.
    for _,a in ipairs(actors(ctx,"EvidenceActor")) do
        if available(a) then
            local name=a.EvidenceName and a.EvidenceName:ToString() or ""
            local id=a:GetClass():GetFName():ToString():lower()
            -- The gas station Glock has an empty skeletal root and a separate
            -- simulated static mesh. Other pickups use the skeletal mesh.
            local m=a.StaticMesh
            if not valid(m) or not valid(m.StaticMesh) then m=a.SkeletalMesh end
            result[#result+1]={actor=a,mesh=m,pickup=true,name=name,
                weapon=contains(id,weaponNames) or contains(name:lower(),weaponNames),
                contraband=contains(id,contraband)}
        end
    end
    return result
end

local function list(ctx,weapons)
    local result={}
    for _,item in ipairs(M.evidence(ctx)) do
        if item.weapon==weapons and (weapons or not item.pickup or item.contraband) then
            result[#result+1]=item
        end
    end
    if weapons then return result end
    -- Reportable caches are interaction volumes. Match the live task by its
    -- actual tag so unrelated reports and completed objectives stay in place.
    local reports=actors(ctx,"ReportableActor")
    local tasks=actors(ctx,"ReportReportableByTag")
    for _,a in ipairs(reports) do
        if a.bReportableEnabled and not a.bHasBeenReported and not a.bHidden and valid(a.RootComponent)
            and contains(a:GetClass():GetFName():ToString():lower(),contraband) then
            for _,task in ipairs(tasks) do
                if task:IsObjectiveInProgress() and (not task.bHiddenObjective or task.bAllowCompletionWhileHidden)
                    and a:ActorHasTag(task.ReportTag) then
                    table.insert(result,1,{actor=a,report=true})
                    break
                end
            end
        end
    end
    return result
end

local function trace(ctx,from,to,a)
    local hit={}
    if ctx.system:LineTraceSingle(ctx.player,from,to,0,false,{ctx.player,a},0,hit,true,clear,clear,0) then
        return hit
    end
end

local function close(p,q)
    return math.abs(p.X-q.X)<3 and math.abs(p.Y-q.Y)<3 and math.abs(p.Z-q.Z)<3
end

local function move(item,pos)
    local a,m=item.actor,item.mesh
    if not a:K2_SetActorLocation(pos,false,{},true) then return false end
    -- The physics mesh detaches when the NPC drops a weapon. Moving only
    -- the actor root would leave the actual pickup under the map.
    if valid(m) then
        local detached=not valid(m:GetAttachParent())
        if detached and m:GetAddress()~=a.RootComponent:GetAddress() then
            m:K2_SetWorldLocation(pos,false,{},true)
        end
        local none=FName("None")
        if m:IsSimulatingPhysics(none) then
            m:SetPhysicsLinearVelocity(zero,false,none)
            m:SetPhysicsAngularVelocityInDegrees(zero,false,none)
            -- A map-authored pickup may rest on a special prop and fall
            -- through ordinary terrain. Place it at rest on the traced floor.
            if item.pickup then m:PutRigidBodyToSleep(none) end
        end
        if detached then return close(m:K2_GetComponentLocation(),pos) end
    end
    return close(a:K2_GetActorLocation(),pos)
end

function M.gather(ctx,weapons)
    local items=list(ctx,weapons)
    local base=ctx.player:K2_GetActorLocation()
    local floor=base.Z-ctx.player.CapsuleComponent:GetScaledCapsuleHalfHeight()
    local yaw=math.rad(ctx.pc:GetControlRotation().Yaw)
    local moved,index=0,0
    for _,item in ipairs(items) do
        -- Try the front of each ring first, leaving room between long weapons.
        while index<84 do
            local ring=math.floor(index/12)
            local i=index%12
            index=index+1
            local side=math.ceil(i/2)*(i%2==1 and 1 or -1)
            local angle=yaw+side*math.pi/6
            local radius=115+ring*85
            local x,y=base.X+radius*math.cos(angle),base.Y+radius*math.sin(angle)
            local probe={X=x,Y=y,Z=floor+72}
            local hit=trace(ctx,probe,{X=x,Y=y,Z=floor-65},item.actor)
            if hit and hit.ImpactNormal.Z>=.75 and not trace(ctx,base,probe,item.actor) then
                local height=item.report and 105 or item.pickup and 4 or 35
                local pos={X=x,Y=y,Z=hit.ImpactPoint.Z+height}
                if move(item,pos) then moved=moved+1 end
                break
            end
        end
    end
    return moved,#items
end
return M
