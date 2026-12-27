local H = require("UEHelpers")
local targets = require("targets")
local items = require("items")
local UI = require("overlay")
local esp = require("esp")
local movement = require("movement").new()
local effects = require("effects").new()
local cone = 18 -- half-angle in degrees
local state = {esp=false, aim=false, vitals=true, open=false, row=1, zone=2,
               zoneName=targets.zones[2],movement=movement,effects=effects}
local hud, worldId, playerId, mode, lock, hideAt, lastError
local surrenderAt, attempts
local actions = {}
local shortcuts = {"F5","F6","F7","F8","F9","F10","F11","HOME","END","PAGE_UP","DEL","PAGE_DOWN"}
local effectOffset=#shortcuts
-- One list controls the menu, direct shortcuts, and Enter on a selected row.
local hostKeys={F8=true,F9=true,F10=true,F11=true,HOME=true,END=true,DEL=true,PAGE_DOWN=true}
local guestLocks={}
for i,key in ipairs(shortcuts) do guestLocks[i]=hostKeys[key] end
for i,opt in ipairs(effects.options) do
    shortcuts[effectOffset+i]=opt.key
    if opt.id=="rapid" then guestLocks[effectOffset+i]=true end
end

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

-- ESessionType on ReadyOrNotGameInstance. A public host can be alone too.
local NONE, SINGLE, FRIENDS = 0, 1, 3
local GUEST = "Private guest"
local pvpPath = "/Script/ReadyOrNot.ReadyOrNotGameMode_PVP"
local pvpClass
local function session(world,system)
    local gm,gi = world.AuthorityGameMode,world.OwningGameInstance
    if not valid(gi) or system:IsDedicatedServer(world) or gi:IsPlayingReplay() then return end
    local kind = gi.SessionType
    if not system:IsServer(world) then
        -- Clients receive the mode class through GameState. Neither a missing
        -- authority object nor a connection by itself proves a private match.
        if kind~=FRIENDS or valid(gm) or system:IsStandalone(world) then return end
        local driver,gs=world.NetDriver,world.GameState
        if not valid(driver) or not valid(driver.ServerConnection) or not valid(gs)
            or not gs:IsA("/Script/ReadyOrNot.ReadyOrNotGameState") or gs.bPvPMode~=false
            or not valid(gs.GameModeClass) or gi:IsPublicMissionInProgress() then return end
        if not valid(pvpClass) then pvpClass=StaticFindObject(pvpPath) end
        if valid(pvpClass) and not gs.GameModeClass:IsChildOf(pvpClass) then return GUEST end
        return
    end
    if not valid(gm) or gm:IsA(pvpPath) then return end
    if kind==FRIENDS then return "Private host" end
    if (kind==SINGLE or kind==NONE) and not valid(world.NetDriver)
        and system:IsStandalone(world) then return "Singleplayer" end
end

-- Recheck the current viewport and session before consuming any input.
local function context()
    local viewport = H.GetGameViewportClient()
    if not valid(viewport) then return end
    local world = viewport.World
    if not valid(world) then return end
    local system, game = H.GetKismetSystemLibrary(), H.GetGameplayStatics()
    local current = session(world,system)
    if not current then return end
    local pc = game:GetPlayerController(world,0)
    if not valid(pc) or not pc:IsLocalPlayerController() or pc.bIsReplaySpectator then return end
    local p = pc.Pawn
    if not valid(p) or not p:IsA("/Script/ReadyOrNot.PlayerCharacter")
        or not p:IsLocallyControlled() or p:IsDeadOrUnconscious()
        or not valid(pc.PlayerCameraManager) then return end
    return {pc=pc, player=p, world=world, mode=current, guest=current==GUEST,
            cam=pc.PlayerCameraManager, system=system, game=game,
            math=H.GetKismetMathLibrary(), now=game:GetRealTimeSeconds(world),
            paused=game:IsGamePaused(world) or pc.bShowMouseCursor}
end

local function notify(ctx,msg)
    log(msg)
    if hud then hud:notify(msg) hideAt=ctx.now+3 end
end

local function surrender(ctx)
    local count,total = targets.surrender(ctx)
    attempts = attempts+1
    if count < total and attempts < 4 then
        surrenderAt = ctx.now+.3
    else
        surrenderAt = nil
        notify(ctx,string.format("Surrendered   /   %d of %d",count,total))
    end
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
        elseif id == 4 or id == 5 then
            local moved,total = targets.gather(ctx,id==4 and 2 or 1)
            local name = id==4 and "Civilians" or "Suspects"
            notify(ctx,string.format("%s   /   Teleported %d of %d",name,moved,total))
        elseif id == 6 then
            attempts = 0
            surrender(ctx)
        elseif id == 7 then
            local dropped,armed,unknown = targets.disarm(ctx)
            local msg = armed>0 and string.format("Disarmed   /   %d of %d",dropped,armed)
                or "No armed suspects found"
            if unknown>0 then msg=msg.."   /   "..unknown.." unchecked" end
            notify(ctx,msg)
        elseif id == 8 or id == 9 then
            local moved,total = items.gather(ctx,id==8)
            local name = id==8 and "Weapons" or "Contraband"
            notify(ctx,string.format("%s   /   Teleported %d of %d",name,moved,total))
        elseif id == 10 then
            state.vitals = not state.vitals
            notify(ctx,state.vitals and "Player HUD on" or "Player HUD off")
        elseif id == 11 then
            notify(ctx,movement:toggle(ctx))
        elseif id == 12 then
            notify(ctx,movement:cycle(ctx.player))
        elseif id>effectOffset then
            notify(ctx,effects:toggle(id-effectOffset))
        end
    end
    if hud then hud:update(state) end
end

local function step()
    local ctx = context()
    if not ctx then reset() return end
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
            notify(ctx,ctx.guest and "Private guest   /   Press INS for Solo Kit"
                or "Solo Kit   /   Press INS to open the menu")
        end
    end
    local queue = actions
    actions = {}
    if ctx.paused then
        if hud then hud:vitals(nil) hud:aimHint(nil) hud:hideAfter(0) end
        lock=nil
        return
    end
    for _,id in ipairs(queue) do command(ctx,id) end
    effects:step(ctx.player)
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
    if aim then lock,path=targets.aim(ctx,suspects,state.zone,lock,cone) else lock=nil end
    if hud then hud:aimHint(path,state.zoneName,ctx.pc) end
    if draw then
        esp.draw(ctx,hud,suspects,targets.list(ctx,2),lock)
    elseif hud then
        hud:hideAfter(0)
    end
end

local function bind(key,id,menuOnly)
    RegisterKeyBind(key,function()
        if worldId and (not menuOnly or state.open) then actions[#actions+1]=id end
    end)
end
bind(Key.INS,"menu")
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
log("Loaded. Press INS in singleplayer or Friends Only co-op.")
