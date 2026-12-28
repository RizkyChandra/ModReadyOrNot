local H = require("UEHelpers")
local targets = require("targets")
local items = require("items")
local UI = require("overlay")
local esp = require("esp")
local movement = require("movement").new()
local effects = require("effects").new()
local interactions = require("interactions")
local cone = 18 -- half-angle in degrees
local state = {esp=false, aim=false, surrendered=false, vitals=true, minimap=false, open=false, row=1, zone=2,
               zoneName=targets.zones[2],movement=movement,effects=effects}
local hud, worldId, playerId, mode, lock, hideAt, lastError
local surrenderAt, attempts, disarmed
local actions = {}
local insertPressed,blockedHud,blockedUntil,lastBlock
local shortcuts = {"F5","F6","F7","F11","F8","F9","F10","HOME","END","PAGE_UP","M","DEL","PAGE_DOWN"}
local effectOffset=#shortcuts
-- One list controls the menu, direct shortcuts, and Enter on a selected row.
local hostKeys={F8=true,F9=true,F10=true,HOME=true,END=true,DEL=true,PAGE_DOWN=true}
local guestLocks={}
for i,key in ipairs(shortcuts) do guestLocks[i]=hostKeys[key] end
for i,opt in ipairs(effects.options) do
    shortcuts[effectOffset+i]=opt.key
    if opt.hostOnly then guestLocks[effectOffset+i]=true end
end
-- Numpad 4 to 6 cuff everyone or secure everything through the game's own
-- completion, so they stay host-only like the other mission commands.
local autos={"NUM_FOUR","NUM_FIVE","NUM_SIX"}
local autoOffset=#shortcuts
for i,key in ipairs(autos) do shortcuts[autoOffset+i]=key guestLocks[autoOffset+i]=true end

local function log(msg) print("[SoloKit] "..msg.."\n") end
local function valid(o) return o and o:IsValid() end

local function reset()
    movement:reset()
    effects:reset()
    if hud then hud:destroy() end
    hud, worldId, playerId, mode, lock, hideAt = nil,nil,nil,nil,nil,nil
    surrenderAt = nil
    state.open = false
    actions = {}
end

-- ESessionType on ReadyOrNotGameInstance.
local NONE, SINGLE, PUBLIC, FRIENDS = 0, 1, 2, 3
local GUEST = "Co-op guest"
local pvpPath = "/Script/ReadyOrNot.ReadyOrNotGameMode_PVP"
local pvpClass
local function atStation(world)
    local name=world:GetFName():ToString():lower()
    name=name:gsub("^ron_dlc%d+_station","ron_station"):gsub("^ron_station_dlc%d+","ron_station")
    return name=="ron_station" or name=="ron_station_core" or name=="ron_station_lobbygamemode"
        or name=="ron_station_multiplayerlobby" or name=="ron_station_mplobby"
end

local function session(world,system)
    local gm,gi = world.AuthorityGameMode,world.OwningGameInstance
    if not valid(gi) then return nil,"Waiting for the game instance" end
    if system:IsDedicatedServer(world) or gi:IsPlayingReplay() then return nil,"Unavailable in this game mode" end
    local kind = gi.SessionType
    if not system:IsServer(world) then
        -- Connected guests can report NONE even at a playable station.
        -- The connection and replicated game state determine the guest role.
        if kind~=NONE and kind~=PUBLIC and kind~=FRIENDS then
            return nil,"Waiting for a co-op session"
        end
        if valid(gm) or system:IsStandalone(world) then return nil,"Waiting for the guest role" end
        local driver,gs=world.NetDriver,world.GameState
        if not valid(driver) or not valid(driver.ServerConnection) then return nil,"Waiting for the host connection" end
        if not valid(gs) or not gs:IsA("/Script/ReadyOrNot.ReadyOrNotGameState") then
            return nil,"Waiting for the co-op game state"
        end
        if gs.bPvPMode~=false then return nil,"Waiting for a non-PvP game state" end
        -- Only a known station can be playable before the mission class arrives.
        if not valid(gs.GameModeClass) then
            if atStation(world) then return GUEST end
            return nil,"Waiting for the mission game mode"
        end
        if not valid(pvpClass) then pvpClass=StaticFindObject(pvpPath) end
        if valid(pvpClass) and not gs.GameModeClass:IsChildOf(pvpClass) then return GUEST end
        return nil,"Requires a verified co-op game mode"
    end
    if not valid(gm) or gm:IsA(pvpPath) then return nil,"Waiting for a co-op game mode" end
    if kind==PUBLIC then return "Public host" end
    if kind==FRIENDS then return "Private host" end
    if (kind==SINGLE or kind==NONE) and not valid(world.NetDriver)
        and system:IsStandalone(world) then return "Singleplayer" end
    return nil,"Waiting for singleplayer or co-op"
end

