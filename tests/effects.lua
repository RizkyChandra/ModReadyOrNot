package.path="SoloKit/Scripts/?.lua;"..package.path
local effects=require("effects").new()
local function object(t)
    function t:GetAddress() return self end
    function t:IsValid() return not self.destroyed end
    return t
end
local function gun(speed)
    local w=object({
        RecoilPattern={{Pitch=1.5,Yaw=-.4,Roll=.1},{Pitch=1.5,Yaw=.4,Roll=0}},
        RecoilAngleStrength=.075,RecoilRotationBuildup={Pitch=0,Yaw=.3,Roll=-10},
        RecoilPositionBuildup={X=.2,Y=-1,Z=4},
        RecoilFireStrength=6,RecoilFireStrengthFirst=5,RecoilRandomness=.025,
        FireRate=speed,RefireDelay=.02,BufferFireMinRefireTime=0
    })
    function w:IsA(class) return class=="/Script/ReadyOrNot.BaseMagazineWeapon" and not self.tool end
    return w
end
local function entry(name,enabled)
    return {EffectName={ToString=function() return name end},bEnabled=enabled}
end
-- The component lists its effects by name. No Flash / Toxic / Hurt FX suppresses
-- flashbang, toxic gas and injury; other entries such as CS gas stay as the game
-- set them. The injury group keeps Hit_RadialBlur, the layer the game looks up
-- unchecked on every hit, and its stop call clears the started flag as in the game.
local function post()
    local radio,flash=entry("Radio Flash",true),entry("Flashbang",true)
    flash.PostProcesses={entry("Flash",true),entry("Burn",false)}
    flash.bStarted=true
    local toxic,gas=entry("ToxicGas",true),entry("Gas",true)
    toxic.bStarted=true
    toxic.PostProcesses={entry("Toxic",true)}
    local injury=entry("Injury",true)
    injury.PostProcesses={entry("Hit_RadialBlur",true),entry("Vignette",false),entry("RedFlash",true)}
    local pp=object({PostProcessEffects={radio,flash,injury,gas,toxic},stops=0})
    function pp:StopFlashbangEffect() self.stops=self.stops+1 flash.bStarted=false end
    function pp:StopToxicGasEffect() self.stops=self.stops+1 toxic.bStarted=false end
    function pp:StopInjuryEffects() self.stops=self.stops+1 injury.bStarted=false end
    return pp,radio,flash,toxic,injury,gas
end
local pp,radio,flash,toxic,injury,gas=post()
local rifle,pistol=gun(.075),gun(.10)
local player={PlayerPostProcessingComp=pp,active=rifle}
function player:GetEquippedWeapon() return self.active end
local function toggle(i)
    effects:toggle(i)
    effects:step(player)
end
effects:step(player)
assert(rifle.FireRate==.075 and flash.bEnabled)
toggle(1)
assert(rifle.RecoilPattern[1].Pitch==0 and rifle.RecoilPattern[2].Yaw==0)
assert(rifle.RecoilRotationBuildup.Roll==0 and rifle.RecoilFireStrength==6)
toggle(2)
toggle(1)
assert(rifle.RecoilPattern[1].Pitch==1.5 and rifle.RecoilPattern[2].Yaw==.4)
assert(rifle.RecoilRotationBuildup.Roll==-10 and rifle.RecoilAngleStrength==.075)
assert(rifle.RecoilPositionBuildup.Z==0 and rifle.RecoilFireStrength==0)
toggle(1)
toggle(3)
toggle(4)
for i=1,144 do effects:step(player) end
assert(pp.stops==2 and not flash.bStarted and not flash.bEnabled)
assert(not toxic.bStarted and not toxic.bEnabled and injury.bEnabled)
-- The game must still find Hit_RadialBlur; only the other injury layers go off.
assert(injury.PostProcesses[1].bEnabled and not injury.PostProcesses[2].bEnabled)
assert(not injury.PostProcesses[3].bEnabled and gas.bEnabled)
assert(radio.bEnabled and not flash.PostProcesses[1].bEnabled)
-- A hit starts the kept layer anyway: stop the group the same frame, then leave it.
injury.bStarted=true
effects:step(player)
assert(pp.stops==3 and not injury.bStarted and injury.PostProcesses[1].bEnabled)
effects:step(player)
assert(pp.stops==3)
-- In the game the stop call is a UFunction object, not a Lua function.
local calls=0
local ufunction=setmetatable({IsValid=function() return true end},{__call=function(_,self) calls=calls+1 injury.bStarted=false end})
pp.StopInjuryEffects=ufunction
injury.bStarted=true
effects:step(player)
assert(calls==1 and not injury.bStarted)
pp.StopInjuryEffects=nil
injury.bStarted=true
effects:step(player)
assert(calls==1 and injury.bStarted and pp.stops==3)
pp.StopInjuryEffects=function(self) self.stops=self.stops+1 injury.bStarted=false end
effects:step(player)
assert(pp.stops==4 and not injury.bStarted)
assert(rifle.FireRate==.0375 and rifle.RefireDelay==.01)
player.active=pistol
effects:step(player)
assert(rifle.FireRate==.075 and rifle.RecoilFireStrengthFirst==5 and rifle.RecoilPattern[1].Yaw==-.4)
assert(rifle.RecoilPositionBuildup.Y==-1 and rifle.RecoilPositionBuildup.X==.2)
assert(pistol.FireRate==.05 and pistol.RecoilPattern[2].Pitch==0)
player.active=nil
effects:step(player)
assert(pistol.FireRate==.10 and pistol.RecoilPattern[1].Pitch==1.5 and not flash.bEnabled)

