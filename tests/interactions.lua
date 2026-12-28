package.path="SoloKit/Scripts/?.lua;"..package.path
local fx=require("effects").new()
local Interactions=require("interactions")
local keys={}
for i,opt in ipairs(fx.options) do keys[opt.id]=i end
-- UE4SS returns an empty object, not nil, for a member that is missing or
-- null. It is truthy, reports itself invalid, and cannot be compared or
-- called. Items without a clock or a build without an API hand these back.
local empty=setmetatable({IsValid=function() return false end},{__name="TrivialObject",
    __index=function() return nil end,
    __call=function() error("attempt to call a userdata value") end,
    __lt=function() error("attempt to compare two TrivialObject values") end})
-- Member functions are callable objects too, so they pass the same check.
local function member(f)
    return setmetatable({IsValid=function() return true end},{__call=function(_,self,...) return f(self,...) end})
end
local function object(t)
    t.destroyed=false
    function t:IsValid() return not self.destroyed end
    function t:IsA() return false end
    function t:GetAddress() return self end
    function t:GetFName() return {ToString=function() return self.id or "object" end} end
    return setmetatable(t,{__index=function() return empty end})
end
-- ATool counts up while operating, and AZipcuffs points at the body it cuffs.
local function tool(limit)
    return object({bOperating=false,CurrentOperatingTime=0,MaxOperatingTime=limit})
end
-- An anim instance reports one running montage and remembers play rates.
local function skin(montage)
    local anim=object({montage=montage,played={}})
    anim.GetCurrentActiveMontage=member(function(self) return self.montage end)
    anim.Montage_SetPlayRate=member(function(self,m,r) assert(m~=empty) self.played[m]=r end)
    local mesh=object({anim=anim})
    function mesh:GetAnimInstance() return self.anim end
    return mesh,anim
end
local function montage(id) return object({id=id}) end
local zip1,zip3,holster=montage("zip1"),montage("zip3"),montage("fp_hk416_add_holster_Montage")
local fpMontage,tpMontage,slaveMontage,surrender=montage("fp"),montage("tp"),montage("slave"),montage("surrender")
-- The paired interaction names the animation each character plays. The
-- target is still in its surrender loop when the arrest starts.
local data=object({DriverMontage_FP=fpMontage,DriverMontage=tpMontage,SlaveMontage=slaveMontage})
local bodyMesh,bodyAnim=skin(surrender)
local torsoMesh,torsoAnim=skin(tpMontage)
local handsMesh,handsAnim=skin(fpMontage)
local body=object({Mesh=bodyMesh,CurrentRagdollArrestConfirmTime=0,MaxRagdollArrestConfirmTime=1.5})
local cuffs=object({bArresting=false,TargetedCharacter=body,ArrestTime=2.6,UseZipcuffs_1P=zip1,UseZipcuffs_3P=zip3})
function cuffs:IsA(path) return path=="/Script/ReadyOrNot.Zipcuffs" end
local pick,multi,gun=tool(4),tool(0),object({CurrentOperatingTime=.3,MaxOperatingTime=9,ArrestTime=1})
local inventory=object({InventoryItems={gun,pick,cuffs,multi}})
local player=object({InventoryComp=inventory,Mesh=torsoMesh,Mesh1P=handsMesh,
                     CurrentRagdollArrestConfirmTime=0,MaxRagdollArrestConfirmTime=1.5})
local driver=object({Driver=player,Slave=body,InteractionData=data})
local drivers={driver}
function FindAllOf(class) return class=="PairedInteractionDriver" and drivers or {} end
local function step(now) fx:step(player,now or 0) end

-- Off: the game keeps every clock and animation to itself.
player.bHoldingUse,player.HoldingUseTime,player.bServerIsBlockingAnimationPlaying=true,.02,true
handsAnim.montage=holster
pick.bOperating,pick.CurrentOperatingTime=true,.5
cuffs.bArresting=true
step()
assert(player.HoldingUseTime==.02 and pick.CurrentOperatingTime==.5 and cuffs.ArrestTime==2.6)
assert(not next(torsoAnim.played) and not next(handsAnim.played) and not next(bodyAnim.played))
assert(fx:toggle(keys.instant)=="Instant Interactions on")

