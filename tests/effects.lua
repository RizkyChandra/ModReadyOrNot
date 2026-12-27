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
local function post()
    local radio,flash=entry("Radio Flash",true),entry("Flashbang",true)
    flash.PostProcesses={entry("Flash",true),entry("Burn",false)}
    flash.bStarted=true
    local pp=object({PostProcessEffects={radio,flash},stops=0})
    function pp:StopFlashbangEffect() self.stops=self.stops+1 flash.bStarted=false end
    return pp,radio,flash
end
local pp,radio,flash=post()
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
assert(pp.stops==1 and not flash.bStarted and not flash.bEnabled)
assert(radio.bEnabled and not flash.PostProcesses[1].bEnabled)
assert(rifle.FireRate==.0375 and rifle.RefireDelay==.01)
player.active=pistol
effects:step(player)
assert(rifle.FireRate==.075 and rifle.RecoilFireStrengthFirst==5 and rifle.RecoilPattern[1].Yaw==-.4)
assert(rifle.RecoilPositionBuildup.Y==-1 and rifle.RecoilPositionBuildup.X==.2)
assert(pistol.FireRate==.05 and pistol.RecoilPattern[2].Pitch==0)
player.active=nil
effects:step(player)
assert(pistol.FireRate==.10 and pistol.RecoilPattern[1].Pitch==1.5 and not flash.bEnabled)

local pp2,_,flash2=post()
player.PlayerPostProcessingComp=pp2
player.active=gun(.15)
player.active.tool=true
effects:step(player)
assert(flash.bEnabled and flash.PostProcesses[1].bEnabled and not flash.PostProcesses[2].bEnabled)
assert(not flash2.bEnabled and player.active.FireRate==.15)
player.active=rifle
effects:step(player)
assert(rifle.FireRate==.0375)
-- Do not overwrite a subsequent change made by the game.
rifle.RecoilFireStrengthFirst=9
effects:reset()
assert(rifle.RecoilFireStrengthFirst==9 and rifle.RecoilFireStrength==6)
assert(rifle.FireRate==.075 and flash2.bEnabled and not flash2.PostProcesses[2].bEnabled)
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
