-- Simulate game-thread updates without opening the game or a network session.
package.path="SoloKit/Scripts/?.lua;"..package.path
local function object(fields)
    fields = fields or {}
    function fields:IsValid() return true end
    return fields
end
local gm,gi=object(),object({SessionType=1})
function gm:IsA(name) return self.pvp and name=="/Script/ReadyOrNot.ReadyOrNotGameMode_PVP" end
function gi:IsPlayingReplay() return self.replay end
function gi:IsPublicMissionInProgress() return self.public end
local w = object({AuthorityGameMode=gm, OwningGameInstance=gi, id=1})
local level="RoN_Gas_BarricadedSuspects_Core"
function w:GetFName() return {ToString=function() return level end} end
function w:GetAddress() return self.id end
local viewport = object({World=w})
local pawn = object({id=1,RunSpeed=320})
function pawn:GetAddress() return self.id end
local rifle=object({FireRate=.08,RefireDelay=.02,BufferFireMinRefireTime=0,
    RecoilFireStrength=6,RecoilFireStrengthFirst=5,RecoilRandomness=.1,RecoilAngleStrength=.08,
    RecoilPositionBuildup={X=0,Y=0,Z=4},RecoilRotationBuildup={Pitch=0,Yaw=0,Roll=-10},
    RecoilPattern={{Pitch=1,Yaw=-.4,Roll=0}}})
function rifle:GetAddress() return 5 end
function rifle:IsA(key) return key=="/Script/ReadyOrNot.BaseMagazineWeapon" end
rifle.bInfiniteAmmo=false
function rifle:HasAmmo() return true end
function pawn:GetEquippedWeapon() return rifle end
function pawn:GetEquippedItem() return rifle end
pawn.MaxRagdollArrestConfirmTime=.5
-- The host's own officer carries the god mode flag and its health component.
pawn.bGodMode=false
local body={unlimited=false}
function body:IsValid() return true end
function body:IsUnlimitedResourceEnabled() return self.unlimited end
function body:SetUnlimitedResource(on) self.unlimited=on end
function pawn:GetHealthComponent() return body end
local flash={EffectName={ToString=function() return "Flashbang" end},bEnabled=true,PostProcesses={}}
pawn.PlayerPostProcessingComp=object({PostProcessEffects={flash}})
function pawn.PlayerPostProcessingComp:GetAddress() return 6 end
local moves = object({MovementMode=1})
local capsule = object({collision=3})
pawn.CharacterMovement,pawn.CapsuleComponent=moves,capsule
function moves:SetMovementMode(n) self.MovementMode=n end
function moves:StopMovementImmediately() end
function capsule:GetCollisionEnabled() return self.collision end
function capsule:SetCollisionEnabled(n) self.collision=n end
function capsule:GetScaledCapsuleRadius() return 40 end
function capsule:GetScaledCapsuleHalfHeight() return 90 end
function w:K2_GetWorldSettings() return {KillZ=-10000} end
function pawn:K2_GetActorLocation() return {X=0,Y=0,Z=100} end
function pawn:IsA(name) return name=="/Script/ReadyOrNot.PlayerCharacter" end
function pawn:IsLocallyControlled() return not self.remote end
function pawn:IsDeadOrUnconscious() return self.dead end
local pc = object({Pawn=pawn, PlayerCameraManager=object()})
function pc:IsLocalPlayerController() return not self.remote end
local system, game = {standalone=true,server=true},{now=0}
function system:IsStandalone() return self.standalone end
function system:IsServer() return self.server end
function system:IsDedicatedServer() return self.dedicated end
function game:GetPlayerController() return pc end
function game:GetRealTimeSeconds() return self.now end
function game:IsGamePaused() return self.paused end

local count,created,removed=0,0,0
local draws,lastNotice=0
local hint,shown,locks,menuState,aimed
function FName(s) return s end
function FindAllOf() return {} end
function pc:IsInputKeyDown(key)
    return (key.KeyName=="RightMouseButton" and self.held) or (key.KeyName=="LeftControl" and self.ctrl) or false
