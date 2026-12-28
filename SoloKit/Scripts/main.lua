local H = require("UEHelpers")
local targets = require("targets")
local items = require("items")
local UI = require("overlay")
local esp = require("esp")
local movement = require("movement").new()
local effects = require("effects").new()
local interactions = require("interactions")
local cone = 18 -- half-angle in degrees
local state = {esp=false, aim=false, surrendered=false, vitals=true, open=false, row=1, zone=2,
               zoneName=targets.zones[2],movement=movement,effects=effects,values={}}
local hud, worldId, playerId, mode, lock, hideAt, lastError
local surrenderAt, attempts, disarmed
local actions = {}
local insertPressed,blockedHud,blockedUntil,lastBlock
-- One list controls the menu, the shortcuts and Enter on a selected row.
-- F1 and F2 each serve two rows, and the Ctrl key picks the second one.
local HEALTH,SUPPLIES,WEAPON,RAPID,ESP,AIM,CIVILIANS,SUSPECTS,SURRENDER,ARREST_CIVILIANS,ARREST_SUSPECTS,
      TARGET_SURRENDERED,SECURE,WEAPONS,CONTRABAND,HUD,NOCLIP,SPEED,FLASH,INSTANT = 1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20
local shortcuts={"F1","F2","F3","F4","F5","F6","F7","F8","F9","F10","F11","F1","F2","HOME","END","PAGE_UP",
                "DEL","PAGE_DOWN","SCROLL_LOCK","NUM_THREE"}
local ctrlRows={[TARGET_SURRENDERED]=true,[SECURE]=true}
local guestLocks={}
for _,id in ipairs({HEALTH,SUPPLIES,RAPID,CIVILIANS,SUSPECTS,SURRENDER,ARREST_CIVILIANS,ARREST_SUSPECTS,SECURE,
                    WEAPONS,CONTRABAND,NOCLIP,SPEED,INSTANT}) do guestLocks[id]=true end
