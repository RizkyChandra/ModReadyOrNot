-- Per-instance settings for the local player's equipment and camera.
local Utilities = require("utilities")
local Effects = {}
Effects.__index = Effects
Effects.options = {
    {id="recoil",label="Remove Recoil",key="F1"},
    {id="kick",label="Remove Knockback",key="F2"},
    {id="flash",label="No Flash Effect",key="F3"},
    {id="rapid",label="Rapid Fire",key="F4",hostOnly=true},
    {id="sway",label="No Sway",key="SCROLL_LOCK"},
    {id="ammo",label="Infinite Ammo",key="NUM_ONE",hostOnly=true},
    {id="utilities",label="Infinite Utilities",key="NUM_TWO",hostOnly=true},
}

function Effects.new()
    return setmetatable({},Effects)
end

function Effects:toggle(i)
    local opt=self.options[i]
    self[opt.id]=not self[opt.id]
    if opt.id=="rapid" and self.rapid then return "Rapid Fire   /   2x" end
    return opt.label..(self[opt.id] and " on" or " off")
end

local function valid(o) return o and o:IsValid() end
local function same(a,b)
    return valid(a) and valid(b) and a:GetAddress()==b:GetAddress()
end

-- Store numbers, never a pointer into a UE array. Read back the value after
-- writing so float rounding cannot compound the fire-rate multiplier.
local function scale(saved,obj,key,factor)
    local old=saved[key]
    if not factor and not old then return end
    local value=obj[key]
    if factor then
        if value==0 or (factor>0 and value<0) or (old and value==old.applied) then return end
        obj[key]=value*factor
        saved[key]={original=value,applied=obj[key]}
    else
        if value==old.applied then obj[key]=old.original end
        saved[key]=nil
    end
end

local function rotation(saved,r,factor)
    scale(saved,r,"Pitch",factor)
    scale(saved,r,"Yaw",factor)
    scale(saved,r,"Roll",factor)
end

