package.path="SoloKit/Scripts/?.lua;"..package.path
package.loaded.UEHelpers={}
local goals={}
package.loaded.objectives={list=function() return goals end}
local esp=require("esp")
function FName(s) return s end
local mesh={enabled=false,rate=1,VisibilityBasedAnimTickOption=2,bEnableUpdateRateOptimizations=true}
function mesh:IsValid() return true end
function mesh:GetAddress() return 2 end
function mesh:GetComponentTickInterval() return self.rate end
function mesh:SetComponentTickIntervalAndCooldown(n) self.rate=n end
function mesh:IsComponentTickEnabled() return self.enabled end
function mesh:SetComponentTickEnabled(v) self.enabled=v end
local checks,samples=0,0
function mesh:GetBoneIndex(name)
    checks=checks+1
    return name=="hand_RI" and -1 or 1
end
function mesh:GetSocketLocation()
    samples=samples+1
    return {X=100,Y=0,Z=50}
end
local npc={Mesh=mesh}
function npc:K2_GetActorLocation() return {X=100,Y=0,Z=0} end
function npc:GetAddress() return 1 end
function npc:IsPlayingDead() return true end
function npc:GetCurrentHealth() return 10 end
function npc:GetMaxHealth() return 20 end
function npc:IsValid() return true end
local cam={}
function cam:GetCameraLocation() return {X=0,Y=0,Z=0} end
function cam:GetCameraRotation() return {Pitch=0,Yaw=0,Roll=0} end
function cam:GetFOVAngle() return 90 end
local ctx={pc={PlayerCameraManager=cam},player={}}
function ctx.pc:ProjectWorldLocationToScreen(ref,screen)
    screen.X=1440
    return true
end
function ctx.player:GetDistanceTo() return 1500 end
local hud={layout={}}
function hud.layout:GetViewportScale() return 1 end
function hud.layout:GetViewportSize() return {X=1920,Y=1080} end
function hud:mark(i,data)
    assert(data.head.X==960 and data.head.Y==60 and not data.joints[12])
end
function hud:objective(i,v,p,meters) assert(p.X==960 and p.Y==540 and meters==15) end
function hud:hideAfter(n,g) self.n,self.g=n,g end

goals={{actor=npc,name="Lab"},{actor=npc,name="Lab"}}
esp.draw(ctx,hud,{npc},{})
assert(hud.n==1 and hud.g==1 and mesh.rate==0 and mesh.enabled)
assert(mesh.VisibilityBasedAnimTickOption==0 and not mesh.bEnableUpdateRateOptimizations)
esp.draw(ctx,hud,{npc},{})
assert(samples==34 and checks==18)
esp.draw(ctx,hud,{},{})
assert(hud.n==0 and mesh.rate==1 and not mesh.enabled)
assert(mesh.VisibilityBasedAnimTickOption==2 and mesh.bEnableUpdateRateOptimizations)

-- A teleport moves the NPC into the game's close-range animation policy.
-- Turning ESP off must leave the now-visible character animated.
esp.draw(ctx,hud,{npc},{})
mesh.VisibilityBasedAnimTickOption=1
esp.draw(ctx,hud,{npc},{})
esp.release(hud)
assert(mesh.enabled and mesh.rate==0 and mesh.VisibilityBasedAnimTickOption==1)
assert(mesh.bEnableUpdateRateOptimizations)
print("OK - subpixel projection, per-frame sampling, goal clustering, and animation after teleport")

-- Both hands can be empty while a suspect still has a concealed weapon.
local suspect=setmetatable({surrender=true},{__index=npc})
function suspect:IsPlayingDead() return false end
function suspect:IsBeingTakenHostage() return false end
function suspect:IsTakingHostage() return false end
function suspect:IsSurrendered() return self.surrender end
function suspect:IsStunned() return true end
local function item(kind)
    return {ItemType=kind,bInInventory=true,bHidden=true,IsValid=npc.IsValid,
        IsA=function(_,class) return class=="/Script/ReadyOrNot.BaseWeapon" end}
end
local knife,pistol,helmet=item(10),item(6),item(13)
local inv={IsValid=npc.IsValid,InventoryItems={helmet,knife},RemovedInventoryItems={item(1)}}
suspect.InventoryComp=inv
local drawn
function hud:mark(_,data) drawn=data end
local function check(status,weapon,civilian)
    drawn=nil
    esp.draw(ctx,hud,civilian and {} or {suspect},civilian and {suspect} or {})
    assert(drawn.status==status and drawn.weapon==weapon)
