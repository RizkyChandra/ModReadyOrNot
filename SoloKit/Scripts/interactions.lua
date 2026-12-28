-- Instant Interactions finishes the local officer's own held actions. Each
-- rule moves a clock the game counts on its own to the limit the game set,
-- or plays an animation the game completes itself, so the game's completion
-- for the action still runs as usual. The commands at the end skip the held
-- interaction altogether: they run the game's own arrest and evidence
-- completion for every surrendered NPC or loose item at once.
-- UE4SS hands back an empty object instead of nil for a member that is
-- missing or null, so every member is validated or typed before it is used.
local M={}
M.__index=M
local root="/Script/ReadyOrNot."
local function valid(o) return o and o:IsValid() end
local function number(v) return type(v)=="number" and v or nil end
local function same(a,b)
    return valid(a) and valid(b) and a:GetAddress()==b:GetAddress()
end
local function name(o) return valid(o) and o:GetFName():ToString() or "" end

-- Longer than any hold the game asks for.
local HELD=60
-- A manual arrest holds for the cuffs' own ArrestTime. Keep a few frames
-- so the game never divides by zero.
local SHORT=.05
-- A notify inside the arrest animation applies the cuffs.
local RATE=10
-- The cuffs leave the inventory list for a moment while they are in use.
local AWAY=2

local function finish(obj,current,limit)
    if not valid(obj) then return end
    local now,most=number(obj[current]),number(obj[limit])
    if now and most and now<most then obj[current]=most end
end

function M.new()
    return setmetatable({cuffs={}},M)
end

-- Put back the arrest time of every pair of cuffs this instance shortened.
local function restore(item,saved)
    if valid(item) and number(item.ArrestTime)==saved.applied then item.ArrestTime=saved.original end
end

function M:reset()
    for item,saved in pairs(self.cuffs) do
        self.cuffs[item]=nil
        restore(item,saved)
    end
end

-- The game writes its own ArrestTime again when an arrest begins, so
-- shorten the cuffs whenever the value grows back. The game's value is
-- the one to put back later.
local function shorten(self,item)
    local value=number(item.ArrestTime)
    if not value or value<=SHORT then return end
    item.ArrestTime=SHORT
    self.cuffs[item]={original=value,applied=item.ArrestTime}
end

-- A play rate lasts only as long as that run of the montage. Speed the
-- montage that is running, and any the interaction names.
local function hasten(mesh,list)
    local anim=valid(mesh) and mesh:GetAnimInstance()
    if not valid(anim) or not valid(anim.Montage_SetPlayRate) then return end
    local montage=valid(anim.GetCurrentActiveMontage) and anim:GetCurrentActiveMontage()
    if valid(montage) then anim:Montage_SetPlayRate(montage,RATE) end
    for i=1,list and #list or 0 do
        if valid(list[i]) then anim:Montage_SetPlayRate(list[i],RATE) end
    end
end

-- The game holsters the weapon before a held interaction and draws it
-- again afterwards. Only that animation plays faster. The evidence loop
-- that follows keeps its pace, because the game still counts the whole
-- hold and cancels the collection when the key is let go early.
local function holster(mesh)
    local anim=valid(mesh) and mesh:GetAnimInstance()
    if not valid(anim) or not valid(anim.GetCurrentActiveMontage) or not valid(anim.Montage_SetPlayRate) then return end
    local montage=anim:GetCurrentActiveMontage()
    if valid(montage) and name(montage):lower():find("holster",1,true) then anim:Montage_SetPlayRate(montage,RATE) end
end