end
local weapons,contraband,disarms=0,0,0
package.loaded.items={gather=function(_,isWeapon)
    if isWeapon then weapons=weapons+1 else contraband=contraband+1 end
    return 1,1
end}
package.loaded.esp={draw=function() draws=draws+1 end}
package.loaded.UEHelpers={
    GetGameViewportClient=function() return viewport end,
    GetGameplayStatics=function() return game end,
    GetKismetSystemLibrary=function() return system end,
    GetKismetMathLibrary=function() return {} end
}
package.loaded.targets={
    zones={"Head","Body"},
    aim=function(_,_,_,_,_,surrendered) aimed=surrendered return 21,{walls=1,status="EST. PASS"} end,
    list=function() return {} end,
    surrender=function() count=count+1 return 1,game.retry and 2 or 1 end,
    disarm=function()
        disarms=disarms+1
        if disarms==2 then return 0,0,0 end
        return 2,3,1
    end,
    gather=function() count=count+1 return 1,1 end,
}
local function noop() end
-- The second row of F1 and F2 is reached with Ctrl, so its lock has that name.
package.loaded.overlay={new=function(shortcuts,guestLocks,ctrlRows)
    created=created+1
    locks={}
    for i,key in ipairs(shortcuts or {}) do
        locks[ctrlRows and ctrlRows[i] and "CTRL+"..key or key]=guestLocks and guestLocks[i]
    end
    return {update=function(_,state) menuState=state end, aimHint=function(_,v) hint=v end, notify=function(_,msg) lastNotice=msg end, hideAfter=noop, alive=function() return true end,
            vitals=function(_,p) shown=p end,
            destroy=function() removed=removed+1 shown=nil hint=nil end}
end}
local tick, press = nil,{}
Key=setmetatable({},{__index=function(_,k) return k end})
function RegisterKeyBind(k,fn) press[k]=fn end
function LoopInGameThreadAfterFrames(n,fn) assert(n==1) tick=fn end
dofile("SoloKit/Scripts/main.lua")
tick()
assert(shown==pawn and draws==0)
-- Insert opens the menu on the first row and closes it again.
press.INS()
tick()
assert(menuState.open and menuState.row==1 and menuState.values[1]=="OFF")
press.INS()
tick()
assert(not menuState.open)
print("OK - Insert opens the menu on its first row and closes it again")
-- F2 switches Infinite Ammo and Infinite Utilities together.
press.F2()
tick()
assert(rifle.bInfiniteAmmo and menuState.effects.utilities and menuState.values[2]=="ON")
assert(lastNotice=="Infinite Ammo and Utilities   on",lastNotice)
press.INS()
tick()
press.RETURN()
tick()
assert(not rifle.bInfiniteAmmo and not menuState.effects.utilities and menuState.values[2]=="OFF")
assert(lastNotice=="Infinite Ammo and Utilities   off",lastNotice)
press.INS()
tick()
print("OK - F2 and its menu row switch both supplies together")
-- F1 cycles Infinite Health, God Mode and off.
press.F1()
tick()
assert(menuState.effects.health and not menuState.effects.god and lastNotice=="Infinite Health on",lastNotice)
assert(body.unlimited and not pawn.bGodMode and menuState.values[1]=="HEALTH")
press.F1()
tick()
assert(menuState.effects.god and not menuState.effects.health and lastNotice=="God Mode on",lastNotice)
assert(pawn.bGodMode and not body.unlimited and menuState.values[1]=="GOD")
press.F1()
tick()
assert(not menuState.effects.god and not menuState.effects.health and lastNotice=="God Mode off",lastNotice)
assert(not pawn.bGodMode and not body.unlimited and menuState.values[1]=="OFF")
-- Enter on the row walks the same cycle.
press.INS()
tick()
press.RETURN()
tick()
assert(menuState.effects.health and not menuState.effects.god and menuState.open)
press.RETURN()
tick()
assert(menuState.effects.god and not menuState.effects.health)
press.RETURN()
tick()
assert(not menuState.effects.god and not menuState.effects.health)
press.INS()
tick()
-- Ctrl+F1 opts surrendered suspects back into the aimbot instead, and F1
-- alone keeps to the health options.
pc.ctrl=true
press.F1()
tick()
pc.ctrl=false
assert(menuState.surrendered and lastNotice=="Target surrendered suspects   on" and not locks["CTRL+F1"])
assert(not menuState.effects.health and not menuState.effects.god,"Ctrl+F1 must leave the health options alone")
press.INS()
tick()
press.RETURN()
tick()
assert(not menuState.surrendered and lastNotice=="Target surrendered suspects   off")
press.INS()
tick()
print("OK - F1 cycles the health options and Ctrl+F1 opts surrendered suspects back into the aimbot")
-- Numpad 3 drives the officer's own hold clock and cuffs only while the option is on.
press.NUM_THREE()
tick()
assert(menuState.effects.instant and lastNotice=="Instant Interactions on")
pawn.bHoldingUse,pawn.HoldingUseTime=true,.02
tick()
assert(pawn.HoldingUseTime==60)
local cuffs={ArrestTime=2.5,IsValid=function() return true end}
function cuffs:IsA(path) return path=="/Script/ReadyOrNot.Zipcuffs" end
pawn.InventoryComp={IsValid=function() return true end,GetAddress=function() return 7 end,InventoryItems={cuffs}}
tick()
assert(cuffs.ArrestTime==.05)
pawn.InventoryComp=nil
tick()
assert(cuffs.ArrestTime==.05,"Cuffs that just left the inventory stay quick while in use")
pawn.bLookingAtDoor,pawn.HoldingUseTime=true,.1
tick()
assert(pawn.HoldingUseTime==.1,"A door keeps its own open-or-push timing")
pawn.bLookingAtDoor,pawn.bHoldingUse=false,false
press.INS()
tick()
press.RETURN()
tick()
assert(not menuState.effects.instant and lastNotice=="Instant Interactions off")
press.INS()
tick()
print("OK - Instant Interactions shortcut and menu toggle drive the officer's hold clock")
-- F11 and F10 cuff, and Ctrl+F2 secures, through the game's own completion
-- for the host's officer. Game functions are objects, so they pass the mod's check.
local function member(f) return setmetatable({IsValid=function() return true end},{__call=function(_,self,...) return f(self,...) end}) end
require("interactions").log=false
local suspect,civilian,loose={},{},{}
for _,a in ipairs({suspect,civilian,loose}) do
    function a:IsValid() return true end
    function a:GetFName() return {ToString=function() return "npc" end} end