-- Recheck the current viewport and session before consuming any input.
local function context()
    local viewport = H.GetGameViewportClient()
    if not valid(viewport) then return end
    local world = viewport.World
    if not valid(world) then return end
    local system, game = H.GetKismetSystemLibrary(), H.GetGameplayStatics()
    local current,reason = session(world,system)
    if not current then return nil,reason end
    local pc = game:GetPlayerController(world,0)
    if not valid(pc) or not pc:IsLocalPlayerController() or pc.bIsReplaySpectator then
        return nil,"Waiting for local player control"
    end
    local p = pc.Pawn
    if not valid(p) or not p:IsA("/Script/ReadyOrNot.PlayerCharacter")
        or not p:IsLocallyControlled() or p:IsDeadOrUnconscious()
        or not valid(pc.PlayerCameraManager) then return nil,"Waiting for your officer and camera" end
    return {pc=pc, player=p, world=world, mode=current, guest=current==GUEST,
            cam=pc.PlayerCameraManager, system=system, game=game,
            math=H.GetKismetMathLibrary(), now=game:GetRealTimeSeconds(world),
            paused=game:IsGamePaused(world) or pc.bShowMouseCursor}
end

local function notify(ctx,msg)
    log(msg)
    if hud then hud:notify(msg) hideAt=ctx.now+3 end
end

-- F10 orders every conscious, unrestrained NPC to surrender and takes the
-- weapons of every uncuffed suspect, including bodies. Ask again while the
-- game's own surrender state catches up with the order. Disarm runs once.
local function surrender(ctx)
    local count,total = targets.surrender(ctx)
    attempts = attempts+1
    if attempts==1 then
        local dropped,armed,unknown = targets.disarm(ctx)
        disarmed = armed>0 and string.format("Disarmed %d of %d",dropped,armed) or "No armed suspects"
        if unknown>0 then disarmed=disarmed.."   /   "..unknown.." unchecked" end
    end
    if count < total and attempts < 4 then
        surrenderAt = ctx.now+.3
    else
        surrenderAt = nil
        notify(ctx,string.format("Surrendered   /   %d of %d",count,total).."   /   "..disarmed)
    end
end

-- Numpad 4 and 5 cuff every surrendered suspect or civilian at once, the
-- suspects' bodies included, and Numpad 6 secures every loose item. The
-- game's own completion runs without the held interaction and its
-- animation, so the officer is never locked in place. The step the game
-- accepted goes to the log; the officer sees the counts.
local function auto(ctx,which)
    if which==3 then
        local list=items.evidence(ctx)
        local done,total,how=interactions.secure(ctx,list,items.available)
        log(string.format("Auto   /   Evidence   %d of %d   %s",done,total,how or "refused"))
        return string.format("Evidence   /   Secured %d of %d",done,total)
    end
    local cuffs=interactions.handcuffs(ctx.player)
    if not cuffs then return "Auto arrest   /   No handcuffs in the inventory" end
    local list,bodies,name=targets.uncuffed(ctx),true,"Suspects"
    if which==2 then list,bodies,name=targets.list(ctx,2),false,"Civilians" end
    local done,total,how=interactions.arrest(ctx.player,cuffs,list,bodies)
    log(string.format("Auto   /   %s   %d of %d   %s",name,done,total,how or "refused"))
    return string.format("%s   /   Arrested %d of %d",name,done,total)
end

local function command(ctx, id)
    if id == "menu" then
        state.open = not state.open
        if hud then hud:notify(nil) end
    elseif id=="up" or id=="down" then
        state.row = (state.row-1+(id=="up" and -1 or 1))%#shortcuts+1
    else
        if id=="enter" then id=state.row end
        state.row = id
        if ctx.guest and guestLocks[id] then
            notify(ctx,"Only the host can use this action")
        elseif id == 1 then
            state.esp = not state.esp
            notify(ctx,state.esp and "ESP on" or "ESP off")
        elseif id == 2 then
            state.aim = not state.aim
            notify(ctx,state.aim and "Aimbot on   /   Hold right mouse button" or "Aimbot off")
        elseif id == 3 then
            state.zone = state.zone%#targets.zones+1
            state.zoneName = targets.zones[state.zone]
            notify(ctx,"Aim point   /   "..state.zoneName)
        elseif id == 4 then
            state.surrendered = not state.surrendered
            notify(ctx,"Target surrendered suspects   "..(state.surrendered and "on" or "off"))
        elseif id == 5 or id == 6 then
            local moved,total = targets.gather(ctx,id==5 and 2 or 1)
            local name = id==5 and "Civilians" or "Suspects"
            notify(ctx,string.format("%s   /   Teleported %d of %d",name,moved,total))
        elseif id == 7 then
            attempts = 0
            surrender(ctx)
        elseif id == 8 or id == 9 then
            local moved,total = items.gather(ctx,id==8)
            local name = id==8 and "Weapons" or "Contraband"
            notify(ctx,string.format("%s   /   Teleported %d of %d",name,moved,total))
        elseif id == 10 then
            state.vitals = not state.vitals
            notify(ctx,state.vitals and "Player HUD on" or "Player HUD off")
        elseif id == 11 then
            state.minimap = not state.minimap
            notify(ctx,state.minimap and "Minimap on" or "Minimap off")
        elseif id == 12 then
            notify(ctx,movement:toggle(ctx))
        elseif id == 13 then
            notify(ctx,movement:cycle(ctx.player))
        elseif id<=autoOffset then
            notify(ctx,effects:toggle(id-effectOffset))
        else
            notify(ctx,auto(ctx,id-autoOffset))
        end
    end
    if hud then hud:update(state) end
