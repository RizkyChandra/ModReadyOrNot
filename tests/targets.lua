-- Run from the project root with lua tests/targets.lua.
package.path="SoloKit/Scripts/?.lua;"..package.path
local mission={}
package.loaded.cover={check=function(_,_,_,a)
    return {canAim=not a.blocked or a.thin,walls=a.blocked and 1 or 0}
end}
local squad={}
package.loaded.actors=function(_,class)
    if class=="ReadyOrNotCharacter" then return squad end
    assert(class=="SuspectCharacter")
    return mission
end
local T = dofile("SoloKit/Scripts/targets.lua")
local world = {GetAddress=function() return 1 end}
local function pawn(id, x, y, isCivilian)
    local a = {Mesh={}, id=id, civ=isCivilian}
    function a:IsValid() return true end
    function a:GetWorld() return world end
    function a:IsPlayerControlled() return self.controlled end
    function a:IsLocallyControlled() return self.own end
    function a:IsOnSWATTeam() return self.swat end
    function a:IsDeadOrUnconscious() return self.dead end
    function a:IsIncapacitated() return self.down end
    function a:IsArrested() return self.cuffed end
    function a:IsBeingArrested() return self.busy end
    function a:IsArrestedOrSurrendered() return self.surrender end
    function a:IsSuspect() return not self.civ end
    function a:IsCivilian() return self.civ end
    function a:GetAddress() return self.id end
    function a.Mesh:IsValid() return true end
    function a.Mesh:GetBoneIndex() return 1 end
    function a.Mesh:GetSocketLocation(name)
        return {X=x,Y=y,Z=({Head=10,head_end=30,spine_3=0,pelvis=-20,calf_LE=-50})[name]}
    end
    return a