end
for _,a in ipairs({suspect,civilian}) do
    a.bArrestComplete=false
    function a:IsArrested() return self.bArrestComplete end
    function a:IsArrestedAndDead() return false end
    function a:IsArrestedAndIncapacitated() return false end
    function a:IsArrestedOrSurrendered() return true end
    function a:IsDeadOrUnconscious() return false end
    a.ArrestComplete=member(function(self,by,pair) assert(by==pawn and pair==cuffs,"The officer and their own cuffs") self.bArrestComplete=true end)
end
package.loaded.targets.uncuffed=function() return {suspect} end
package.loaded.targets.list=function(_,group) return group==2 and {civilian} or {} end
package.loaded.items.evidence=function() return {{actor=loose}} end
package.loaded.items.available=function(a) return not a.secured end
-- The pickup reports the collection to the component's collecting character.
loose.EvidenceComponent={IsValid=function() return true end,IsBeingCollected=function() return false end}
pawn.PickupEvidence=member(function(_,a)
    assert(a.EvidenceComponent.CollectingCharacter==pawn,"The officer collects, so the game reports it to the officer")
    a.secured=true
end)
pawn.InventoryComp={IsValid=function() return true end,GetAddress=function() return 7 end,InventoryItems={cuffs}}
press.F11()
tick()
assert(suspect.bArrestComplete and lastNotice=="Suspects   /   Arrested 1 of 1",lastNotice)
press.F10()
tick()
assert(civilian.bArrestComplete and lastNotice=="Civilians   /   Arrested 1 of 1",lastNotice)
-- F2 alone switches the supplies; with Ctrl held it secures the evidence.
press.F2()
tick()
assert(not loose.secured and lastNotice=="Infinite Ammo and Utilities   on",lastNotice)
press.F2()
tick()
pc.ctrl=true
press.F2()
tick()
pc.ctrl=false
assert(loose.secured and lastNotice=="Evidence   /   Secured 1 of 1",lastNotice)
assert(not rifle.bInfiniteAmmo and not menuState.effects.utilities)
-- Without cuffs in the inventory, a pair anywhere in the level will do.
suspect.bArrestComplete=false
pawn.InventoryComp=nil
local findAll=FindAllOf
cuffs.bInInventory=true
FindAllOf=function() return {cuffs} end
press.F11()
tick()
FindAllOf=findAll
assert(suspect.bArrestComplete and lastNotice=="Suspects   /   Arrested 1 of 1",lastNotice)
-- Without any pair in the level nothing is arrested, and the officer is told why.
suspect.bArrestComplete=false
press.F11()
tick()
assert(not suspect.bArrestComplete and lastNotice=="Auto arrest   /   No handcuffs in the level",lastNotice)
-- The menu reaches the commands too: row 13 secures the evidence.
press.INS()
tick()
for _=1,40 do if menuState.row==13 then break end press.DOWN_ARROW() tick() end
loose.secured=nil
press.RETURN()
tick()
assert(loose.secured and lastNotice=="Evidence   /   Secured 1 of 1",lastNotice)
press.INS()
tick()
print("OK - F11 and F10 arrest surrendered suspects and civilians and Ctrl+F2 secures evidence for the host")
press.PAGE_UP()
tick()
assert(not shown)
press.INS()
tick()
press.RETURN()
tick()
assert(shown==pawn and lastNotice=="Player HUD on")
press.INS()
tick()
press.F9()
tick()
assert(count==1 and disarms==1 and created==1)
assert(lastNotice=="Surrendered   /   1 of 1   /   Disarmed 2 of 3   /   1 unchecked")
press.INS()
tick()
press.RETURN()
tick()
assert(count==2 and disarms==2 and lastNotice=="Surrendered   /   1 of 1   /   No armed suspects")
press.INS()
tick()
-- Even at 144 Hz, each engine frame should redraw exactly once.
press.F5()
for i=1,144 do game.now=i/144 tick() end
assert(draws==144)
press.F5()
tick()
assert(draws==144)
-- F6 turns the aimbot on at the first aim point of the cycle.
press.F6()
pc.held=true
tick()
assert(hint.walls==1 and draws==144 and menuState.aim)
assert(lastNotice=="Aimbot on   /   Hold right mouse button   /   Body",lastNotice)
game.paused=true
tick()
assert(not hint and not shown)
game.paused=false
tick()
assert(hint.walls==1 and shown==pawn)
assert(aimed==false,"Surrendered suspects stay excluded by default")
-- Ctrl+F1 keeps surrendered suspects eligible; it is not the health cycle.
pc.ctrl=true
press.F1()
tick()
pc.ctrl=false
assert(aimed==true and menuState.surrendered,"The option reaches the aimbot selection")
assert(not menuState.effects.health and not menuState.effects.god)
pc.ctrl=true
press.F1()
tick()
pc.ctrl=false
assert(aimed==false and not menuState.surrendered)
-- The next F6 moves the aim point, the one after turns the aimbot off,
-- and a new press starts over at the first aim point.
press.F6()
tick()
assert(menuState.aim and menuState.zoneName=="Head" and lastNotice=="Aim point   /   Head",lastNotice)
assert(menuState.values[6]=="HEAD" and hint.walls==1)
press.F6()
tick()
assert(not menuState.aim and lastNotice=="Aimbot off" and menuState.values[6]=="OFF")
pc.held=false
tick()
assert(not hint)
press.F6()
tick()
assert(menuState.aim and menuState.zoneName=="Body" and menuState.values[6]=="BODY","A new press starts at the first aim point")
press.F6()
press.F6()
tick()
assert(not menuState.aim)
press.HOME()
tick()
assert(lastNotice=="Weapons   /   Teleported 1 of 1")
press.END()
tick()
assert(weapons==1 and contraband==1)
press.INS()
tick()
press.DOWN_ARROW()
tick()
press.UP_ARROW()
press.RETURN()
tick()
press.UP_ARROW()
press.RETURN()
tick()
assert(weapons==2 and contraband==2)
press.INS()
tick()
-- Reject a queued command if the world gains a driver during solo play.
press.F8()
press.HOME()
press.END()
w.NetDriver=object()
tick()
press.F9()
tick()
assert(count==2 and removed==1)
w.NetDriver=nil
system.standalone=false
tick()
press.F9()
tick()
assert(count==2 and created==1)
system.standalone=true
tick()
press.F9()
press.HOME()
game.paused=true
tick()
game.paused=false
tick()
assert(count==2 and created==2 and disarms==2)
press.F9()
press.END()
w.id=2
tick()
assert(count==2 and removed==2 and created==3)
press.PAGE_DOWN()
press.DEL()
tick()
assert(pawn.RunSpeed==480 and moves.MovementMode==0 and capsule.collision==0)
press.F1()
tick()
assert(body.unlimited and not pawn.bGodMode)
press.F1()
tick()
assert(pawn.bGodMode and not body.unlimited)
press.F8()
pawn.dead=true
tick()
assert(not pawn.bGodMode and not body.unlimited and not menuState.effects.god and not menuState.effects.health)
assert(pawn.RunSpeed==320 and moves.MovementMode==1 and capsule.collision==3)
assert(count==2 and removed==3)
assert(weapons==2 and contraband==2)

