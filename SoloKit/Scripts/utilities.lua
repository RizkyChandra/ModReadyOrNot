-- Only the local officer's inventory in solo play or on the co-op host.
local Utilities={}
Utilities.__index=Utilities
local root="/Script/ReadyOrNot."
local function valid(o) return o and o:IsValid() end

function Utilities.new()
    return setmetatable({changed={}},Utilities)
end

-- Only revert resources this instance actually switched on.
local function restore(self,present)
    for id,resource in pairs(self.changed) do
        if not present or not present[id] then
            self.changed[id]=nil
            if valid(resource) and resource.bUnlimited then resource:SetUnlimitedResource(false) end
        end
    end
end

function Utilities:reset()
    restore(self)
    self.inventory,self.stock,self.gear,self.nextScan=nil,nil,nil,nil
end

local function supply(self,resource,present)
    if not valid(resource) then return end
    local id=resource:GetAddress()
    present[id]=true
    if not resource.bUnlimited then
        self.changed[id]=resource
        if resource:IsDepleted() then resource:SetCurrentResourceToMax() end
        resource:SetUnlimitedResource(true)
    end
end

-- Each grenade, wedge or charge is a separate actor. A deployed one can
-- still be in use in the world, so leave it alone and issue a fresh item.
local function replace(player,inventory,slot)
    if not valid(slot.class) then return false end
    local p=player:K2_GetActorLocation()
    local item=player:GetWorld():SpawnActor(slot.class,{X=p.X,Y=p.Y,Z=p.Z},{Pitch=0,Yaw=0,Roll=0})
    if not valid(item) then return false end
    -- Several grenade blueprints default to IT_MAX until assigned a slot.
    item.ItemType=slot.kind
    if inventory:AddInventoryItem(item) then return true end
    if valid(item) and not item.bInInventory then item:K2_DestroyActor() end
    return false
end

function Utilities:step(player,now)
    if self.nextScan and now<self.nextScan then return end
    local inv=player.InventoryComp
    if not valid(inv) then self:reset() return end
    local id=inv:GetAddress()
    if self.inventory~=id then self:reset() self.inventory=id end
    self.nextScan=now+.15

    local stock,gear,resources={},{},{}
    local sameLoadout=false
    local items=inv.InventoryItems
    for i=1,#items do
        local item=items[i]
        if valid(item) and item.bInInventory then
            if item:IsA(root.."BaseGrenade") or item:IsA(root.."DoorJam") or item:IsA(root.."C2Explosive") then
                local class,kind=item:GetClass(),item.ItemType
                local key=class:GetAddress()..":"..kind
                local slot=stock[key] or {class=class,kind=kind,count=0}
                slot.count=slot.count+1
                stock[key]=slot
            elseif not item.bDropping then
                -- Ignore inventory teardown and loadout replacement. At least
                -- one persistent piece of equipment must still be present.
                local address=item:GetAddress()
                gear[address]=true
                if self.gear and self.gear[address] then sameLoadout=true end
                if item:IsA(root.."Chemlight") then supply(self,item.Ammo,resources)
                elseif item:IsA(root.."Pepperspray") then supply(self,item.AmmoComponent,resources) end
            end
        end
    end
    restore(self,resources)

    local added=false
    if sameLoadout then
        for key,previous in pairs(self.stock) do
            local slot=stock[key] or {class=previous.class,kind=previous.kind,count=0}
            for _=slot.count+1,previous.count do
                if not replace(player,inv,slot) then break end
                slot.count=slot.count+1
                stock[key]=slot
                added=true
            end
            -- Picking up a placed wedge can temporarily exceed the original
            -- count. Never increase the refill target after a pickup.
            slot.count=math.min(slot.count,previous.count)
        end
    end
    self.stock,self.gear=stock,gear
    if added then inv:RefreshItemCategories() end
end

return Utilities