-- The first-person graph blends breathing and hand tremor over the weapon
-- pose. Follow the zero-based pose links instead of hardcoding node numbers.
local function swayLayers(anim)
    local nodes,layers={},{}
    anim:GetClass():ForEachProperty(function(prop)
        local key=prop:GetFName():ToString()
        if key:match("^AnimGraphNode_") then nodes[#nodes+1]=key end
    end)
    local data=anim.LastWeaponAnimData
    local idle=valid(data) and data.Idle_FP
    for _,key in ipairs(nodes) do
        if key:match("^AnimGraphNode_ApplyAdditive") then
            local src=nodes[anim[key].Additive.LinkID+1]
            if src and src:match("^AnimGraphNode_SequencePlayer") then
                local sequence=anim[src].Sequence
                if valid(sequence) then
                    local name=sequence:GetFName():ToString()
                    if same(sequence,idle) or name=="fp_gen_idle_01" or name=="fp_gen_shake_preset_01" then
                        layers[key]={}
                    end
                end
            end
        end
    end
    return layers
end

local function restoreSway(self)
    local s=self.steady
    self.steady=nil
    if not s or not valid(s.anim) then return end
    for key,saved in pairs(s.layers) do
        scale(saved,s.anim[key].AlphaScaleBias,"Scale",nil)
    end
end

local function updateSway(self,mesh)
    local anim=valid(mesh) and mesh:GetAnimInstance()
    if self.steady then
        if same(self.steady.anim,anim) then return end
        restoreSway(self)
    end
    if not valid(anim) or not anim:IsA("/Script/ReadyOrNot.RoNAnimInstance_PlayerFP") then return end
    local layers=swayLayers(anim)
    self.steady={anim=anim,layers=layers}
    for key,saved in pairs(layers) do
        scale(saved,anim[key].AlphaScaleBias,"Scale",0)
    end
end

local function tune(s,options)
    local gun=s.gun
    if not valid(gun) then return end
    -- Infinite ammo stops consumption but cannot fire a completely empty gun.
    -- Refill once per empty state, including when switching to an empty weapon.
    if options.ammo then
        if s.infinite==nil then s.infinite=gun.bInfiniteAmmo end
        if not gun.bInfiniteAmmo then gun.bInfiniteAmmo=true end
        local empty=not gun:HasAmmo()
        if empty and not s.empty then
            gun:ReplenishAmmo()
            empty=not gun:HasAmmo()
        end
        s.empty=empty
    elseif s.infinite~=nil then
        if gun.bInfiniteAmmo then gun.bInfiniteAmmo=s.infinite end
        s.infinite,s.empty=nil,nil
    end
    -- The recoil pattern drives aim. Procedural rotation and translation
    -- are separate channels on the first-person weapon.
    if options.recoil or s.rotation then
        local factor=options.recoil and 0
        scale(s,gun,"RecoilAngleStrength",factor)
        s.rotation=s.rotation or {}
        rotation(s.rotation,gun.RecoilRotationBuildup,factor)
        local pattern=gun.RecoilPattern
        for i=1,#pattern do
            s.pattern[i]=s.pattern[i] or {}
            rotation(s.pattern[i],pattern[i],factor)
        end
        if not factor then s.rotation=nil s.pattern={} end
    end
    if options.kick or s.position then
        local factor=options.kick and 0
        scale(s,gun,"RecoilFireStrength",factor)
        scale(s,gun,"RecoilFireStrengthFirst",factor)
        scale(s,gun,"RecoilRandomness",factor)
        s.position=s.position or {}
        local v=gun.RecoilPositionBuildup
        scale(s.position,v,"X",factor)
        scale(s.position,v,"Y",factor)
        scale(s.position,v,"Z",factor)
        if not factor then s.position=nil end
    end
    -- FireRate and RefireDelay are durations in seconds.
    local rate=options.rapid and .5
    scale(s,gun,"FireRate",rate)
    scale(s,gun,"RefireDelay",rate)
    scale(s,gun,"BufferFireMinRefireTime",rate)
end

local function flashEntry(pp)
    local effects=pp.PostProcessEffects
    for i=1,#effects do
        local effect=effects[i]
        if effect.EffectName:ToString()=="Flashbang" then return effect end
    end
end

local function restoreFlash(self)
    local saved=self.visual
    self.visual=nil
    if not saved or not valid(saved.pp) then return end
    local effect=flashEntry(saved.pp)
    if not effect then return end
    local layers=effect.PostProcesses
    for i=1,#layers do
        local layer=layers[i]
        local enabled=saved.layers[layer.EffectName:ToString()]
        if enabled~=nil then layer.bEnabled=enabled end
    end
    effect.bEnabled=saved.enabled
end

local function updateFlash(self,pp)
    if self.visual then
        if same(self.visual.pp,pp) then return end
        restoreFlash(self)
    end
    if not valid(pp) then return end
    local effect=flashEntry(pp)
    if not effect then return end
    local saved={pp=pp,enabled=effect.bEnabled,layers={}}
    self.visual=saved
    if effect.bStarted then pp:StopFlashbangEffect() end
    effect.bEnabled=false
    local layers=effect.PostProcesses
    for i=1,#layers do
        local layer=layers[i]
        saved.layers[layer.EffectName:ToString()]=layer.bEnabled
        layer.bEnabled=false
    end
end

local function restoreGun(self)
    restoreSway(self)
    if self.weapon then
        tune(self.weapon,{})
        self.weapon=nil
    end
end

function Effects:step(player,now)
    if self.utilities then
        self.stock=self.stock or Utilities.new()
        self.stock:step(player,now)
    elseif self.stock then
        self.stock:reset()
        self.stock=nil
    end
    if self.flash then updateFlash(self,player.PlayerPostProcessingComp)
    elseif self.visual then restoreFlash(self) end
    if not (self.recoil or self.kick or self.rapid or self.sway or self.ammo) then
        restoreGun(self)
        return
    end
    local gun=player:GetEquippedWeapon()
    if self.weapon and not same(self.weapon.gun,gun) then restoreGun(self) end
    if not self.weapon then
        if not valid(gun) or not gun:IsA("/Script/ReadyOrNot.BaseMagazineWeapon") then return end
        self.weapon={gun=gun,pattern={}}
    end
    if self.sway then updateSway(self,player.Mesh1P)
    elseif self.steady then restoreSway(self) end
    tune(self.weapon,self)
end

function Effects:reset()
    if self.stock then self.stock:reset() self.stock=nil end
    restoreGun(self)
    restoreFlash(self)
    for _,opt in ipairs(self.options) do self[opt.id]=false end
end

return Effects