local supplies={"ammo","utilities"}
local weaponEffects={"recoil","kick","sway"}
-- F6 turns the aimbot on at the default aim point, walks through the other
-- ones, and turns it off after the last.
local aimCycle={}
for i=2,#targets.zones do aimCycle[#aimCycle+1]=i end
aimCycle[#aimCycle+1]=1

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

-- F11 and F10 cuff every surrendered suspect or civilian at once, the
-- suspects' bodies included, and Ctrl+F2 secures every loose item. The
-- game's own completion runs without the held interaction and its
-- animation, so the officer is never locked in place. Each step the game
-- accepts goes to the log; the officer sees the counts.
local function auto(ctx,which)
    if which==SECURE then
        local done,total=interactions.secure(ctx,items.evidence(ctx),items.available)
        return string.format("Evidence   /   Secured %d of %d",done,total)
    end
    local cuffs=interactions.handcuffs(ctx.player)
    if not cuffs then return "Auto arrest   /   No handcuffs in the level" end
    local list,bodies,name=targets.uncuffed(ctx),true,"Suspects"
    if which==ARREST_CIVILIANS then list,bodies,name=targets.list(ctx,2),false,"Civilians" end
    local done,total=interactions.arrest(ctx.player,cuffs,list,bodies)
    return string.format("%s   /   Arrested %d of %d",name,done,total)
end

-- What each menu row shows on the right. Rows without a value are commands.
local function values()
    local fx=effects
    return {
        [HEALTH]=fx.god and "GOD" or fx.health and "HEALTH" or "OFF",
        [SUPPLIES]=fx.ammo and fx.utilities and "ON" or (fx.ammo or fx.utilities) and "PART" or "OFF",
        [WEAPON]=fx.recoil and fx.kick and fx.sway and "ON" or "OFF",
        [RAPID]=fx.rapid and "ON" or "OFF",
        [ESP]=state.esp and "ON" or "OFF",
        [AIM]=state.aim and state.zoneName:upper() or "OFF",
        [TARGET_SURRENDERED]=state.surrendered and "ON" or "OFF",
        [HUD]=state.vitals and "ON" or "OFF",
        [NOCLIP]=state.movement.flight and "ON" or "OFF",
        [SPEED]=state.movement.speed>1 and state.movement.speed.."x" or "OFF",
        [FLASH]=fx.flash and "ON" or "OFF",
        [INSTANT]=fx.instant and "ON" or "OFF",
    }
end

local function refresh()
    if not hud then return end
    state.values=values()
    hud:update(state)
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
        elseif id==HEALTH then
            -- Infinite Health, then God Mode, then off again.
            local next
            if effects.god then next=false elseif effects.health then next="god" else next="health" end
            notify(ctx,effects:set({"health","god"},next) or "Health options unchanged")
        elseif id==SUPPLIES then
            local on=not (effects.ammo and effects.utilities)
            effects:set(supplies,on)
            notify(ctx,"Infinite Ammo and Utilities   "..(on and "on" or "off"))
        elseif id==WEAPON then
            local on=not (effects.recoil and effects.kick and effects.sway)
            effects:set(weaponEffects,on)
            notify(ctx,"Remove Recoil / Knockback / Sway   "..(on and "on" or "off"))
        elseif id==RAPID then
            notify(ctx,effects:toggle(effects:index("rapid")))
        elseif id==ESP then
            state.esp = not state.esp
            notify(ctx,state.esp and "ESP on" or "ESP off")
        elseif id==AIM then
            local message
            if not state.aim then
                state.aim,state.zone=true,aimCycle[1]
                message="Aimbot on   /   Hold right mouse button   /   "
            else
                local at=1
                for i,zone in ipairs(aimCycle) do if zone==state.zone then at=i end end
                if at<#aimCycle then
                    state.zone=aimCycle[at+1]
                    message="Aim point   /   "
                else
                    state.aim=false
                end
            end
            state.zoneName=targets.zones[state.zone]
            notify(ctx,message and message..state.zoneName or "Aimbot off")
        elseif id==CIVILIANS or id==SUSPECTS then
            local moved,total = targets.gather(ctx,id==CIVILIANS and 2 or 1)
            local name = id==CIVILIANS and "Civilians" or "Suspects"
            notify(ctx,string.format("%s   /   Teleported %d of %d",name,moved,total))
        elseif id==SURRENDER then
            attempts = 0
            surrender(ctx)
        elseif id==ARREST_SUSPECTS or id==ARREST_CIVILIANS or id==SECURE then
            notify(ctx,auto(ctx,id))
        elseif id==TARGET_SURRENDERED then
            state.surrendered = not state.surrendered
            notify(ctx,"Target surrendered suspects   "..(state.surrendered and "on" or "off"))
        elseif id==WEAPONS or id==CONTRABAND then
            local moved,total = items.gather(ctx,id==WEAPONS)
            local name = id==WEAPONS and "Weapons" or "Contraband"
            notify(ctx,string.format("%s   /   Teleported %d of %d",name,moved,total))
        elseif id==HUD then
            state.vitals = not state.vitals
            notify(ctx,state.vitals and "Player HUD on" or "Player HUD off")
        elseif id==NOCLIP then
            notify(ctx,movement:toggle(ctx))
        elseif id==SPEED then
            notify(ctx,movement:cycle(ctx.player))
        elseif id==FLASH then
            notify(ctx,effects:toggle(effects:index("flash")))
        elseif id==INSTANT then
            notify(ctx,effects:toggle(effects:index("instant")))
        end
    end
    refresh()
end

-- Ctrl held when a queued key is handled picks the second row of that key.
local function held(ctx)
    local pc=ctx.pc
    return pc:IsInputKeyDown({KeyName=FName("LeftControl")})==true
        or pc:IsInputKeyDown({KeyName=FName("RightControl")})==true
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
        hud = UI.new(shortcuts,ctx.guest and guestLocks or nil,ctrlRows)
        if hud then
            refresh()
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
        if hud then hud:vitals(nil) hud:aimHint(nil) hud:hideAfter(0) end
        lock=nil
        return
    end
    local ctrl=held(ctx)
    for _,a in ipairs(queue) do command(ctx,a.ctrl and ctrl and a.ctrl or a.id) end
    effects:step(ctx.player,ctx.now)
    local notice=not ctx.guest and movement:step(ctx)
    if notice then
        notify(ctx,notice)
        refresh()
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
        if draw then esp.draw(ctx,hud,suspects,civilians,allies,lock)
        else hud:hideAfter(0) end
    end
end

-- Each key is bound once. Its entry names the row for a plain press and,
-- for F1 and F2, the row Ctrl picks instead.
local function bind(key,action,menuOnly)
    RegisterKeyBind(key,function()
        if worldId and (not menuOnly or state.open) then actions[#actions+1]=action end
    end)
end
RegisterKeyBind(Key.INS,function() insertPressed=true end)
bind(Key.UP_ARROW,{id="up"},true)
bind(Key.DOWN_ARROW,{id="down"},true)
bind(Key.RETURN,{id="enter"},true)
local keys={}
for id,key in ipairs(shortcuts) do
    local action=keys[key] or {}
    if ctrlRows[id] then action.ctrl=id else action.id=id end
    keys[key]=action
end
for key,action in pairs(keys) do bind(Key[key],action) end

-- One pass per engine frame. No asynchronous timer or queued catch-up work.
LoopInGameThreadAfterFrames(1,function()
    local ok,err = pcall(step)
    if not ok then
        if lastError~=err then log(tostring(err)) lastError=err end
        pcall(reset)
    end
end)
log("Loaded. Press INS for the menu or session status.")