-- A private host can be alone or have guests. Joining does not reset the HUD.
pawn.dead=false
gi.SessionType=3
system.standalone=false
w.NetDriver=object({ClientConnections={}})
tick()
assert(created==4 and shown==pawn)
-- F3 switches recoil, knockback and sway together; Scroll Lock keeps the
-- screen effects; F1 and F2 start the health cycle and the supplies.
press.F1()
press.F2()
press.F3()
press.F4()
press.SCROLL_LOCK()
tick()
assert(lastNotice=="No Flash / Toxic / Hurt FX on",lastNotice)
assert(rifle.RecoilPattern[1].Pitch==0 and rifle.RecoilFireStrength==0)
assert(rifle.FireRate==.04 and not flash.bEnabled and body.unlimited and rifle.bInfiniteAmmo)
assert(menuState.effects.kick and menuState.effects.sway and menuState.values[3]=="ON")
press.F8()
tick()
assert(count==3)
w.NetDriver.ClientConnections[1]=object()
press.DEL()
press.PAGE_DOWN()
press.PAGE_DOWN()
press.F5()
press.F6()
press.HOME()
press.F9()
game.retry=true
pc.held=true
tick()
assert(created==4 and draws==145 and hint and count==4 and weapons==3)
assert(moves.MovementMode==0 and capsule.collision==0 and pawn.RunSpeed==640)