local pp2,_,flash2,toxic2,injury2,gas2=post()
player.PlayerPostProcessingComp=pp2
player.active=gun(.15)
player.active.tool=true
effects:step(player)
assert(flash.bEnabled and flash.PostProcesses[1].bEnabled and not flash.PostProcesses[2].bEnabled)
assert(toxic.bEnabled and injury.bEnabled and injury.PostProcesses[1].bEnabled)
assert(not toxic2.bEnabled and injury2.bEnabled and injury2.PostProcesses[1].bEnabled and gas2.bEnabled)
assert(not injury2.PostProcesses[3].bEnabled)
assert(not flash2.bEnabled and player.active.FireRate==.15)
player.active=rifle
effects:step(player)
assert(rifle.FireRate==.0375)
-- Do not overwrite a subsequent change made by the game.
rifle.RecoilFireStrengthFirst=9
effects:reset()
assert(rifle.RecoilFireStrengthFirst==9 and rifle.RecoilFireStrength==6)
assert(rifle.FireRate==.075 and flash2.bEnabled and not flash2.PostProcesses[2].bEnabled)
-- A layer the game had already disabled stays disabled after the toggle.
assert(toxic2.bEnabled and injury2.bEnabled and injury2.PostProcesses[1].bEnabled)
assert(not injury2.PostProcesses[2].bEnabled and injury2.PostProcesses[3].bEnabled and gas2.bEnabled and pp2.stops==2)
for _,opt in ipairs(effects.options) do assert(not effects[opt.id]) end
toggle(2)
rifle.destroyed=true
effects:reset()
assert(not effects.weapon)
print("OK - independent recoil and weapon kick, fire intervals, flash layers and weapon swaps")

