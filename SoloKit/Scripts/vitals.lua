local M = {}

function M.health(player)
    local hp,limit = player:GetCurrentHealth(),player:GetMaxHealth()
    if not hp or not limit or limit<=0 then return end
    return math.ceil(math.max(0,hp)), math.ceil(limit)
end

function M.ammo(player)
    local weapon = player:GetEquippedWeapon()
    if not weapon or not weapon:IsValid()
        or not weapon:IsA("/Script/ReadyOrNot.BaseMagazineWeapon") then return end

    -- MagIndex is zero-based. UE4SS exposes the magazine array starting at 1.
    local mags,index = weapon.Magazines,weapon.MagIndex
    if not mags or not index or index<0 or index>=#mags then return end
    local loaded = weapon:GetAmmo()
    if not loaded or loaded<0 then return end
    -- A tactical reload can put a chambered round above nominal capacity.
    loaded = math.floor(loaded)
    if weapon.bInfiniteAmmo then return loaded,"INF" end
    local reserve = 0
    for i=1,#mags do
        if i~=index+1 then
            local rounds = mags[i].Ammo
            if not rounds or rounds<0 then return loaded end
            reserve = reserve+rounds
        end
    end
    return loaded,math.floor(reserve)
end

return M