-- On: every clock in use finishes at once. A rifle without a tool clock
-- must not trip the rule, and only the cuffs' own arrest time is shortened.
step()
assert(player.HoldingUseTime==60 and pick.CurrentOperatingTime==4)
assert(gun.CurrentOperatingTime==.3 and gun.ArrestTime==1 and not fx.holds.cuffs[gun])
assert(cuffs.ArrestTime==.05 and fx.holds.cuffs[cuffs].original==2.6)
assert(body.CurrentRagdollArrestConfirmTime==1.5 and player.CurrentRagdollArrestConfirmTime==1.5)
-- Every character runs its animation faster, and the slave's named
-- animation is sped even though the target is still in another loop.
assert(handsAnim.played[fpMontage]==10 and handsAnim.played[zip1]==10 and handsAnim.played[holster]==10)
assert(torsoAnim.played[tpMontage]==10 and torsoAnim.played[zip3]==10 and not torsoAnim.played[slaveMontage])
assert(bodyAnim.played[surrender]==10 and bodyAnim.played[slaveMontage]==10 and not bodyAnim.played[zip3])
print("OK - hold clock, tools, the cuffs' arrest time and every animation of the arrest")

-- The cuffs are applied before the interaction ends. Keep speeding the
-- target until the game closes the paired interaction.
cuffs.bArresting,player.bIsPairedInteractionPlaying=false,true
body.CurrentRagdollArrestConfirmTime=.2
bodyAnim.played[slaveMontage]=nil
step()
assert(bodyAnim.played[slaveMontage]==10 and body.CurrentRagdollArrestConfirmTime==.2)
-- Without a live interaction, the cuffs' own target is used instead.
drivers={}
bodyAnim.played={}
step()
assert(bodyAnim.played[surrender]==10 and not bodyAnim.played[slaveMontage])
drivers={driver}
-- Without cuffs in reach, the live interaction alone is enough.
inventory.InventoryItems={gun,pick,multi}
handsAnim.played={}
step()
assert(handsAnim.played[fpMontage]==10 and cuffs.ArrestTime==.05)
inventory.InventoryItems={gun,pick,cuffs,multi}
player.bIsPairedInteractionPlaying=false

-- The game holsters the weapon before an interaction. Only a blocking
-- animation while the use key is held plays faster, and only a holster:
-- the evidence loop that follows must keep its pace, since the game still
-- counts the whole hold and cancels the collection when the key goes early.
player.bServerIsBlockingAnimationPlaying=false
handsAnim.montage,player.bHoldingUse=holster,false
handsAnim.played={}
step()
assert(not handsAnim.played[holster] and player.HoldingUseTime==60)
player.bHoldingUse=true
step()
assert(not handsAnim.played[holster],"An ordinary animation keeps its speed")
player.bServerIsBlockingAnimationPlaying=true
step()
assert(handsAnim.played[holster]==10)
local loop=montage("fp_weapon_clearing_loop_Montage")
handsAnim.played,handsAnim.montage={},loop
torsoAnim.montage=montage("tp_swt_stand_evidence_collecting_Montage")
step()
assert(not handsAnim.played[loop] and not torsoAnim.played[torsoAnim.montage],"The evidence animations keep their pace")
print("OK - the target keeps speeding until the interaction closes, and only the holster before an interaction plays faster")

-- The game's own hold clock is pushed past any prompt. A door in front of
-- the player keeps the clock, because it chooses open or slow push by it.
player.HoldingUseTime=.04
step()
assert(player.HoldingUseTime==60,"A clock the game keeps counting must be pushed again")
player.bLookingAtDoor,player.HoldingUseTime=true,.3
step()
assert(player.HoldingUseTime==.3)
player.bLookingAtDoor,player.bHoldingUse=false,false
player.HoldingUseTime=0
step()
assert(player.HoldingUseTime==0,"Releasing the key must leave the clock alone")

-- Only a tool that is operating moves. A tool with no limit stays put.
assert(gun.CurrentOperatingTime==.3)
pick.bOperating,pick.CurrentOperatingTime=false,.25
step()
assert(pick.CurrentOperatingTime==.25)
multi.bOperating,multi.CurrentOperatingTime=true,0
step()
assert(multi.CurrentOperatingTime==0)
gun.bOperating=true
step()
assert(gun.CurrentOperatingTime==9)