-- Losing the host session cancels queued actions, overlays and a pending retry.
press.F8()
press.END()
press.PAGE_DOWN()
press.DEL()
gi.SessionType=0
game.now=game.now+1
tick()
assert(removed==4 and not shown and not hint and disarms==3)
assert(rifle.RecoilPattern[1].Pitch==1 and rifle.RecoilFireStrength==6)
assert(rifle.FireRate==.08 and flash.bEnabled and not rifle.bInfiniteAmmo and not body.unlimited)
assert(moves.MovementMode==1 and capsule.collision==3 and pawn.RunSpeed==320)
w.NetDriver.ClientConnections={}
for _,kind in ipairs({0,1,4}) do
    gi.SessionType=kind
    tick()
    press.F9()
    tick()
end
assert(created==4 and count==4 and draws==145 and contraband==2)

-- A half-initialized connection cannot claim either role.
gi.SessionType=3
local function rejected(target,key,value)
    local original=target[key]
    target[key]=value
    tick()
    press.F9()
    press.F4()
    tick()
    assert(not shown and created==4 and count==4 and rifle.FireRate==.08,key)
    target[key]=original
end
rejected(w,"AuthorityGameMode",nil)
rejected(w,"OwningGameInstance",nil)
rejected(gi,"SessionType",nil)
rejected(system,"server",false)
rejected(system,"dedicated",true)
rejected(gi,"replay",true)
rejected(gm,"pvp",true)
rejected(pc,"remote",true)
rejected(pc,"bIsReplaySpectator",true)
rejected(pawn,"remote",true)
tick()
assert(shown==pawn and created==5 and count==4)
press.SCROLL_LOCK()
tick()
assert(lastNotice=="No Flash / Toxic / Hurt FX on" and not flash.bEnabled)
-- Discard commands across a change of session on the same world.
press.F9()
system.standalone=true
w.NetDriver=nil
gi.SessionType=1
tick()
assert(created==6 and count==4)
gi.SessionType=4
tick()
assert(not shown and removed==6)
gi.SessionType=3
tick()
assert(shown==pawn and created==7)
-- A replacement pawn on the same map must not inherit a boost or queued input.
press.PAGE_DOWN()
tick()
assert(pawn.RunSpeed==480)
press.DEL()
pc.Pawn=setmetatable({id=2,RunSpeed=300},{__index=pawn})
tick()
assert(created==8 and pawn.RunSpeed==320 and pc.Pawn.RunSpeed==300 and capsule.collision==3)
print("OK - private host, incomplete connections, player HUD, pause, travel and death")