-- First-person nodes have zero-based links, and their suffixes vary by graph.
local function graph()
    local anim=object({keys={},scans=0})
    function anim:IsA(class) return class=="/Script/ReadyOrNot.RoNAnimInstance_PlayerFP" end
    function anim:GetClass() return self end
    function anim:ForEachProperty(f)
        self.scans=self.scans+1
        for _,key in ipairs(self.keys) do
            f({GetFName=function() return {ToString=function() return key end} end})
        end
    end
    local function node(key,v)
        anim.keys[#anim.keys+1]=key
        anim[key]=v
    end
    local function layer(index,name)
        local seq=object({GetFName=function() return {ToString=function() return name end} end})
        local weight={Scale=.8}
        local blend={Additive={LinkID=#anim.keys},AlphaScaleBias=weight}
        node("AnimGraphNode_SequencePlayer_"..index,{Sequence=seq})
        node("AnimGraphNode_ApplyAdditive_"..index,blend)
        return weight,seq
    end
    local recoil=layer(21,"fp_mk18_add_fire")
    local idle,seq=layer(4,"fp_fiveseven_add_idle")
    anim.LastWeaponAnimData=object({Idle_FP=seq})
    local shake=layer(9,"fp_gen_shake_preset_01")
    node("AnimGraphNode_ApplyAdditive",{Additive={LinkID=-1}})
    return anim,idle,shake,recoil
end
local anim,idle,shake,fire=graph()
player.Mesh1P=object({GetAnimInstance=function() return anim end})
player.active=pistol
toggle(5)
for _=1,120 do effects:step(player) end
assert(anim.scans==1 and idle.Scale==0 and shake.Scale==0 and fire.Scale==.8)
assert(pistol.RecoilFireStrength==6 and pistol.RecoilPattern[1].Pitch==1.5)
toggle(1)
toggle(5)
assert(idle.Scale==.8 and shake.Scale==.8 and pistol.RecoilAngleStrength==0)
toggle(5)
local oldIdle,oldShake=idle,shake
anim,idle,shake,fire=graph()
effects:step(player)
assert(oldIdle.Scale==.8 and oldShake.Scale==.8 and idle.Scale==0 and shake.Scale==0)
player.active=nil
effects:step(player)
assert(idle.Scale==.8 and shake.Scale==.8 and pistol.RecoilAngleStrength==.075)
player.active=pistol
effects:step(player)
assert(idle.Scale==0 and shake.Scale==0)
shake.Scale=.7
effects:reset()
assert(idle.Scale==.8 and shake.Scale==.7 and not effects.steady and not effects.sway)
print("OK - No Sway isolates first-person idle and shake, restores on swap and respects external changes")

-- Infinite Health still takes the hit: each pool is refilled the frame it
-- drops, and the component's unlimited flag is saved and put back. God mode
-- is the character's own flag. Both follow a new pawn and restore on reset.
local function officer(god,unlimited)
    local health=object({hp=100,max=100,unlimited=unlimited or false,limbs={},refills=0,full=0})
    for i=1,5 do health.limbs[i]={hp=100} end
    function health:IsLimbFullHealth(limb) return self.limbs[limb].hp>=100 end
    function health:SetCurrentLimbHealthToMax(limb) self.limbs[limb].hp=100 self.full=self.full+1 end
    function health:IsUnlimitedResourceEnabled() return self.unlimited end
    function health:SetUnlimitedResource(on) self.unlimited=on end
    function health:SetCurrentResourceToMax() self.refills=self.refills+1 self.hp=self.max end
    local pawn=object({bGodMode=god,health=health})
    function pawn:GetCurrentHealth() return self.health.hp end
    function pawn:GetMaxHealth() return self.health.max end
    function pawn:GetHealthComponent() return self.health end
    return pawn,health
end
local function use(id,pawn)
    for i,opt in ipairs(effects.options) do if opt.id==id then effects:toggle(i) end end
    effects:step(pawn)
end
local pawn,health=officer(false,false)
use("health",pawn)
assert(effects.health and health.unlimited)
health.hp,health.limbs[3].hp=40,20
effects:step(pawn)
assert(health.hp==100 and health.limbs[3].hp==100 and health.refills==1 and health.full==1)
effects:step(pawn)
assert(health.refills==1 and health.full==1,"Full pools must not be rewritten every frame")
use("health",pawn)
assert(not effects.health and not health.unlimited and not effects.unlimited)
health.hp=50
effects:step(pawn)
assert(health.hp==50,"Damage counts again once the option is off")
-- A flag that was already on before the option is left as it was.
local other,otherHealth=officer(false,true)
use("health",other)
use("health",other)
assert(otherHealth.unlimited)
use("god",pawn)
assert(effects.god and pawn.bGodMode)
pawn.bGodMode=false
effects:step(pawn)
assert(pawn.bGodMode,"God mode is enforced every frame")
use("god",pawn)
assert(not effects.god and not pawn.bGodMode and not effects.god_state)
use("god",other)
use("god",other)
assert(other.bGodMode==false)
-- A replacement pawn must not inherit either option, and reset restores both.
use("god",pawn)
use("health",pawn)
local veteran,veteranHealth=officer(true,false)
effects:step(veteran)
assert(not pawn.bGodMode and not health.unlimited)
assert(veteran.bGodMode and veteranHealth.unlimited)
effects:reset()
assert(veteran.bGodMode and not veteranHealth.unlimited)
assert(not effects.god_state and not effects.unlimited and not effects.god and not effects.health)
-- A game update that drops either API leaves the option inert, not an error.
local bare=object({})
use("health",bare)
use("god",bare)
effects:step(bare)
assert(effects.health and effects.god)
use("health",bare)
use("god",bare)
assert(not effects.health and not effects.god and not effects.unlimited and not effects.god_state)
print("OK - Infinite Health refills every pool without blocking damage, God Mode restores its flag, both follow the pawn")