-- The game writes its own arrest time again when an arrest begins. The
-- cuffs are shortened again, and the new value is the one to put back.
cuffs.ArrestTime=2.6
step()
assert(cuffs.ArrestTime==.05 and fx.holds.cuffs[cuffs].original==2.6)
cuffs.ArrestTime=3
step()
assert(cuffs.ArrestTime==.05 and fx.holds.cuffs[cuffs].original==3)
-- Cuffs that stay out of the inventory get their time back, and a pair
-- that is already quick is left alone.
inventory.InventoryItems={gun,pick,multi}
step(1)
step(2.5)
assert(cuffs.ArrestTime==.05,"Cuffs in use leave the list for a moment")
step(3.1)
assert(cuffs.ArrestTime==3 and not fx.holds.cuffs[cuffs])
local quick=object({bArresting=false,TargetedCharacter=body,ArrestTime=.01})
function quick:IsA(path) return path=="/Script/ReadyOrNot.Zipcuffs" end
inventory.InventoryItems={gun,pick,cuffs,quick,multi}
step(3.2)
assert(cuffs.ArrestTime==.05 and quick.ArrestTime==.01 and not fx.holds.cuffs[quick])
print("OK - rewritten arrest times, cuffs in use and already quick cuffs")

-- Off again, the game resumes every count by itself.
assert(fx:toggle(keys.instant)=="Instant Interactions off")
pick.bOperating,pick.CurrentOperatingTime=true,.1
player.bHoldingUse,player.HoldingUseTime=true,.02
handsAnim.played={}
step(4)
assert(pick.CurrentOperatingTime==.1 and player.HoldingUseTime==.02 and not next(handsAnim.played))
assert(cuffs.ArrestTime==3 and not fx.holds)
fx:toggle(keys.instant)
step(5)
assert(cuffs.ArrestTime==.05 and fx.holds.cuffs[cuffs].original==3)
cuffs.ArrestTime=1.2
fx:reset()
assert(not fx.instant and not fx.holds and cuffs.ArrestTime==1.2)
-- Reset also forgets cuffs the game has since destroyed.
fx:toggle(keys.instant)
step(6)
assert(cuffs.ArrestTime==.05 and fx.holds.cuffs[cuffs].original==1.2)
cuffs.destroyed=true
fx:reset()
assert(not fx.holds)

-- A build without any of these clocks or montage functions leaves the
-- option inert, not an error. Empty objects stand in for each missing member.
local bare=object({})
fx:toggle(keys.instant)
fx:step(bare,7)
cuffs.destroyed=false
local old=object({anim=object({})})
function old:GetAnimInstance() return self.anim end
body.Mesh,player.Mesh,player.Mesh1P=old,old,old
player.bIsPairedInteractionPlaying=true
cuffs.bArresting=true
step(9)
assert(cuffs.ArrestTime==.05)
inventory.destroyed=true
fx:step(player,10)
fx:reset()
print("OK - toggle off, reset, missing clocks, missing montage functions and a lost inventory")

