package.path="SoloKit/Scripts/?.lua;"..package.path
local fx=require("effects").new()
local keys={}
for i,opt in ipairs(fx.options) do keys[opt.id]=i end
local function object(t)
    function t:IsValid() return not self.destroyed end
    function t:GetAddress() return self.id or self end
    return t
end
local function gun(rounds,unlimited)
    local w=object({ammo=rounds,bInfiniteAmmo=unlimited,refills=0})
    function w:IsA(path) return path=="/Script/ReadyOrNot.BaseMagazineWeapon" end
    function w:HasAmmo() return self.ammo>0 end
    function w:ReplenishAmmo()
        self.refills=self.refills+1
        if not self.blocked then self.ammo=30 end
    end
    return w
end
local player={}
function player:GetEquippedWeapon() return self.active end
local rifle,pistol=gun(17,false),gun(0,false)
player.active=rifle
fx:toggle(keys.ammo)
fx:step(player,0)
assert(rifle.bInfiniteAmmo and rifle.refills==0)
player.active=pistol
fx:step(player,.1)
assert(not rifle.bInfiniteAmmo and pistol.ammo==30 and pistol.bInfiniteAmmo)
pistol.ammo,pistol.blocked=0,true
for i=1,30 do fx:step(player,i) end
assert(pistol.refills==2,"An empty weapon must not trigger a refill every frame")
local training=gun(15,true)
player.active=training
fx:step(player,31)
assert(not pistol.bInfiniteAmmo)
fx:reset()
assert(training.bInfiniteAmmo and not fx.ammo)
print("OK - empty gun, partial magazine, swaps, refill throttling and pre-existing infinite ammo")

local function resource(remaining,infinite)
    local r=object({left=remaining,bUnlimited=infinite})
    function r:IsDepleted() return self.left==0 end
    function r:SetCurrentResourceToMax() self.left=10 end
    function r:SetUnlimitedResource(value) self.bUnlimited=value end
    return r
end
local classes={}
local function item(class,kind)
    classes[class]=classes[class] or object({id=class})
    local o=object({ItemType=kind,bInInventory=true})
    function o:GetClass() return classes[class] end
    function o:IsA(path) return path=="/Script/ReadyOrNot."..class end
    function o:K2_DestroyActor() self.destroyed=true end
    return o
end
local world={created=0}
function world:SpawnActor(class,pos)
    assert(pos.X==100 and pos.Y==0 and pos.Z==85)
    self.created=self.created+1
    self.last=item(class.id,31)
    self.last.bInInventory=false
    return self.last
end
function player:GetWorld() return world end
function player:K2_GetActorLocation() return {X=100,Y=0,Z=85} end
local light,spray,other=item("Chemlight",0),item("Pepperspray",18),item("Chemlight",0)
light.Ammo,spray.AmmoComponent,other.Ammo=resource(0,false),resource(3,false),resource(5,true)
local flash,gas,door,charge=item("BaseGrenade",17),item("BaseGrenade",16),item("DoorJam",18),item("C2Explosive",18)
local gear=item("Armour",15)
local inv=object({InventoryItems={gear,light,spray,other,flash,gas,door,charge},updates=0})
function inv:AddInventoryItem(obj)
    if self.reject then return false end
    obj.bInInventory=true
    self.InventoryItems[#self.InventoryItems+1]=obj
    return true
end
function inv:RefreshItemCategories() self.updates=self.updates+1 end
player.InventoryComp=inv
player.active=rifle
fx:toggle(keys.utilities)
fx:step(player,0)
assert(light.Ammo.bUnlimited and light.Ammo.left==10)
assert(spray.AmmoComponent.bUnlimited and spray.AmmoComponent.left==3)
assert(not rifle.bInfiniteAmmo and world.created==0)
inv.InventoryItems={light,other,gas}
fx:step(player,.05)
assert(world.created==0)
fx:step(player,.2)
assert(world.created==3 and inv.updates==1 and not spray.AmmoComponent.bUnlimited)
local replaced={}
for i=4,6 do
    local o=inv.InventoryItems[i]
    replaced[o:GetClass().id]=o.ItemType
end
assert(replaced.BaseGrenade==17 and replaced.DoorJam==18 and replaced.C2Explosive==18)
assert(flash.ItemType==17 and not flash.destroyed and not door.destroyed and not charge.destroyed)
for i=1,30 do fx:step(player,i) end
assert(world.created==3 and inv.updates==1)
print("OK - individual grenade slots, wedges, charges, chemlights, spray and no duplicate refills")

inv.InventoryItems[#inv.InventoryItems+1]=door
fx:step(player,31)
table.remove(inv.InventoryItems)
fx:step(player,32)
assert(world.created==3,"A recovered wedge must not raise the refill target")
inv.reject=true
table.remove(inv.InventoryItems)
fx:step(player,33)
fx:step(player,34)
assert(world.created==4 and world.last.destroyed and inv.updates==1)
inv.InventoryItems={gear}
fx:step(player,35)
assert(world.created==4 and not light.Ammo.bUnlimited and other.Ammo.bUnlimited)
inv.InventoryItems={gear,spray}
fx:step(player,36)
assert(spray.AmmoComponent.bUnlimited)
fx:toggle(keys.utilities)
fx:step(player,37)
assert(not spray.AmmoComponent.bUnlimited and not fx.stock)
fx:toggle(keys.utilities)
fx:step(player,38)
fx:reset()
assert(not spray.AmmoComponent.bUnlimited and not fx.utilities)
print("OK - pickup cap, rejected items, loadout changes, toggle off and cleanup")