end
check("SURRENDER","ARMED")
ctx.guest=true
check("SURRENDER","ARMED")
knife.bDropping=true
check("SURRENDER",nil)
ctx.guest=false
check("SURRENDER","UNARMED")
inv.InventoryItems={pistol}
suspect.bIsFakeSurrender=true
check("FAKE SURRENDER","ARMED")
pistol.bInInventory=false
check("FAKE SURRENDER","UNARMED")
inv.InventoryItems={}
inv.LastEquippedWeapon=pistol
check("FAKE SURRENDER","UNARMED")
suspect.bIsFakeSurrender=false
check("SURRENDER",nil,true)
inv.InventoryItems={{IsValid=function() return false end}}
check("SURRENDER",nil)
suspect.InventoryComp=nil
check("SURRENDER",nil)
suspect.surrender=false
check("STUNNED",nil)
esp.release(hud)
print("OK - surrendered suspect inventory, fake surrender, drops, missing data and civilians")

-- Separate traps must stay distinct even with identical labels and positions.
local function trap()
    local actor={TrapStatus=0,IsValid=npc.IsValid}
    function actor:K2_GetActorLocation() return {X=100,Y=200,Z=0} end
    return {actor=actor,trap=true,name="Door / Grenade",
            wire={{X=100,Y=-200,Z=0},{X=100,Y=200,Z=0}}}
end
goals={trap(),trap()}
function hud:objective(i,v,p,meters,width,height,wire)
    assert(p.X==0 and wire[1].X==0 and wire[2].X==width)
end
esp.draw(ctx,hud,{},{})
assert(hud.g==2)
goals[1].actor.TrapStatus=1
goals[2].actor.TrapStatus=2
esp.draw(ctx,hud,{},{})
assert(hud.g==0)
print("OK - wire clipping, separate traps, and immediate removal on activation or disarm")

-- A pickup root can be offscreen even when the detached mesh is in view.
local pickup={IsValid=npc.IsValid}
function pickup:K2_GetActorLocation() return {X=-200,Y=0,Z=-5000} end
local physical={IsValid=npc.IsValid,x=1200}
function physical:K2_GetComponentLocation() return {X=self.x,Y=0,Z=0} end
function ctx.player:K2_GetActorLocation() return {X=0,Y=0,Z=0} end
local function drop() return {actor=pickup,name="Knife",mesh=physical,evidence=true} end
local cache={actor={IsValid=npc.IsValid,K2_GetActorLocation=npc.K2_GetActorLocation,bEnabled=true},
             cache=true,name="Weapon cache"}
goals={drop(),drop(),cache}
function hud:objective(i,v,p,meters)
    assert(p.X==960 and p.Y==540)
    assert(meters==(v.cache and 15 or physical.x/100))
end
esp.draw(ctx,hud,{},{})
assert(hud.g==3)
physical.x=200
cache.actor.bIsSecured=true
esp.draw(ctx,hud,{},{})
assert(hud.g==2)
print("OK - separate evidence pins, physical distance after teleport, and secured cache removal")

-- Two bodies at the same screen position must remain individually reportable.
local function body()
    local actor={IsValid=npc.IsValid,K2_GetActorLocation=pickup.K2_GetActorLocation}
    local ragdoll={IsValid=npc.IsValid}
    function ragdoll:GetSocketLocation(bone)
        assert(bone=="pelvis")
        return {X=1500,Y=0,Z=0}
    end
    return {actor=actor,name="Dead suspect",report=true,mesh=ragdoll,bone="pelvis"}
end
goals={body(),body()}
function hud:objective(i,v,p,meters)
    assert(v.report and meters==15 and p.X==960 and p.Y==540)
end
esp.draw(ctx,hud,{},{})
assert(hud.g==2)
goals[1].actor.bHasBeenReported=true
esp.draw(ctx,hud,{},{})
assert(hud.g==1)
goals[2].actor.bHasBeenReported=true
esp.draw(ctx,hud,{},{})
assert(hud.g==0)
print("OK - separate body markers follow the pelvis and disappear on report")