end
function FName(s) return s end
local near, center, far, civ = pawn(1,100,5),pawn(2,300,4),pawn(3,200,200),pawn(4,10,0,true)
local suspects = {near,center,far,civ}
function FindAllOf() return suspects end
local ctx = {world=world, pc={}, cam={}, math={}, system={}, player={}}
function ctx.cam:GetCameraLocation() return {X=0,Y=0,Z=0} end
function ctx.cam:GetCameraRotation() return {} end
function ctx.math:GetForwardVector() return {X=1,Y=0,Z=0} end
function ctx.math:FindLookAtRotation(_,point) return point end
function ctx.pc:SetControlRotation(rot) self.rot=rot end
assert(#T.list(ctx,1)==3 and #T.list(ctx,2)==1)
-- Allies come from the game's own team: SWAT AI and co-op officers, downed
-- ones included, never the local officer, a suspect or a hidden actor.
local mate,guest,mine,foe=pawn(5,0,0),pawn(6,0,0),pawn(7,0,0),pawn(8,0,0)
mate.swat=true
guest.swat,guest.down=true,true
mine.swat,mine.own=true,true
local hidden=pawn(9,0,0)
hidden.swat,hidden.bHidden=true,true
squad={mate,guest,mine,foe,hidden}
local allies=T.list(ctx,3)
assert(#allies==2 and allies[1]==mate and allies[2]==guest)
local function aim(lock)
    ctx.pc.rot=nil
    return T.aim(ctx,T.list(ctx,1),2,lock,18)
end
assert(aim()==2 and ctx.pc.rot.X==300)
assert(aim(1)==1)
near.blocked=true
assert(aim(1)==2)
near.thin=true
local id,path=aim(1)
assert(id==1 and path.canAim and path.walls==1)
near.thin=false
center.surrender=true
id,path=aim()
assert(not id and not ctx.pc.rot and path.walls==1 and not path.canAim)
-- Surrendered suspects stay eligible only when the player opts them in,
-- and an arrested suspect never qualifies.
id,path=T.aim(ctx,T.list(ctx,1),2,nil,18,true)
assert(id==2 and ctx.pc.rot.X==300)
center.cuffed=true
assert(not T.aim(ctx,T.list(ctx,1),2,nil,18,true))
center.cuffed,center.surrender=false,false
for _,field in ipairs({"controlled","cuffed","busy","dead","down","bHidden"}) do
    center[field]=true
    assert(not aim())
    center[field]=false
end
for i,z in ipairs({17.2,0,-20,-50}) do
    assert(math.abs(T.point(center,i).Z-z)<.001)
end
print("OK - target selection, obstacles, angles, locking, and all four aim points")
function center:Surrender() self.surrender=true end
function near:Surrender() self.surrender=true end
function far:Surrender() self.surrender=true end
function civ:Surrender() self.surrender=true end
near.cuffed=true
local n,total=T.surrender(ctx)
assert(n==3 and total==3 and not near.surrender)
assert(civ.surrender and center.surrender and far.surrender)
print("OK - both groups surrender and cuffed characters are unaffected")

-- F9 must find every uncuffed suspect, including a body with no controller.
local capsule={GetScaledCapsuleHalfHeight=function() return 90 end}
ctx.player.CapsuleComponent=capsule
function ctx.player:K2_GetActorLocation() return {X=0,Y=0,Z=90} end
function ctx.pc:GetControlRotation() return {Yaw=0} end
function ctx.system:LineTraceSingle(_,_,to,_,_,_,_,hit)
    if to.Z<0 then
        hit.ImpactPoint={Z=0}
        hit.ImpactNormal={Z=1}
        return true
    end
    return false
end
local function suspect(flags)
    local a=pawn(#mission+10,0,0)
    for k,v in pairs(flags) do a[k]=v end
    a.CapsuleComponent=capsule
    function a:IsArrestedAndDead() return self.cuffedDead end
    function a:IsArrestedAndIncapacitated() return self.cuffedDown end
    function a:IsInRagdoll() return self.ragdoll end
    function a:K2_GetActorLocation() return {X=5100,Y=180,Z=560} end
    function a:K2_GetActorRotation() return {Yaw=77} end
    function a:K2_TeleportTo(pos,angle)
        if self.blocked then return false end
        self.dest,self.angle=pos,angle
        return true
    end
    function a.Mesh:GetSocketLocation() return {X=5150,Y=150,Z=485} end
    function a.Mesh:GetAttachParent() if not a.detached then return a end end
    function a.Mesh:K2_GetComponentLocation() return {X=5100,Y=180,Z=470} end
    function a.Mesh:K2_SetWorldLocation(pos,_,_,teleport) assert(teleport) self.dest=pos end
    function a.Mesh:IsSimulatingPhysics() return true end
    function a.Mesh:SetAllPhysicsLinearVelocity(v) self.stopped=v.X==0 end
    function a.Mesh:SetAllPhysicsAngularVelocityInDegrees(v) self.spin=v.Z end
    mission[#mission+1]=a
    return a
end

local standing=suspect({})
local yielded=suspect({surrender=true})
local down=suspect({down=true,ragdoll=true})
local unconscious=suspect({dead=true})
local dead=suspect({dead=true,ragdoll=true,detached=true})
for _,flag in ipairs({"busy","cuffed","cuffedDown","cuffedDead","bArrestComplete",
                       "bArrestedAsRagdoll","bHidden","controlled","civ"}) do
    suspect({[flag]=true})
end
local function held(kind)
    return {ItemType=kind,bInInventory=true,bHidden=true,IsValid=function() return true end,
        IsA=function(_,class) return class=="/Script/ReadyOrNot.BaseWeapon" end}
end
for _,a in ipairs(mission) do
    local inv={InventoryItems={held(2)},IsValid=function() return true end}
    a.InventoryComp=inv
    function inv:ThrowAllWeapons()
        self.calls=(self.calls or 0)+1
        if not self.blocked then self.InventoryItems={} end
    end
end
yielded.InventoryComp.InventoryItems={held(6),held(10)}
down.InventoryComp.InventoryItems={held(10)}
unconscious.InventoryComp.InventoryItems={held(13)}
dead.InventoryComp=nil
standing.InventoryComp.blocked=true
local dropped,armed,unknown=T.disarm(ctx)
assert(dropped==2 and armed==3 and unknown==1)
assert(yielded.surrender and not standing.surrender and down.down)
assert(yielded.InventoryComp.calls==1 and down.InventoryComp.calls==1)
assert(not unconscious.InventoryComp.calls)
for i=6,#mission do assert(not mission[i].InventoryComp.calls) end
standing.InventoryComp.blocked=false
dropped,armed,unknown=T.disarm(ctx)
assert(dropped==1 and armed==1 and unknown==1 and standing.InventoryComp.calls==2)
assert(yielded.InventoryComp.calls==1 and down.InventoryComp.calls==1)
print("OK - disarm uncuffed suspects, hidden weapons, partial drops, unknown inventories and repeated use")
local moved,eligible=T.gather(ctx,1)
assert(moved==5 and eligible==5)
assert(standing.dest and yielded.dest and unconscious.dest)
assert(down.angle.Yaw==77 and down.dest.Z==95 and down.Mesh.stopped and down.Mesh.spin==0)
assert(dead.dead and dead.dest and dead.Mesh.dest.Z==5)
for i=6,#mission do assert(not mission[i].dest) end
local previous=dead.dest
dead.cuffedDead=true
down.cuffedDown=true
moved,eligible=T.gather(ctx,1)
assert(moved==3 and eligible==3 and dead.dest==previous)
assert(not T.active(down) and not T.active(dead))
mission={}
suspect({blocked=true})
local reachable=suspect({})
moved,eligible=T.gather(ctx,1)
assert(moved==1 and eligible==2 and reachable.dest)
print("OK - F9 includes live, surrendered, downed and dead suspects and skips cuffed bodies")
-- F7 brings over the conscious civilians, and first of all the ones who are
-- cuffed already and still wait for their report, such as hostages. A
-- reported hostage, a dead one and a hidden one stay where they are.
local function civilian(id,flags)
    local a=pawn(id,0,0,true)
    for k,v in pairs(flags or {}) do a[k]=v end
    a.CapsuleComponent=capsule
    function a:K2_TeleportTo(pos,angle) self.dest,self.angle=pos,angle return true end
    return a
end
local walking=civilian(30)
local hostage=civilian(31,{cuffed=true})
local hostage2=civilian(32,{bArrestComplete=true})
local reported=civilian(33,{cuffed=true,bHasBeenReported=true})
local body=civilian(34,{cuffed=true,dead=true})
local hidden=civilian(35,{cuffed=true,bHidden=true})
suspects={walking,hostage,hostage2,reported,body,hidden}
local moved,eligible=T.gather(ctx,2)
assert(moved==3 and eligible==3,"Cuffed civilians still waiting for their report come along")
assert(hostage.dest and hostage2.dest and walking.dest and not reported.dest and not body.dest and not hidden.dest)
-- The hostages are placed first, so the first one gets the slot in front
-- of the officer, and all of them share the nearest ring.
local function range(a) return math.sqrt(a.dest.X^2+a.dest.Y^2) end
assert(hostage.dest.Y==0 and hostage.dest.X>0 and math.abs(range(hostage)-range(walking))<.001)
hostage.bHasBeenReported=true
moved,eligible=T.gather(ctx,2)
assert(moved==2 and eligible==2,"A reported hostage stays where it is")
print("OK - F7 brings over civilians cuffed from the start who still need their report")
