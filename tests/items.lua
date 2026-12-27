package.path="SoloKit/Scripts/?.lua;"..package.path
local pools={}
package.loaded.actors=function(_,name) return pools[name] or {} end
local items=require("items")
local function valid() return true end
local function address(self) return self end
local function noop() end
function FName(s) return s end

local ctx={player={CapsuleComponent={}},pc={},system={}}
function ctx.player:K2_GetActorLocation() return {X=10,Y=20,Z=100} end
function ctx.player.CapsuleComponent:GetScaledCapsuleHalfHeight() return 90 end
function ctx.pc:GetControlRotation() return {Yaw=0} end
function ctx.system:LineTraceSingle(_,start,finish,_,_,_,_,hit)
    if self.blocked then return false end
    if finish.Z<0 then
        hit.ImpactPoint={Z=10}
        hit.ImpactNormal={Z=1}
        return true
    end
    -- The forward slot is behind a wall.
    return finish.X>120
end

local function actor(id)
    local a={id=id,RootComponent={IsValid=valid,GetAddress=address}}
    function a:GetClass() return self end
    function a:GetFName() return self end
    function a:ToString() return self.id end
    function a:GetOwner() return self.owner end
    function a:GetAttachParentActor() return self.parent end
    function a:K2_SetActorLocation(pos,sweep,_,teleport)
        assert(not sweep and teleport)
        if self.fixed then return false end
        self.pos=pos
        return true
    end
    function a:K2_GetActorLocation() return self.pos end
    return a
end

local function item(id,kind)
    local a=actor(id)
    a.ItemType=kind
    function a:IsA(class) return class=="/Script/ReadyOrNot.BaseWeapon" end
    local ev={IsValid=valid,state=0}
    function ev:GetEvidenceState() return self.state end
    function ev:IsBeingCollected() return self.busy end
    function ev:IsEvidenceCollected() return self.collected end
    function ev:CanBeCollected() return not self.unavailable end
    a.EvidenceComponent=ev
    return a
end
local function mesh()
    local m={IsValid=valid,GetAddress=address,pos={X=0,Y=0,Z=-5000},GetAttachParent=noop,IsSimulatingPhysics=valid}
    function m:K2_SetWorldLocation(pos,sweep,_,teleport)
        assert(not sweep and teleport)
        self.pos=pos
    end
    function m:K2_GetComponentLocation() return self.pos end
    function m:SetPhysicsLinearVelocity(v,add,bone)
        assert(v.Z==0 and not add and bone=="None")
        self.stopped=true
    end
    function m:SetPhysicsAngularVelocityInDegrees(v) self.rotation=v end
    function m:PutRigidBodyToSleep() self.asleep=true end
    return m
end

local rifle,knife=item("Rifle",1),item("Melee_Knife_C",10)
rifle.ItemMesh=mesh()
knife.ItemMesh=mesh()
local pistol=item("Pistol",6)
pistol.EvidenceComponent.state=3
pools.BaseItem={rifle,pistol,knife}
local glock=item("BP_Evidence_Glock_C")
glock.StaticMesh=mesh()
glock.StaticMesh.StaticMesh={IsValid=valid}
local unrelated=item("BP_Evidence_StaffList_C")
local blade=item("BP_Evidence_Knife_C")
local named=item("GenericEvidenceActor_C")
named.EvidenceName={ToString=function() return "Kitchen knife" end}
local drugs=item("BP_Evidence_Drugs_C")
pools.EvidenceActor={glock,unrelated,blade,named,drugs}
local exclusions={
    function(a) a.bHidden=true end,
    function(a) a.bDropping=true end,
    function(a) a.bInInventory=true end,
    function(a) a.owner=a.RootComponent end,
    function(a) a.parent=a.RootComponent end,
    function(a) a.EvidenceComponent.state=1 end,
    function(a) a.EvidenceComponent.state=2 end,
    function(a) a.EvidenceComponent.busy=true end,
    function(a) a.EvidenceComponent.collected=true end,
    function(a) a.EvidenceComponent.unavailable=true end,
    function(a) a.EvidenceComponent.bEvidenceExtracted=true end,
    function(a) a.EvidenceComponent=nil end,
}
for _,exclude in ipairs(exclusions) do
    local a=item("Rifle",1)
    exclude(a)
    table.insert(pools.BaseItem,a)
end
local report=actor("BP_ReportableActor_Meth_Contraband_C")
report.bReportableEnabled=true
function report:ActorHasTag(t) return t=="store" end
local other=actor("BP_ReportableActor_Meth_IncapacitatedMinor_C")
other.bReportableEnabled=true
other.ActorHasTag=report.ActorHasTag
local task={ReportTag="store"}
function task:IsObjectiveInProgress() return not self.done end
pools.ReportableActor={report,other}
pools.ReportReportableByTag={task}

local n,total=items.gather(ctx,true)
assert(n==6 and total==6 and rifle.pos.X<=120 and pistol.pos and glock.pos)
assert(rifle.ItemMesh.stopped and rifle.ItemMesh.rotation.X==0 and rifle.ItemMesh.pos.Z==45)
assert(glock.StaticMesh.asleep and glock.StaticMesh.pos.Z==14 and not rifle.ItemMesh.asleep)
assert(rifle.pos.Y~=pistol.pos.Y and knife.pos and knife.ItemMesh.stopped and not report.pos)
assert(blade.pos and named.pos and not drugs.pos and not unrelated.pos)
local knifePos,bladePos,namedPos=knife.pos,blade.pos,named.pos
n,total=items.gather(ctx,false)
assert(n==2 and total==2 and drugs.pos and report.pos and not other.pos and not unrelated.pos)
assert(knife.pos==knifePos and blade.pos==bladePos and named.pos==namedPos)
for i=4,#pools.BaseItem do assert(not pools.BaseItem[i].pos) end
task.done=true
drugs.EvidenceComponent.collected=true
knife.EvidenceComponent.collected=true
n,total=items.gather(ctx,false)
assert(n==0 and total==0)
ctx.system.blocked=true
n,total=items.gather(ctx,true)
assert(n==0 and total==5)
print("OK - dropped weapons, melee and evidence knives, detached meshes, contraband and floor checks")
