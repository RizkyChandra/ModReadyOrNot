package.path="SoloKit/Scripts/?.lua;"..package.path
local ctx={world={},now=0}
local pools, scans = {},0
local root = "/Script/ReadyOrNot."
local function actor(class,t)
    local k=root..class
    pools[k]=pools[k] or {}
    local list=pools[k]
    list[#list+1]={get=function() return t end}
    t.RootComponent={IsValid=function() return true end}
    function t:IsValid() return not self.invalid end
    function t:GetAddress() return self end
    function t:CanReportNow() return not self.blocked and not self.bHasBeenReported end
    function t:HasBeenReported() return self.bHasBeenReported or self.groupReported end
    function t:IsA(name) return name==root.."BaseWeapon" and self.ItemType==10 end
    function t:GetOwner() return self.owner end
    function t:GetAttachParentActor() return self.parent end
    function t:GetClass() return self end
    function t:GetFName() return self end
    function t:ToString() return self.id or class end
    function t:ActorHasTag(tag) return self.tag==tag end
    return t
end
function StaticFindObject(name) return name end
local game={}
function game:GetAllActorsOfClass(world,name,result)
    assert(world==ctx.world)
    scans=scans+1
    for i,a in ipairs(pools[name] or {}) do result[i]=a end
end
package.loaded.UEHelpers={GetGameplayStatics=function() return game end}
local objectives=dofile("SoloKit/Scripts/objectives.lua")
local function text(s) return {ToString=function() return s end} end
local function task(kind,title,properties)
    local t=actor("Objective",properties or {})
    function t:IsObjectiveInProgress() return not self.done end
    function t:IsA(class) return class==root..kind end
    function t:GetFormattedName() return text(title) end
    return t
end

task("BringOrderToChaos","Bring Order to Chaos")
local main=task("ReportReportableByTag","Find the Store Manager",{ReportTag="manager"})
local soft=task("ReportReportableByTag","Reported Veteran",{ReportTag="veteran",
    bHiddenObjective=true,bAllowCompletionWhileHidden=true})
local manager=actor("ReportableActor",{tag="manager",bReportableEnabled=true})
local veteran=actor("ReportableActor",{tag="veteran",bReportableEnabled=true,ReportableName=text("Veteran")})
actor("ReportableActor",{tag="veteran",bReportableEnabled=false})
local loose=actor("ReportableActor",{tag="unused",bReportableEnabled=true,ReportableName=text("Hidden documents")})
actor("ReportableActor",{bReportableEnabled=true,blocked=true})
actor("ReportableActor",{bReportableEnabled=true,bHidden=true})
actor("ReportableActor",{tag="manager",bReportableEnabled=true,bHasBeenReported=true})
local hud={}
local result=objectives.list(ctx,hud)
assert(#result==3 and result[1].actor==manager and result[1].name=="Find the Store Manager")
assert(result[2].actor==veteran and result[2].soft and result[2].name=="Veteran")
assert(result[3].actor==loose and result[3].report and result[3].soft==nil and result[3].name=="Hidden documents")
local count=scans
ctx.now=.1
assert(objectives.list(ctx,hud)==result and scans==count)
main.done=true
veteran.bHasBeenReported=true
loose.bHasBeenReported=true
ctx.now=.5
assert(#objectives.list(ctx,hud)==0)
soft.bAllowCompletionWhileHidden=false
veteran.bHasBeenReported=false
local function component()
    local ev={state=0}
    function ev:IsValid() return true end
    function ev:IsEvidenceCollected() return self.done end
    function ev:IsBeingCollected() return self.busy end
    function ev:GetEvidenceState() return self.state end
    function ev:CanBeCollected() return not self.disabled end
    return ev
end
local evidence=component()
local pickup=actor("EvidenceActor",{tag="drive",EvidenceComponent=evidence})
task("PickupEvidenceByTag","Collect drive",{EvidenceTag="drive"})
local suspect=actor("SuspectCharacter",{})
task("NeutralizeSuspectByTag","Arrest Michael",{suspect=suspect})
local bomb=actor("BombActor",{state=1,GetBombState=function(t) return t.state end})
task("DefuseBombThreats","Defuse bombs")
ctx.now=1
result=objectives.list(ctx,hud)
assert(#result==3 and result[1].actor==pickup and result[2].actor==suspect and result[3].actor==bomb)
bomb.state=2
suspect.invalid=true
evidence.done=true
ctx.now=1.5
assert(#objectives.list(ctx,hud)==0)
print("OK - active tasks, hidden reports, evidence, bomb state, moving targets, and scan caching")

local patient=actor("IncapacitatedHuman",{ReportInteractableComponent=manager.RootComponent})
local group=actor("IncapacitatedHuman",{bIsInGroup=true,bIsMasterOfGroup=true,bIsDead=true})
actor("IncapacitatedHuman",{bIsInGroup=true,MasterHumanInGroup=group})
actor("IncapacitatedHuman",{groupReported=true})
actor("IncapacitatedHuman",{bHasBeenReported=true})
local function npc(fields)
    local a=actor("CyberneticCharacter",fields)
    function a:IsPlayerControlled() return self.controlled end
    function a:IsDeadNotUnconscious() return self.dead end
    function a:IsIncapacitated() return self.down end
    function a:IsUnconsciousNotDead() return self.unconscious end
    function a:IsCivilian() return self.civilian end
    function a:IsSuspect() return not self.civilian end
    return a
end
function FName(name) return name end
local mesh={IsValid=function() return true end,GetBoneIndex=function(_,bone) return bone=="pelvis" and 1 or -1 end}
local fallen=npc({dead=true,bArrestComplete=true,Mesh=mesh})
local down=npc({down=true,civilian=true})
local unconscious=npc({unconscious=true})
npc({down=true,bHasBeenReported=true})
npc({dead=true,controlled=true})
npc({dead=true,bHidden=true})
npc({blocked=true})
ctx.now=1.87
result=objectives.list(ctx,hud)
local reports={}
for _,goal in ipairs(result) do
    assert(goal.report and goal.soft==nil)
    reports[goal.actor]=goal
end
assert(#result==5 and reports[patient].mesh==patient.ReportInteractableComponent and reports[group])
assert(reports[fallen].name=="Dead suspect" and reports[down].name=="Incapacitated civilian")
assert(reports[fallen].mesh==mesh and reports[fallen].bone=="pelvis")
assert(reports[unconscious].name=="Unconscious suspect")
patient.bHasBeenReported,group.groupReported,fallen.bHasBeenReported=true,true,true
down.blocked,unconscious.bHasBeenReported=true,true
hud.goals=nil
assert(#objectives.list(ctx,hud)==0)
hud.goals=nil
print("OK - standalone reports, grouped casualties, downed NPCs and cuff-independent report state")

local cache=actor("ItemCacheActor",{id="BP_WeaponCache_SmallCrate_02_C",bEnabled=true,bAllowSecuring=true,
    EvidenceComponent=component()})
local ammo=actor("ItemCacheActor",{id="BP_AmmoCache_AmmoBoxes_C",bEnabled=true,bAllowSecuring=true})
actor("ItemCacheActor",{bEnabled=false,bAllowSecuring=true})
actor("ItemCacheActor",{bEnabled=true,bAllowSecuring=false})
actor("ItemCacheActor",{bEnabled=true,bAllowSecuring=true,bHidden=true})
local drive=actor("EvidenceActor",{EvidenceComponent=component(),EvidenceName=text("Staff List")})
local knife=actor("BaseItem",{ItemName=text("Knife"),ItemType=10,EvidenceComponent=component(),ItemMesh=cache.RootComponent})
knife.EvidenceComponent.state=3
actor("BaseItem",{bInInventory=true,ItemType=10,EvidenceComponent=component()})
actor("BaseItem",{owner=knife,ItemType=10,EvidenceComponent=component()})
actor("BaseItem",{bDropping=true,ItemType=10,EvidenceComponent=component()})
actor("BaseItem",{ItemType=10,EvidenceComponent={IsValid=function() return false end}})
ctx.now=1.9
result=objectives.list(ctx,hud)
local index={}
for _,goal in ipairs(result) do index[goal.actor]=goal end
assert(#result==4 and index[cache].cache and index[cache].name=="Weapon cache")
assert(index[ammo].cache and index[ammo].name=="Ammo cache")
assert(index[knife].evidence and index[knife].mesh==knife.ItemMesh and index[knife].name=="Knife")
assert(index[drive].evidence and index[drive].name=="Staff List")
cache.bIsSecured=true
ammo.bEnabled=false
knife.EvidenceComponent.done=true
drive.EvidenceComponent.busy=true
hud.goals=nil
assert(#objectives.list(ctx,hud)==0)
hud.goals=nil
print("OK - enabled caches, untagged evidence and loose knives, with no duplicate task markers")

local wire={}
function wire:IsValid() return true end
function wire:GetNumberOfSplinePoints() return 4 end
function wire:GetSplineLength() return 100 end
function wire:GetLocationAtSplinePoint(i,space)
    assert(space==1)
    return {X=10*i,Y=3,Z=4}
end
local function trap(kind,status,door)
    local t=actor("TrapActor",{TrapType=kind,TrapStatus=status})
    function t:IsA(class) return door and class==root.."TrapActorAttachedToDoor" end
    return t
end
local grenade=trap(2,0,true)
grenade.SplineComponent=wire
trap(0,0,false)
trap(1,0,true)
trap(3,0,false)
trap(4,0,false)
trap(2,1,true)
trap(2,2,false)
trap(1,0,true).bHidden=true
ctx.now=2
result=objectives.list(ctx,hud)
assert(#result==5 and result[1].trap and result[1].name=="Door / Grenade")
assert(result[1].wire[1].X==0 and result[1].wire[2].X==30)
assert(result[2].name=="Tripwire / Alarm" and result[2].wire==nil)
assert(result[3].name=="Door / Flashbang" and result[4].name=="Tripwire / Toxic gas")
assert(result[5].name=="Tripwire")
grenade.TrapStatus=2
ctx.now=2.5
assert(#objectives.list(ctx,hud)==4)
print("OK - live door traps, tripwires, world endpoints, hidden and spent traps")

-- A report needs a prompt the game will actually offer to the local player.
local function interact(allowed)
    local c={bEnabled=true}
    function c:IsValid() return true end
    function c:IsInteractionEnabledForController(pc) return allowed and pc==ctx.pc end
    return c
end
local silent=actor("ReportableActor",{tag="off",bReportableEnabled=true,ReportableName=text("Locked note"),
    InteractableComponent=interact(true)})
silent.InteractableComponent.bEnabled=false
local withheld=actor("ReportableActor",{bReportableEnabled=true,ReportableName=text("Rival crew"),
    InteractableComponent=interact(false)})
actor("ReportableActor",{bReportableEnabled=true,ReportableName=text("Missing volume"),
    InteractableComponent={IsValid=function() return false end}})
local ready=actor("ReportableActor",{bReportableEnabled=true,ReportableName=text("Blood trail"),
    InteractableComponent=interact(true)})
task("ReportReportableByTag","Report the locked note",{ReportTag="off"})
local casualty=actor("IncapacitatedHuman",{ReportInteractableComponent=interact(true)})
casualty.ReportInteractableComponent.bEnabled=false
local body=npc({dead=true,InteractableComponent=interact(true)})
npc({dead=true,InteractableComponent=interact(false)})
ctx.pc={}
ctx.now=3
result=objectives.list(ctx,hud)
local reports,others=0,0
for _,goal in ipairs(result) do
    if goal.report then
        reports=reports+1
        assert(goal.actor==ready or goal.actor==body,"Only offered reports are listed")
    else others=others+1 end
end
assert(reports==2 and others==4,"Silent, withheld and broken interactions are skipped")
print("OK - reports appear only while the game offers their interaction to the local player")