-- Move from hosting to visiting a friend. Discard previous inputs and retries.
local pvp=object()
function StaticFindObject(path)
    if path=="/Script/ReadyOrNot.ReadyOrNotGameMode_PVP" then return pvp end
    -- The handcuffs' own default object is the last resort of the arrest.
    assert(path=="/Script/ReadyOrNot.Default__Zipcuffs","Only the PvP class and the handcuffs default are looked up")
end
local class=object()
function class:IsChildOf(base) assert(base==pvp) return self.pvp end
local gs=object({GameModeClass=class,bPvPMode=false})
function gs:IsA(path) return path=="/Script/ReadyOrNot.ReadyOrNotGameState" end
local driver=object({ServerConnection=object()})
press.F9()
press.F4()
press.F2()
tick()
assert(count==5 and disarms==4 and rifle.FireRate==.04 and rifle.bInfiniteAmmo and menuState.effects.utilities)
press.F8()
system.standalone,system.server=false,false
w.AuthorityGameMode,w.GameState,w.NetDriver=nil,gs,driver
game.now=game.now+1
tick()
assert(shown==pc.Pawn and count==5 and rifle.FireRate==.08 and lastNotice:find("guest"))
assert(not rifle.bInfiniteAmmo and not menuState.effects.utilities)
press.INS()
tick()
assert(menuState.open)
-- Health, supplies, rapid fire, the seven mission commands, the item
-- teleports, noclip, speed and Instant Interactions stay host-only.
for _,pair in ipairs({{"F1"},{"F2"},{"F4"},{"F7"},{"F8"},{"F9"},{"F10"},{"F11"},{"F2",true},
                      {"HOME"},{"END"},{"DEL"},{"PAGE_DOWN"},{"NUM_THREE"}}) do
    local key,ctrl=pair[1],pair[2]
    local name=ctrl and "CTRL+"..key or key
    assert(locks[name],name)
    pc.ctrl=ctrl or false
    press[key]()
    tick()
    pc.ctrl=false
    assert(lastNotice=="Only the host can use this action",name)
    press.RETURN()
    tick()
    assert(lastNotice=="Only the host can use this action",name)
end
-- The menu is still open from the host-only loop. Select a guest option:
-- F3 switches recoil, knockback and sway together.
assert(menuState.open)
for _=1,40 do if menuState.row==3 then break end press.DOWN_ARROW() tick() end
press.RETURN()
tick()
assert(menuState.effects.recoil and menuState.effects.kick and menuState.effects.sway and menuState.open,
    "Guest menu selection must reach the effect rows")
press.RETURN()
tick()
assert(not menuState.effects.recoil and not menuState.effects.kick and not menuState.effects.sway)
assert(count==5 and weapons==3 and contraband==2 and disarms==4 and rifle.FireRate==.08)
assert(not rifle.bInfiniteAmmo and not menuState.effects.utilities)
assert(pc.Pawn.RunSpeed==300 and moves.MovementMode==1 and capsule.collision==3)
-- Recoil, knockback and sway, ESP, the aimbot, Ctrl+F1, the HUD and the
-- screen effects are the guests' own. F1 and F2 alone are not.
for _,key in ipairs({"F3","F5","F6","CTRL+F1","PAGE_UP","SCROLL_LOCK"}) do assert(not locks[key],key) end
assert(locks.F1 and locks.F2 and not locks["CTRL+F1"],"Ctrl picks the guest row of F1")
press.F3()
press.SCROLL_LOCK()
if not menuState.esp then press.F5() end
if not menuState.aim then press.F6() end
pc.held=true
local prev=draws
tick()
assert(draws==prev+1 and hint and menuState.zoneName=="Body")
assert(rifle.RecoilFireStrength==0 and rifle.RecoilAngleStrength==0 and not flash.bEnabled and menuState.effects.sway)
assert(not rifle.bInfiniteAmmo and not menuState.effects.health,"F1 and F2 stay with the host")
press.PAGE_UP()
tick()
assert(not shown)
press.PAGE_UP()
tick()
assert(shown==pc.Pawn)
-- A guest can receive Type 0 before or instead of the lobby visibility.
gi.public=true
for _,kind in ipairs({0,2,3}) do
    gi.SessionType=kind
    press.F9()
    tick()
    assert(shown==pc.Pawn and menuState.open and locks.F9,"Guest access for type "..kind)
    assert(lastNotice=="Only the host can use this action" and count==5)
