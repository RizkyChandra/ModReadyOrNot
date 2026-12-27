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
function pawn:GetEquippedWeapon() return rifle end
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
local hint,shown,locks,menuState
function FName(s) return s end
function pc:IsInputKeyDown(key) return key.KeyName=="RightMouseButton" and self.held end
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
    aim=function() return 21,{walls=1,status="EST. PASS"} end,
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
package.loaded.overlay={new=function(shortcuts,guestLocks)
    created=created+1
    locks={}
    for i,key in ipairs(shortcuts) do locks[key]=guestLocks and guestLocks[i] end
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
press.F10()
tick()
assert(count==1 and created==1)
press.F11()
tick()
assert(disarms==1 and lastNotice=="Disarmed   /   2 of 3   /   1 unchecked")
press.INS()
tick()
press.RETURN()
tick()
assert(disarms==2 and lastNotice=="No armed suspects found")
press.INS()
tick()
-- Even at 144 Hz, each engine frame should redraw exactly once.
press.F5()
for i=1,144 do game.now=i/144 tick() end
assert(draws==144)
press.F5()
tick()
assert(draws==144)
press.F6()
pc.held=true
tick()
assert(hint.walls==1 and draws==144)
game.paused=true
tick()
assert(not hint and not shown)
game.paused=false
tick()
assert(hint.walls==1 and shown==pawn)
pc.held=false
tick()
assert(not hint)
press.F6()
tick()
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
-- Reject a queued command if the world gains a driver without a private session.
press.F8()
press.HOME()
press.END()
w.NetDriver=object()
tick()
press.F10()
tick()
assert(count==1 and removed==1)
w.NetDriver=nil
system.standalone=false
tick()
press.F9()
tick()
assert(count==1 and created==1)
system.standalone=true
tick()
press.F10()
press.F11()
press.HOME()
game.paused=true
tick()
game.paused=false
tick()
assert(count==1 and created==2 and disarms==2)
press.F10()
press.END()
w.id=2
tick()
assert(count==1 and removed==2 and created==3)
press.PAGE_DOWN()
press.DEL()
tick()
assert(pawn.RunSpeed==480 and moves.MovementMode==0 and capsule.collision==0)
press.F8()
pawn.dead=true
tick()
assert(pawn.RunSpeed==320 and moves.MovementMode==1 and capsule.collision==3)
assert(count==1 and removed==3)
assert(weapons==2 and contraband==2)

-- A private host can be alone or have guests. Joining does not reset the HUD.
pawn.dead=false
gi.SessionType=3
system.standalone=false
w.NetDriver=object({ClientConnections={}})
tick()
assert(created==4 and shown==pawn)
press.F1()
press.F2()
press.F3()
press.F4()
press.SCROLL_LOCK()
tick()
assert(lastNotice=="No Sway on")
assert(rifle.RecoilPattern[1].Pitch==0 and rifle.RecoilFireStrength==0)
assert(rifle.FireRate==.04 and not flash.bEnabled)
press.F9()
tick()
assert(count==2)
press.F11()
tick()
assert(disarms==3)
w.NetDriver.ClientConnections[1]=object()
press.DEL()
press.PAGE_DOWN()
press.PAGE_DOWN()
press.F5()
press.F6()
press.HOME()
press.F10()
game.retry=true
pc.held=true
tick()
assert(created==4 and draws==145 and hint and count==3 and weapons==3)
assert(moves.MovementMode==0 and capsule.collision==0 and pawn.RunSpeed==640)

-- Public visibility cancels queued actions, aim, overlays and a pending retry.
press.F8()
press.F11()
press.END()
press.PAGE_DOWN()
press.DEL()
gi.SessionType=2
game.now=game.now+1
tick()
assert(removed==4 and not shown and not hint and disarms==3)
assert(rifle.RecoilPattern[1].Pitch==1 and rifle.RecoilFireStrength==6)
assert(rifle.FireRate==.08 and flash.bEnabled)
assert(moves.MovementMode==1 and capsule.collision==3 and pawn.RunSpeed==320)
w.NetDriver.ClientConnections={}
for _,kind in ipairs({2,0,1,4}) do
    gi.SessionType=kind
    tick()
    press.F9()
    tick()
end
assert(created==4 and count==3 and draws==145 and contraband==2)

-- A half-initialized connection cannot claim either role.
gi.SessionType=3
local function rejected(target,key,value)
    local original=target[key]
    target[key]=value
    tick()
    press.F9()
    press.F4()
    tick()
    assert(not shown and created==4 and count==3 and rifle.FireRate==.08,key)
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
assert(shown==pawn and created==5 and count==3)
press.SCROLL_LOCK()
tick()
assert(lastNotice=="No Sway on")
-- Discard commands across a change of session on the same world.
press.F9()
system.standalone=true
w.NetDriver=nil
gi.SessionType=1
tick()
assert(created==6 and count==3)
gi.SessionType=2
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
print("OK - private host, public exclusions, player HUD, pause, travel and death")

-- Move from hosting to visiting a friend. Discard previous inputs and retries.
local pvp=object()
function StaticFindObject(path)
    assert(path=="/Script/ReadyOrNot.ReadyOrNotGameMode_PVP")
    return pvp
end
local class=object()
function class:IsChildOf(base) assert(base==pvp) return self.pvp end
local gs=object({GameModeClass=class,bPvPMode=false})
function gs:IsA(path) return path=="/Script/ReadyOrNot.ReadyOrNotGameState" end
local driver=object({ServerConnection=object()})
press.F10()
press.F4()
tick()
assert(count==4 and rifle.FireRate==.04)
press.F8()
system.standalone,system.server=false,false
w.AuthorityGameMode,w.GameState,w.NetDriver=nil,gs,driver
game.now=game.now+1
tick()
assert(shown==pc.Pawn and count==4 and rifle.FireRate==.08 and lastNotice:find("Private guest"))
press.INS()
tick()
assert(menuState.open)
for _,key in ipairs({"F8","F9","F10","F11","HOME","END","DEL","PAGE_DOWN","F4"}) do
    assert(locks[key],key)
    press[key]()
    tick()
    assert(lastNotice=="Only the host can use this action",key)
    press.RETURN()
    tick()
    assert(lastNotice=="Only the host can use this action",key)
end
assert(count==4 and weapons==3 and contraband==2 and disarms==3 and rifle.FireRate==.08)
assert(pc.Pawn.RunSpeed==300 and moves.MovementMode==1 and capsule.collision==3)
for _,key in ipairs({"F1","F2","F3","SCROLL_LOCK","F5","F6","F7","PAGE_UP"}) do assert(not locks[key],key) end
press.F1()
press.F2()
press.F3()
press.SCROLL_LOCK()
press.F7()
if not menuState.esp then press.F5() end
if not menuState.aim then press.F6() end
local prev=draws
tick()
assert(draws==prev+1 and hint and menuState.zoneName=="Head")
assert(rifle.RecoilFireStrength==0 and rifle.RecoilAngleStrength==0 and not flash.bEnabled and menuState.effects.sway)
press.PAGE_UP()
tick()
assert(not shown)
press.PAGE_UP()
tick()
assert(shown==pc.Pawn)
press.F1()
gi.SessionType=2
tick()
assert(not shown and not hint and rifle.RecoilFireStrength==6 and rifle.RecoilAngleStrength==.08 and flash.bEnabled)
for _,kind in ipairs({0,1,2,4}) do gi.SessionType=kind tick() assert(not shown) end
gi.SessionType=3
local function blocked(obj,key,value)
    local old=obj[key]
    obj[key]=value
    tick()
    assert(not shown,key)
    obj[key]=old
end
blocked(gi,"public",true)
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
assert(shown==pc.Pawn and locks.F10)
press.F10()
system.server,w.AuthorityGameMode=true,gm
driver.ServerConnection=nil
tick()
assert(not locks.F10 and count==4)
press.F10()
tick()
assert(count==5)
print("OK - private guests, host-only commands, visibility changes, reconnect and return to hosting")
