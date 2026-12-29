-- Per-instance settings for the local player's equipment and camera.
-- The keys live in main.lua: several options share one key there.
local Utilities = require("utilities")
local Interactions = require("interactions")
local Effects = {}
Effects.__index = Effects
Effects.options = {
    {id="recoil",label="Remove Recoil"},
    {id="kick",label="Remove Knockback"},
    {id="flash",label="No Flash / Toxic / Hurt FX"},
    {id="rapid",label="Rapid Fire"},
    {id="sway",label="No Sway"},
    {id="ammo",label="Infinite Ammo"},
    {id="utilities",label="Infinite Utilities"},
    {id="health",label="Infinite Health"},
    {id="god",label="God Mode"},
    {id="instant",label="Instant Interactions"},
}

function Effects.new()
    return setmetatable({},Effects)
end

function Effects:index(id)
    for i,opt in ipairs(self.options) do
        if opt.id==id then return i end
    end
end

function Effects:toggle(i)
    local opt=self.options[i]
    self[opt.id]=not self[opt.id]
    if opt.id=="rapid" and self.rapid then return "Rapid Fire   /   2x" end
    return opt.label..(self[opt.id] and " on" or " off")
end

-- Options that share a key. `on` is the new state of every option, or the
-- one option to switch on while the others go off. Each option keeps its
-- own switching, so whatever it changed is put back. The message names
-- the option that changed last.
function Effects:set(ids,on)
    local message
    for _,id in ipairs(ids) do
        if self[id]~=(on==true or on==id) then message=self:toggle(self:index(id)) end
    end
    return message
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

-- Entries in the player's post-processing list, each with the game's own call
-- to stop it while it is already running. No Flash / Toxic / Hurt FX suppresses all of them.
local suppressed={{"Flashbang","StopFlashbangEffect"},{"ToxicGas","StopToxicGasEffect"},{"Injury","StopInjuryEffects"}}
-- On every hit the game looks this injury layer up by name and indexes the list
-- with the result unchecked. A disabled layer gives -1 and closes the game, so
-- the layer stays enabled and its group is stopped again instead, each frame
-- the game has started it. The game only stops an enabled group.
local injury="Injury"
local kept="Hit_RadialBlur"

-- A game function is a UFunction object here, a plain function in the tests.
local function callable(f) return type(f)=="function" or valid(f) end

local function effectEntry(pp,name)
    local effects=pp.PostProcessEffects
    for i=1,#effects do
        local effect=effects[i]
        if effect.EffectName:ToString()==name then return effect end
    end
end

-- Remember every layer the game configured, so a toggle off puts back exactly
-- what was there. Never keep a reference into a UE array: find it by name.
local function restoreFlash(self)
    local saved=self.visual
    self.visual=nil
    if not saved or not valid(saved.pp) then return end
    for _,entry in ipairs(saved) do
        local effect=effectEntry(saved.pp,entry.name)
        if effect then
            local layers=effect.PostProcesses
            for i=1,#layers do
                local layer=layers[i]
                local enabled=entry.layers[layer.EffectName:ToString()]
                if enabled~=nil then layer.bEnabled=enabled end
            end
            effect.bEnabled=entry.enabled
        end
    end
end

-- Stop again the groups that kept a layer, once the game has started them.
local function stopAgain(saved)
    local pp=saved.pp
    if not valid(pp) then return end
    for _,entry in ipairs(saved) do
        if entry.kept then
            local effect=effectEntry(pp,entry.name)
            local stop=pp[entry.stop]
            if effect and effect.bStarted and callable(stop) then stop(pp) end
        end
    end
end

local function updateFlash(self,pp)
    local saved=self.visual
    if saved then
        if same(saved.pp,pp) then return stopAgain(saved) end
        restoreFlash(self)
    end
    if not valid(pp) then return end
    saved={pp=pp}
    for _,pair in ipairs(suppressed) do
        local effect=effectEntry(pp,pair[1])
        if effect then
            local entry={name=pair[1],enabled=effect.bEnabled,layers={},stop=pair[2],kept=pair[1]==injury}
            saved[#saved+1]=entry
            local stop=pp[pair[2]]
            if effect.bStarted and callable(stop) then stop(pp) end
            if not entry.kept then effect.bEnabled=false end
            local layers=effect.PostProcesses
            for i=1,#layers do
                local layer=layers[i]
                local name=layer.EffectName:ToString()
                if name~=kept then
                    entry.layers[name]=layer.bEnabled
                    layer.bEnabled=false
                end
            end
        end
    end
    if #saved>0 then self.visual=saved end
end

-- Both options write to the officer the host owns, so both are host only.
-- God mode is the game's own flag on the character: damage stops at the source.
local function restoreGod(self)
    local saved=self.god_state
    self.god_state=nil
    if saved and valid(saved.player) and saved.value~=nil then saved.player.bGodMode=saved.value end
end

local function updateGod(self,player)
    if not self.god then return restoreGod(self) end
    local saved=self.god_state
    if not saved or not same(saved.player,player) then
        restoreGod(self)
        saved={player=player,value=player.bGodMode}
        self.god_state=saved
    end
    if saved.value~=nil then player.bGodMode=true end
end

-- ELimbType: right leg, left leg, right arm, left arm, head. The limb pools
-- drive limping, aim and bleeding, so they stay full with the body.
local limbs={1,2,3,4,5}

-- Infinite Health still takes the hit, with every hit reaction and injury
-- cue. The component's own unlimited flag stops the count from dropping,
-- and each frame refills any pool that dropped anyway.
local function restoreHealth(self)
    local saved=self.unlimited
    self.unlimited=nil
    if saved and valid(saved.health) and saved.health.SetUnlimitedResource then
        saved.health:SetUnlimitedResource(saved.value)
    end
end

local function updateHealth(self,player)
    if not self.health then return restoreHealth(self) end
    local saved=self.unlimited
    if not saved or not same(saved.player,player) then
        restoreHealth(self)
        local health=player.GetHealthComponent and player:GetHealthComponent()
        saved={player=player,health=health,value=valid(health) and health.IsUnlimitedResourceEnabled
               and health:IsUnlimitedResourceEnabled() or false}
        self.unlimited=saved
        if valid(health) and health.SetUnlimitedResource then health:SetUnlimitedResource(true) end
    end
    local health=saved.health
    if not valid(health) then return end
    if player.GetCurrentHealth and player:GetCurrentHealth()<player:GetMaxHealth()
        and health.SetCurrentResourceToMax then health:SetCurrentResourceToMax() end
    if health.IsLimbFullHealth and health.SetCurrentLimbHealthToMax then
        for _,limb in ipairs(limbs) do
            if not health:IsLimbFullHealth(limb) then health:SetCurrentLimbHealthToMax(limb) end
        end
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
    -- Host only: the clocks, items and animations belong to the host.
    if self.instant then
        self.holds=self.holds or Interactions.new()
        self.holds:step(player,now)
    elseif self.holds then
        self.holds:reset()
        self.holds=nil
    end
    if self.health or self.unlimited then updateHealth(self,player) end
    if self.god or self.god_state then updateGod(self,player) end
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
    if self.holds then self.holds:reset() self.holds=nil end
    restoreHealth(self)
    restoreGod(self)
    restoreGun(self)
    restoreFlash(self)
    for _,opt in ipairs(self.options) do self[opt.id]=false end
end

return Effects
