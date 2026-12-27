local H = require("UEHelpers")

-- Mission actors often live in streamed sublevels. Asking the current world
-- for its actors includes these, without picking up an old level during travel.
return function(ctx, class)
    local results, list = {}, {}
    H.GetGameplayStatics():GetAllActorsOfClass(ctx.world,StaticFindObject("/Script/ReadyOrNot."..class),results)
    for _,ref in ipairs(results) do
        local actor = ref:get()
        if actor and actor:IsValid() then list[#list+1] = actor end
    end
    return list
end
