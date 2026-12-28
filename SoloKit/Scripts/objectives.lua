local actors = require("actors")
local items = require("items")
local M = {}
local root = "/Script/ReadyOrNot."
local function valid(o) return o and o:IsValid() end

local function shorten(name)
    name = name:gsub("%s+"," "):gsub("^Reported ",""):gsub("^Found ","")
    if name == "" then return "Objective" end
    local cut = utf8.offset(name,33)
    return cut and name:sub(1,cut-1).."..." or name
end

local function label(task,actor,kind,item)
    local name = task:GetFormattedName():ToString()
    if kind == "report" and (task.bHiddenObjective or #name > 32) then
        local target = actor.ReportableName:ToString()
        if target ~= "" then name = target end
    elseif item and #name > 32 and item.name and item.name ~= "" then
        name = item.name
    end
    return shorten(name)
end

-- ETrapType and ETrapState in the game's native TrapActor class.
local trapTypes = {[0]="Alarm",[1]="Flashbang",[2]="Grenade",[3]="Toxic gas"}
local function trapMarker(a)
    local door=a:IsA(root.."TrapActorAttachedToDoor")
    local kind=trapTypes[a.TrapType]
    local name=door and "Door" or "Tripwire"
    if kind then name=name.." / "..kind end
    local marker={actor=a,trap=true,name=name}
    local s=a.SplineComponent
    if valid(s) and s:GetNumberOfSplinePoints()>=2 and s:GetSplineLength()>0 then
        -- Copy world coordinates out of UE's temporary return buffers.
        local function point(i)
            local p=s:GetLocationAtSplinePoint(i,1)
            return {X=p.X,Y=p.Y,Z=p.Z}
        end
        marker.wire={point(0),point(s:GetNumberOfSplinePoints()-1)}
    end
    return marker
end

-- A report needs the game's own interaction prompt. Skip a reportable whose
-- interaction is switched off or withheld from the local player. A missing
-- component or call (a game update) leaves the marker alone.
local function interactable(component,pc)
    if component==nil then return true end
    if not valid(component) then return false end
    if component.bEnabled==false then return false end
    local enabled=component.IsInteractionEnabledForController
    return not enabled or enabled(component,pc)
end

local function pendingReport(a,pc,component)
    return not a.bHidden and valid(a.RootComponent) and not a.bHasBeenReported and a:CanReportNow()
        and interactable(component,pc)
end

-- Characters can be reported automatically by the squad, independently of
-- restraint. Only the game can tell us if a report is still available.
local function bodyName(a)
    local who=a:IsSuspect() and "suspect" or a:IsCivilian() and "civilian" or "officer"
    if a:IsDeadNotUnconscious() then return "Dead "..who end
    if a:IsIncapacitated() then return "Incapacitated "..who end
    if a:IsUnconsciousNotDead() then return "Unconscious "..who end
    return "Report "..who
end

local function collectReports(pool,list,seen,linked,pc)
    local function add(a,name,mesh,bone)
        local id=a:GetAddress()
        if seen[id] then return end
        seen[id]=true
        list[#list+1]={actor=a,report=true,name=name,mesh=mesh,bone=bone}
    end
    -- Task-linked props keep their MAIN / SOFT label, including when several
    -- interaction points share a tag. A finished task must not reappear.
    for _,a in ipairs(pool("ReportableActor")) do
        if not linked[a:GetAddress()] and a.bReportableEnabled and pendingReport(a,pc,a.InteractableComponent) then
            local name=a.ReportableName and a.ReportableName:ToString() or ""
            add(a,name~="" and shorten(name) or "Report to TOC")
        end
    end
    -- Preplaced casualties have their own report volume and may share one
    -- interaction across an entire group.
    for _,person in ipairs(pool("IncapacitatedHuman")) do
        local a=person.bIsInGroup and valid(person.MasterHumanInGroup) and person.MasterHumanInGroup or person
        if pendingReport(a,pc,a.ReportInteractableComponent) and not a:HasBeenReported() then
            local name=a.bIsInGroup and "Casualty group" or a.bIsDead and "Dead body" or "Incapacitated"
            add(a,name,a.ReportInteractableComponent)
        end
    end
    for _,a in ipairs(pool("CyberneticCharacter")) do
        if not a:IsPlayerControlled() and pendingReport(a,pc,a.InteractableComponent) and not a:HasBeenReported() then
            local mesh=a.Mesh
            local pelvis=valid(mesh) and FName("pelvis")
            if pelvis and mesh:GetBoneIndex(pelvis)>=0 then
                add(a,bodyName(a),mesh,pelvis)
            else
                add(a,bodyName(a))
            end
        end
    end
end

local function collect(ctx)
    local list,seen,pools,linked = {},{},{},{}
    local function pool(class)
        if not pools[class] then pools[class]=actors(ctx,class) end
        return pools[class]
    end
    local evidence=items.evidence(ctx)
    local function add(task,actor,kind,item)
        if not valid(actor) or actor.bHidden or not valid(actor.RootComponent) then return end
        local id = actor:GetAddress()
        if seen[id] then return end
        seen[id] = true
        list[#list+1] = {actor=actor, name=label(task,actor,kind,item), soft=task.bHiddenObjective,
            report=kind=="report",evidence=item~=nil,mesh=item and item.mesh}
    end
    for _,task in ipairs(pool("Objective")) do
        local active=task:IsObjectiveInProgress() and (not task.bHiddenObjective or task.bAllowCompletionWhileHidden)
        if task:IsA(root.."ReportReportableByTag") then
            for _,a in ipairs(pool("ReportableActor")) do
                if a:ActorHasTag(task.ReportTag) then
                    linked[a:GetAddress()]=true
                    if active and a.bReportableEnabled and pendingReport(a,ctx.pc,a.InteractableComponent) then add(task,a,"report") end
                end
            end
        elseif active then
            if task:IsA(root.."PickupEvidenceByTag") then
                for _,item in ipairs(evidence) do
                    if item.actor:ActorHasTag(task.EvidenceTag) then add(task,item.actor,"evidence",item) end
                end
            elseif task:IsA(root.."NeutralizeSuspectByTag") then
                add(task,task.suspect,"target")
            elseif task:IsA(root.."DefuseBombThreats") then
                for _,a in ipairs(pool("BombActor")) do
                    if a:GetBombState()==1 and not a.bPVPBombOnly then add(task,a,"bomb") end
                end
            elseif task:IsA(root.."InteractWithDoorObjective") then
                for i=1,#task.Doors do add(task,task.Doors[i],"door") end
            end
        end
    end
    collectReports(pool,list,seen,linked,ctx.pc)
    -- Most loose evidence has no PickupEvidenceByTag objective. A tagged
    -- pickup keeps its mission label and gets just one pin.
    for _,item in ipairs(evidence) do
        local a=item.actor
        if not seen[a:GetAddress()] then
            local name=item.name
            if not name or name=="" then name=item.weapon and "Weapon" or "Pickup" end
            list[#list+1]={actor=a,mesh=item.mesh,evidence=true,name=shorten(name)}
        end
    end
    for _,a in ipairs(pool("ItemCacheActor")) do
        if a.bEnabled and a.bAllowSecuring and not a.bIsSecured and not a.bHidden and valid(a.RootComponent)
            and not (valid(a.EvidenceComponent) and a.EvidenceComponent:IsEvidenceCollected()) then
            local id=a:GetClass():GetFName():ToString():lower()
            local name=id:find("ammo",1,true) and "Ammo cache" or id:find("weapon",1,true) and "Weapon cache" or "Item cache"
            list[#list+1]={actor=a,cache=true,name=name}
        end
    end
    -- TrapActor includes both standalone wires and its door-mounted subclass.
    for _,a in ipairs(pool("TrapActor")) do
        if a.TrapStatus==0 and not a.bHidden and valid(a.RootComponent) then
            list[#list+1]=trapMarker(a)
        end
    end
    return list
end

-- Both HUD views follow physical items and ragdolls when their actor root
-- stays behind. Check state again between discovery passes.
function M.position(goal)
    local a=goal.actor
    if not valid(a) or a.bHidden or (goal.trap and a.TrapStatus~=0)
        or (goal.report and a.bHasBeenReported)
        or (goal.cache and (not a.bEnabled or a.bIsSecured)) then return end
    local mesh=goal.mesh
    if valid(mesh) then
        local p=goal.bone and mesh:GetSocketLocation(goal.bone) or mesh:K2_GetComponentLocation()
        if p then return p,true end
    end
    return a:K2_GetActorLocation()
end

-- Discover new targets periodically. The HUD projects them every frame.
function M.list(ctx,hud)
    if not hud.goals or ctx.now >= hud.scanAt then
        hud.goals = collect(ctx)
        hud.scanAt = ctx.now+.35
    end
    return hud.goals
end
return M