-- The montages that exist, without a hole where one is missing, so the
-- count of the list stays right.
local function montages(...)
    local list,all={},table.pack(...)
    for i=1,all.n do
        local m=all[i]
        if valid(m) then list[#list+1]=m end
    end
    return list
end

-- The interaction playing on the officer. It names the animation each
-- character plays, and the game ends it only when both have finished.
local function pairing(player)
    for _,driver in ipairs(FindAllOf("PairedInteractionDriver") or {}) do
        if valid(driver) and same(driver.Driver,player) then return driver end
    end
end

-- The actor behind the interactable the officer is using.
local function facing(player)
    local comp=player.LastInteractableComponent
    if not valid(comp) then return end
    return comp:GetOwner()
end

local function arrest(player,cuffs)
    local driver=pairing(player)
    local data=valid(driver) and driver.InteractionData
    hasten(player.Mesh1P,montages(valid(cuffs) and cuffs.UseZipcuffs_1P,valid(data) and data.DriverMontage_FP))
    hasten(player.Mesh,montages(valid(cuffs) and cuffs.UseZipcuffs_3P,valid(data) and data.DriverMontage,
        valid(data) and data.SharedItemMontage))
    local slave=valid(driver) and driver.Slave or valid(cuffs) and cuffs.TargetedCharacter or facing(player)
    hasten(valid(slave) and slave.Mesh,montages(valid(data) and data.SlaveMontage,valid(data) and data.SharedItemMontage))
end

-- The items the officer carries, or nothing without an inventory.
local function carried(player)
    local inventory=player.InventoryComp
    local held=valid(inventory) and inventory.InventoryItems
    if type(held)=="table" then return held end
    return {}
end

function M:step(player,now)
    -- A prompt such as a door picks between opening and a slow push from
    -- the same held-use clock, so leave that clock alone in front of a door.
    if player.bHoldingUse==true and player.bLookingAtDoor~=true and number(player.HoldingUseTime) then
        player.HoldingUseTime=HELD
    end
    -- The lockpick and multitool count up to their operating time.
    local held=carried(player)
    local present,cuffs,operating={},nil,false
    for i=1,#held do
        local item=held[i]
        if valid(item) then
            if item.bOperating==true then
                operating=true
                finish(item,"CurrentOperatingTime","MaxOperatingTime")
            end
            if item:IsA(root.."Zipcuffs") then
                cuffs=cuffs or item
                present[item]=true
                shorten(self,item)
                -- A body waits on its confirm time.
                if item.bArresting==true then
                    finish(item.TargetedCharacter,"CurrentRagdollArrestConfirmTime","MaxRagdollArrestConfirmTime")
                    finish(player,"CurrentRagdollArrestConfirmTime","MaxRagdollArrestConfirmTime")
                end
            end
        end
    end
    -- Cuffs wait for the animation both characters play. The game holsters
    -- the weapon before an interaction and draws it again afterwards.
    if player.bIsPairedInteractionPlaying==true or (valid(cuffs) and cuffs.bArresting==true) then arrest(player,cuffs) end
    if player.bHoldingUse==true and player.bServerIsBlockingAnimationPlaying==true then
        holster(player.Mesh1P)
        holster(player.Mesh)
    end
    -- Cuffs that stay out of the inventory keep their own arrest time.
    for item,saved in pairs(self.cuffs) do
        if present[item] then
            saved.absent=nil
        else
            saved.absent=saved.absent or now
            if now-saved.absent>AWAY then
                self.cuffs[item]=nil
                restore(item,saved)
            end
        end
    end
end

-- The cuffs the officer carries. The game records them with the arrest.
function M.handcuffs(player)
    for _,item in ipairs(carried(player)) do
        if valid(item) and item:IsA(root.."Zipcuffs") then return item end
    end
end

-- IsArrested() alone stays false for a cuffed body.
local function arrested(a)
    return not valid(a) or a.bArrestComplete==true or a:IsArrested()==true or a.bArrestedAsRagdoll==true
        or a:IsArrestedAndDead()==true or a:IsArrestedAndIncapacitated()==true
end
local function down(a)
    return a:IsDeadOrUnconscious()==true or a:IsIncapacitated()==true or a:IsInRagdoll()==true
end

-- The game's own completion of an arrest for every surrendered character
-- in list, without the paired animation, so the officer is never locked.
-- With bodies, the unconscious and dead ones are cuffed as well. Each
-- result is checked; a character that is still free gets the arrest
-- started first and the completion again. Returns how many were cuffed,
-- how many qualified, and the step that worked.
function M.arrest(player,cuffs,list,bodies)
    local done,total,how=0,0,nil
    for _,a in ipairs(list) do
        if valid(a) and not arrested(a) and (a:IsArrestedOrSurrendered()==true or bodies and down(a)) then
            total=total+1
            local way="ArrestComplete"
            if valid(a.ArrestComplete) then a:ArrestComplete(player,cuffs) end
            if not arrested(a) and valid(a.Arrest) then
                a:Arrest(player)
                if valid(a.ArrestComplete) then a:ArrestComplete(player,cuffs) end
                way="Arrest, ArrestComplete"
            end
            if arrested(a) then done=done+1 how=how or way end
        end
    end
    return done,total,how
end

-- The game's own evidence pickup for every loose item in list, checked
-- with the eligibility the ESP and the recovery commands share. An item
-- that stays loose is collected as the pending evidence instead, and the
-- player controller's own command secures everything if items remain.
function M.secure(ctx,list,available)
    local player=ctx.player
    local done,total,how=0,0,nil
    for _,entry in ipairs(list) do
        local a=entry.actor
        if valid(a) and available(a) then
            total=total+1
            local way="PickupEvidence"
            if valid(player.PickupEvidence) then player:PickupEvidence(a) end
            if available(a) and valid(player.CollectPendingEvidence) then
                player.PendingEvidence=a
                player:CollectPendingEvidence()
                player.PendingEvidence=nil
                way="CollectPendingEvidence"
            end
            if not available(a) then done=done+1 how=how or way end
        end
    end
    local pc=ctx.pc
    if done<total and valid(pc) and valid(pc.SecureAllEvidence) then
        pc:SecureAllEvidence()
        local left=0
        for _,entry in ipairs(list) do
            if valid(entry.actor) and available(entry.actor) then left=left+1 end
        end
        if left<total-done then
            how=how and how.." + SecureAllEvidence" or "SecureAllEvidence"
            done=total-left
        end
    end
    return done,total,how
end

return M