-- Auto arrest runs the game's own completion. A character reports its
-- state the way the game does: a cuffed body may keep IsArrested() false.
local function npc(t)
    local a=object(t)
    function a:IsArrested() return self.bArrestComplete==true end
    function a:IsArrestedAndDead() return false end
    function a:IsArrestedAndIncapacitated() return false end
    function a:IsArrestedOrSurrendered() return self.surrendered==true end
    function a:IsDeadOrUnconscious() return self.dead==true end
    function a:IsIncapacitated() return self.incapacitated==true end
    function a:IsInRagdoll() return self.ragdoll==true end
    a.calls={}
    a.ArrestComplete=member(function(self,by,c)
        self.calls[#self.calls+1]="complete"
        if self.refuses==true and #self.calls==1 then return end
        assert(by==player and c==cuffs,"The cuffs go with the arrest")
        self.bArrestComplete=true
    end)
    a.Arrest=member(function(self,by) self.calls[#self.calls+1]="arrest" end)
    return a
end
inventory.destroyed=false
local standing=npc({surrendered=true})
local stubborn=npc({surrendered=true,refuses=true})
local active=npc({})
local corpse=npc({dead=true,ragdoll=true})
local cuffed=npc({surrendered=true,bArrestComplete=true})
local done,total,how=Interactions.arrest(player,cuffs,{standing,stubborn,active,corpse,cuffed},true)
assert(done==3 and total==3 and how=="ArrestComplete")
assert(#standing.calls==1 and standing.calls[1]=="complete","A surrendered character is completed at once")
assert(table.concat(stubborn.calls,",")=="complete,arrest,complete","A character that stays free gets the arrest started first")
assert(#active.calls==0 and active.bArrestComplete~=true,"A suspect that has not surrendered is left alone")
assert(corpse.bArrestComplete,"A body is cuffed with the suspects")
assert(#cuffed.calls==0,"A character already cuffed is skipped")
done,total,how=Interactions.arrest(player,cuffs,{standing,stubborn,active,corpse,cuffed},false)
assert(done==0 and total==0 and how==nil,"Civilians count only those still free and surrendered")
local civilian=npc({surrendered=true})
local deadCivilian=npc({dead=true})
done,total,how=Interactions.arrest(player,cuffs,{civilian,deadCivilian},false)
assert(done==1 and total==1 and how=="ArrestComplete" and deadCivilian.bArrestComplete~=true)
-- The step that worked is the first one the game accepted.
local later=npc({surrendered=true})
later.ArrestComplete=member(function(self)
    self.calls[#self.calls+1]="complete"
    if #self.calls==1 then return end
    self.bArrestComplete=true
end)
done,total,how=Interactions.arrest(player,cuffs,{later},true)
assert(done==1 and how=="Arrest, ArrestComplete")
-- A build without these functions refuses everyone without an error.
local oldNpc=object({surrendered=true})
oldNpc.IsArrestedOrSurrendered=function() return true end
oldNpc.IsArrestedAndDead=function() return false end
oldNpc.IsArrestedAndIncapacitated=function() return false end
oldNpc.IsArrested=function() return false end
oldNpc.IsDeadOrUnconscious=function() return false end
done,total,how=Interactions.arrest(player,cuffs,{oldNpc},true)
assert(done==0 and total==1 and how==nil,"Without the game's functions nobody is cuffed, and nothing breaks")
print("OK - auto arrest completes surrendered characters and bodies, starts a refused arrest, skips the rest")

-- The cuffs come from the officer's own inventory.
inventory.InventoryItems={gun,pick,cuffs,multi}
assert(Interactions.handcuffs(player)==cuffs)
inventory.InventoryItems={gun,pick,multi}
assert(Interactions.handcuffs(player)==nil)
inventory.InventoryItems={gun,object({destroyed=true}),cuffs}
assert(Interactions.handcuffs(player)==cuffs)

-- Auto secure picks up every loose item and checks each one. An item the
-- pickup leaves behind is collected as the pending evidence, and the
-- player controller's own command secures the rest.
local secured={}
local function available(a) return not secured[a] end
local rifle,stash,knife=object({}),object({}),object({})
player.PickupEvidence=member(function(self,a) if a~=stash then secured[a]=true end end)
player.CollectPendingEvidence=member(function(self) secured[self.PendingEvidence]=true self.collected=self.collected+1 end)
player.collected=0
local pc=object({})
pc.SecureAllEvidence=member(function(self) self.run=self.run+1 secured[rifle]=true secured[stash]=true secured[knife]=true end)
pc.run=0
local ctx={player=player,pc=pc}
local gone=object({})
secured[gone]=true
done,total,how=Interactions.secure(ctx,{{actor=rifle},{actor=stash},{actor=gone}},available)
assert(done==2 and total==2 and how=="PickupEvidence" and player.collected==1 and pc.run==0)
assert(player.PendingEvidence:IsValid()==false,"The pending evidence is cleared again")
-- Without the per-item functions, the player controller secures everything.
secured={}
player.PickupEvidence,player.CollectPendingEvidence=nil,nil
done,total,how=Interactions.secure(ctx,{{actor=rifle},{actor=stash},{actor=knife}},available)
assert(done==3 and total==3 and how=="SecureAllEvidence" and pc.run==1)
-- A character function that works for some items keeps the credit.
secured={}; secured[rifle]=true
player.PickupEvidence=member(function(self,a) if a==knife then secured[a]=true end end)
done,total,how=Interactions.secure(ctx,{{actor=rifle},{actor=stash},{actor=knife}},available)
assert(done==2 and total==2 and how=="PickupEvidence + SecureAllEvidence")
-- Without the controller command, a refused item stays refused.
secured={}; secured[knife]=true
player.PickupEvidence=nil
done,total,how=Interactions.secure({player=player,pc=object({})},{{actor=stash},{actor=knife}},available)
assert(done==0 and total==1 and how==nil)
-- An item that was picked up or destroyed meanwhile is not counted.
secured={}
local lost=object({})
lost.destroyed=true
done,total,how=Interactions.secure(ctx,{{actor=lost},{},{actor=knife}},available)
assert(done==1 and total==1)
print("OK - auto secure picks up loose evidence, falls back to the pending evidence and the controller command")