end
gi.public=false
press.F3()
gi.SessionType=1
tick()
assert(not shown and not hint and rifle.RecoilFireStrength==6 and rifle.RecoilAngleStrength==.08 and flash.bEnabled)
gi.SessionType=4
tick()
assert(not shown)
gi.SessionType=2
local function blocked(obj,key,value)
    local old=obj[key]
    obj[key]=value
    tick()
    assert(not shown,key)
    obj[key]=old
end
blocked(gi,"replay",true)
blocked(w,"GameState",nil)
blocked(w,"NetDriver",nil)
blocked(driver,"ServerConnection",nil)
blocked(gs,"GameModeClass",nil)
blocked(gs,"bPvPMode",true)
blocked(class,"pvp",true)
blocked(system,"dedicated",true)
blocked(pc,"remote",true)
blocked(pc,"bIsReplaySpectator",true)
tick()
assert(shown==pc.Pawn and locks.F10 and not menuState.open)
press.INS()
tick()
assert(menuState.open,"Insert should open the public guest menu after reconnecting")
press.F10()
system.server,w.AuthorityGameMode=true,gm
driver.ServerConnection=nil
tick()
assert(shown==pc.Pawn and not locks.F10 and count==5)
press.F9()
tick()
assert(count==6)
print("OK - public and private guests, host-only commands, reconnect and public hosting")

-- The station can be playable before the guest receives the mission class.
level="RoN_Station_Core"
gi.SessionType=0
system.server=false
w.AuthorityGameMode=nil
driver.ServerConnection=object()
gs.GameModeClass=nil
tick()
press.INS()
tick()
assert(shown==pc.Pawn and menuState.open and locks.F9,"Insert must open the guest menu at the station")
press.F9()
tick()
assert(lastNotice=="Only the host can use this action")
press.INS()
tick()
assert(not menuState.open)
pc.bShowMouseCursor=true
press.INS()
press.F3()
tick()
assert(menuState.open and rifle.RecoilAngleStrength==.08,"Insert works while gameplay controls are paused")
pc.bShowMouseCursor=false
level="RoN_Gas_BarricadedSuspects_Core"
tick()
assert(not shown,"Missing game mode in a mission must keep gameplay disabled")
for _,name in ipairs({"RoN_DLC01_Station_MultiplayerLobby","RoN_Station_DLC02_MPLobby",
                      "RoN_Station_DLC04_LobbyGameMode","RoN_Station_DLC05_Core"}) do
    level=name
    tick()
    assert(shown==pc.Pawn,name)
end
gi.SessionType=2
tick()
assert(shown==pc.Pawn and locks.F9)
gs.bPvPMode=true
tick()
assert(not shown)
gs.bPvPMode=false
gs.GameModeClass=class
class.pvp=true
tick()
assert(not shown)
class.pvp=false
print("OK - Type 0 and public guest station Insert, cursor, DLC, missing mission class and PvP exclusions")
gi.SessionType=0
driver.ServerConnection=nil
tick()
local clock,now=os.clock,0
os.clock=function() return now end
local before=removed
press.INS()
press.F3()
tick()
assert(not shown and not menuState.open and lastNotice:find("host connection"))
assert(rifle.RecoilAngleStrength==.08)
now=3
tick()
assert(removed==before)
now=5
tick()
assert(removed==before+1,"An inactive session message should expire without a player")
os.clock=clock
driver.ServerConnection=object()
local oldPawn=pc.Pawn
pc.Pawn=nil
press.INS()
tick()
assert(not shown and lastNotice:find("your officer"))
pc.Pawn=oldPawn
tick()
assert(shown==oldPawn and not menuState.open,"Do not carry a status request into gameplay")
press.INS()
tick()
assert(menuState.open)
print("OK - Insert displays an inactive reason without activating controls or carrying over input")