end

local function dismissBlock()
    if blockedHud then blockedHud:destroy() blockedHud=nil end
end

local function step()
    -- Insert can request a status message even before gameplay is enabled.
    -- Consume it once here so a blocked press never carries into a mission.
    local pressed=insertPressed
    insertPressed=false
    local ctx,reason = context()
    if not ctx then
        reset()
        if blockedHud and (os.clock()>=blockedUntil or not blockedHud:alive() or reason~=lastBlock) then
            dismissBlock()
        end
        if pressed or (reason and reason~=lastBlock) then
            log((pressed and "Insert" or "Inactive").."   /   "..(reason or "Waiting for a supported session"))
        end
        lastBlock=reason
        if pressed then
            blockedHud=blockedHud or UI.new()
            if blockedHud then
                blockedUntil=os.clock()+4
                blockedHud:notify(reason or "Waiting for a supported session")
            end
        end
        return
    end
    dismissBlock()
    lastBlock=nil
    if worldId ~= ctx.world:GetAddress() or playerId ~= ctx.player:GetAddress() or mode ~= ctx.mode then
        reset()
        worldId,playerId,mode = ctx.world:GetAddress(),ctx.player:GetAddress(),ctx.mode
        log(mode.." session ready")
    end
    if hud and not hud:alive() then hud:destroy() hud=nil end
    if not hud then
        hud = UI.new(shortcuts,ctx.guest and guestLocks or nil)
        if hud then
            hud:update(state)
            notify(ctx,ctx.guest and GUEST.."   /   Press INS for Solo Kit"
                or "Solo Kit   /   Press INS to open the menu")
        end
    end
    local queue = actions
    actions = {}
    if pressed then
        command(ctx,"menu")
        log(hud and (state.open and "Menu opened" or "Menu closed") or "Insert   /   Waiting for the game HUD")
    end
    if ctx.paused then
        if hud then hud:vitals(nil) hud:aimHint(nil) hud:minimap(nil) hud:hideAfter(0) end
        lock=nil
        return
    end
    for _,id in ipairs(queue) do command(ctx,id) end
    effects:step(ctx.player,ctx.now)
    local notice=not ctx.guest and movement:step(ctx)
    if notice then
        notify(ctx,notice)
        if hud then hud:update(state) end
    end
    if hud then hud:vitals(state.vitals and ctx.player or nil,ctx.now) end
    if not ctx.guest and surrenderAt and ctx.now>=surrenderAt then surrender(ctx) end
    if hud and hideAt and ctx.now>=hideAt then hud:notify(nil) hideAt=nil end
    local aim = state.aim and not ctx.player.bAimLocked
        and ctx.pc:IsInputKeyDown({KeyName=FName("RightMouseButton")})
    local draw = hud and state.esp
    local suspects = (aim or draw) and targets.list(ctx,1)
    local path
    if aim then lock,path=targets.aim(ctx,suspects,state.zone,lock,cone,state.surrendered) else lock=nil end
    if hud then
        local civilians=draw and targets.list(ctx,2)
        local allies=draw and targets.list(ctx,3)
        hud:aimHint(path,state.zoneName,ctx.pc)
        hud:minimap(state.minimap and ctx or nil,suspects,civilians,lock)
        if draw then esp.draw(ctx,hud,suspects,civilians,allies,lock)
        else hud:hideAfter(0) end
    end
end

local function bind(key,id,menuOnly)
    RegisterKeyBind(key,function()
        if worldId and (not menuOnly or state.open) then actions[#actions+1]=id end
    end)
end
RegisterKeyBind(Key.INS,function() insertPressed=true end)
bind(Key.UP_ARROW,"up",true)
bind(Key.DOWN_ARROW,"down",true)
bind(Key.RETURN,"enter",true)
for i,key in ipairs(shortcuts) do bind(Key[key],i) end

-- One pass per engine frame. No asynchronous timer or queued catch-up work.
LoopInGameThreadAfterFrames(1,function()
    local ok,err = pcall(step)
    if not ok then
        if lastError~=err then log(tostring(err)) lastError=err end
        pcall(reset)
    end
end)
log("Loaded. Press INS for the menu or session status.")
