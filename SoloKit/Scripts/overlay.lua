-- All widgets belong to one removable, non-interactive layer on the game's HUD.
local esp = require("esp")
local vitals = require("vitals")
local minimap = require("minimap")
local UI = {}
UI.__index = UI
local function color(r,g,b,a) return {R=r,G=g,B=b,A=a or 1} end
local ink, line = color(.006,.012,.019,.97), color(.054,.083,.104)
local white, muted = color(.91,.95,1), color(.45,.56,.65)
local mint, active = color(.20,.93,.70), color(.018,.104,.098)
local red, cyan, sand = color(1,.18,.12), color(.16,.84,1), color(1,.71,.23)
local function valid(o) return o and o:IsValid() end
local function umg(name) return StaticFindObject("/Script/UMG."..name) end

local function widget(parent, kind)
    local o = StaticConstructObject(umg(kind),parent:GetOuter())
    o:SetVisibility(3) -- HitTestInvisible
    return o
end

local function place(parent, obj, x, y, w, h, z)
    local slot = parent:AddChildToCanvas(obj)
    slot:SetPosition({X=x,Y=y})
    if w then slot:SetSize({X=w,Y=h}) else slot:SetAutoSize(true) end
    if z then slot:SetZOrder(z) end
    return slot
end

local function rect(parent, x,y,w,h,c)
    local o = widget(parent,"Image")
    o:SetColorAndOpacity(c)
    place(parent,o,x,y,w,h)
    return o
end

local function tint(o,c)
    o:SetColorAndOpacity({SpecifiedColor=c,ColorUseRule=0})
end

local function text(parent, str, x,y, size,c, align)
    local o = widget(parent,"TextBlock")
    o.Font.Size = size
    o:SetText(FText(str))
    tint(o,c)
    local s = place(parent,o,x,y)
    s:SetAlignment({X=align or 0,Y=.5})
    return o
end

local labels = {"ESP", "Aimbot", "Aim point", "Target surrendered suspects",
                "Teleport all civilians", "Teleport all suspects",
                "Force surrender and disarm", "Teleport All Weapons", "Teleport All Contraband",
                "Player HUD", "Minimap", "Noclip", "Speed boost"}
local effectOptions=require("effects").options
local effectOffset=#labels
local keyNames={PAGE_UP="PGUP",PAGE_DOWN="PGDN",SCROLL_LOCK="SCRLK",NUM_ONE="NUM 1",NUM_TWO="NUM 2",
                NUM_SEVEN="NUM 7",NUM_ZERO="NUM 0",NUM_THREE="NUM 3",NUM_FOUR="NUM 4",NUM_FIVE="NUM 5",
                NUM_SIX="NUM 6"}
local breaks={[5]=true,[8]=true,[10]=true,[effectOffset+1]=true}
for i,opt in ipairs(effectOptions) do
    labels[effectOffset+i]=opt.label
end
-- The one-shot commands follow the options. They show an arrow like the
-- teleport rows and take no value.
for _,label in ipairs({"Auto arrest surrendered suspects", "Auto arrest surrendered civilians",
                       "Auto secure evidence"}) do
    labels[#labels+1]=label
end
breaks[#labels-2]=true
local function panel(layer,shortcuts,guestLocks)
    local menu = widget(layer,"CanvasPanel")
    local rowHeight=33 -- every row at this height and scale still fits a 1080p screen
    local height=144+rowHeight*#labels
    for _ in pairs(breaks) do height=height+18 end
    place(layer,menu,46,145,460,height,10)
    menu:SetRenderTransformPivot({X=0,Y=0})
    menu:SetRenderScale({X=.83,Y=.83})
    rect(menu,0,0,460,height,ink)
    rect(menu,0,0,460,4,mint)
    rect(menu,24,26,6,27,mint)
    rect(menu,34,26,6,27,mint)
    text(menu,"SOLO KIT",54,39,22,white)
    if guestLocks then text(menu,"GUEST",205,39,13,mint) end
    text(menu,"INS   CLOSE",434,39,13,muted,1)
    rect(menu,24,74,412,1,line)
    local rows,y = {},103
    for i,label in ipairs(labels) do
        if breaks[i] then
            rect(menu,24,y-12,412,1,line)
            y=y+18
        end
        local bg = rect(menu,12,y-16,436,32,active)
        local bar = rect(menu,12,y-16,4,32,mint)
        local key = text(menu,keyNames[shortcuts[i]] or shortcuts[i],28,y,14,mint)
        local locked = guestLocks and guestLocks[i]
        text(menu,label,97,y,17,locked and muted or white)
        local value = text(menu,locked and "HOST ONLY" or "",430,y,locked and 12 or 15,locked and sand or muted,1)
        rows[i]={bg=bg,bar=bar,key=key,value=value,locked=locked}
        y=y+rowHeight
    end
    rect(menu,24,height-55,412,1,line)
    text(menu,"Up / Down    Navigate",25,height-28,13,muted)
    text(menu,"Enter    Select",435,height-28,13,muted,1)
    return menu,rows
end

function UI.new(shortcuts,guestLocks)
    for _,o in ipairs(FindAllOf("W_PermanentOverlay_C") or {}) do
        if valid(o) and o:IsInViewport() and valid(o.WidgetTree) then
            local root = o.WidgetTree.RootWidget
            if valid(root) and root:IsA("/Script/UMG.CanvasPanel") then
                local layer = widget(root,"CanvasPanel")
                place(root,layer,0,0,1920,1080,2500)
                local hud = setmetatable({layer=layer,owner=o,markers={},objectives={},placed={},layout=umg("Default__WidgetLayoutLibrary")},UI)
                if shortcuts then hud.menu,hud.rows = panel(layer,shortcuts,guestLocks) end
                hud.toast = widget(layer,"CanvasPanel")
                place(layer,hud.toast,46,90,460,54,11)
                hud.toast:SetRenderTransformPivot({X=0,Y=0})
                hud.toast:SetRenderScale({X=.83,Y=.83})
                rect(hud.toast,0,0,460,54,ink)
                rect(hud.toast,0,0,4,54,mint)
                hud.message = text(hud.toast,"",22,27,16,white)
                hud.toast:SetVisibility(1)
                if hud.menu then hud.menu:SetVisibility(1) end
                return hud
            end
        end
    end
end

function UI:alive()
    return valid(self.owner) and self.owner:IsInViewport() and valid(self.layer) and valid(self.layer:GetParent())
end

function UI:destroy()
    esp.release(self)
    if valid(self.layer) then self.layer:RemoveFromParent() end
end

function UI:update(state)
    self.menu:SetVisibility(state.open and 3 or 1)
    if not state.open then return end
    local values = {state.esp and "ON" or "OFF", state.aim and "ON" or "OFF", state.zoneName,
                    [4]=state.surrendered and "ON" or "OFF",
                    [10]=state.vitals and "ON" or "OFF", [11]=state.minimap and "ON" or "OFF",
                    [12]=state.movement.flight and "ON" or "OFF",
                    [13]=state.movement.speed>1 and state.movement.speed.."x" or "OFF"}
    for i,opt in ipairs(effectOptions) do
        values[effectOffset+i]=state.effects[opt.id] and "ON" or "OFF"
    end
    for i,r in ipairs(self.rows) do
        local selected = i == state.row
        r.bg:SetVisibility(selected and 3 or 1)
        r.bar:SetVisibility(selected and 3 or 1)
        tint(r.key, selected and mint or muted)
        if not r.locked then
            r.value:SetText(FText(values[i] or ">"))
            tint(r.value, (values[i] and values[i]~="OFF") and mint or muted)
        end
    end
end

function UI:notify(msg)
    if msg then self.message:SetText(FText(msg)) end
    self.toast:SetVisibility(msg and 3 or 1)
end

-- The player readout sits above both the menu and its notifications.
local function playerPanel(layer)
    local box = widget(layer,"CanvasPanel")
    place(layer,box,46,34,382,44,9)
    rect(box,0,0,382,44,ink)
    rect(box,0,0,4,44,mint)
    rect(box,136,10,1,24,line)
    rect(box,248,10,1,24,line)
    text(box,"HP",16,20,11,muted)
    text(box,"AMMO",149,22,11,muted)
    text(box,"RESERVE",260,22,11,muted)
    rect(box,16,35,106,3,line)
    return {box=box,bar=rect(box,16,35,106,3,mint),
            health=text(box,"",122,20,15,white,1),
            ammo=text(box,"",235,22,15,white,1),
            reserve=text(box,"",370,22,15,white,1)}
end

function UI:vitals(player,now)
    local h = self.playerPanel
    if not player then
        if h and h.visible then h.box:SetVisibility(1) h.visible=false end
        return
    end
    if not h then h=playerPanel(self.layer) self.playerPanel=h end
    if h.visible and now<h.nextSample then return end
    h.nextSample=now+.05
    if not h.visible then h.box:SetVisibility(3) h.visible=true end

    local hp,limit = vitals.health(player)
    if hp~=h.hp or limit~=h.limit or not h.ready then
        local fraction = hp and math.min(1,hp/limit) or 0
        local c = fraction<=.25 and red or fraction<=.55 and sand or mint
        h.health:SetText(FText(hp and hp.." / "..limit or "--"))
        tint(h.health,hp and c or muted)
        h.bar.Slot:SetSize({X=106*fraction,Y=3})
        h.bar:SetColorAndOpacity(c)
        h.hp,h.limit=hp,limit
    end
    local loaded,reserve = vitals.ammo(player)
    if loaded~=h.loaded or not h.ready then
        h.ammo:SetText(FText(tostring(loaded or "--")))
        tint(h.ammo,loaded==0 and red or loaded and white or muted)
        h.loaded=loaded
    end
    if reserve~=h.spare or not h.ready then
        h.reserve:SetText(FText(tostring(reserve or "--")))
        tint(h.reserve,reserve==0 and sand or reserve and white or muted)
        h.spare=reserve
    end
    h.ready=true
end

-- The aiming readout is independent of the F5 overlay. Keep the reticle
-- and the NPC labels clear, including on non-16:9 displays.
function UI:aimHint(path,zone,pc)
    if not path then
        if self.hintText then
            self.hint.box:SetVisibility(1)
            self.hintText=nil
        end
        return
    end
    if not self.hint then
        local box=widget(self.layer,"CanvasPanel")
        local slot=place(self.layer,box,0,0,322,30,8)
        slot:SetAlignment({X=.5,Y=.5})
        rect(box,0,0,322,30,ink)
        local bar=rect(box,0,0,3,30,mint)
        self.hint={box=box,slot=slot,bar=bar,detail=text(box,"",13,15,10,white),
                   status=text(box,"",309,15,10,mint,1)}
    end
    local h=self.hint
    local scale=self.layout:GetViewportScale(pc)
    if scale<=0 then return self:aimHint(nil) end
    local size=self.layout:GetViewportSize(pc)
    local x,y=size.X/(2*scale),size.Y/(2*scale)+146
    if x~=h.x or y~=h.y then
        h.slot:SetPosition({X=x,Y=y})
        h.x,h.y=x,y
    end
    local detail=zone:upper().."    "..path.meters.." m    /    "..path.walls..(path.walls==1 and " WALL" or " WALLS")
    local key=detail..path.status
    if self.hintText==key then return end
    if not self.hintText then h.box:SetVisibility(3) end
    self.hintText=key
    local c=path.canAim and mint or path.status=="UNKNOWN" and sand or red
    h.detail:SetText(FText(detail))
    h.status:SetText(FText(path.status))
    h.bar:SetColorAndOpacity(c)
    tint(h.status,c)
end

local tagWidth,tagHeight = 122,34
local healthy = color(.16,.95,.42)
local ally = color(.45,1,.35)
local nearBlack = color(.003,.006,.008,.91)
local function lineWidget(parent)
    local img = widget(parent,"Image")
    img:SetRenderTransformPivot({X=.5,Y=.5})
    local slot = place(parent,img,0,0,1,1)
    slot:SetAlignment({X=.5,Y=.5})
    return {img=img,transform={Translation={},Scale={},Shear={X=0,Y=0}}}
end

-- Rotate around the midpoint, in the same DPI-scaled coordinates as the HUD.
local function segment(part,a,b,thickness,c)
    local dx,dy
    if a and b then dx,dy = b.X-a.X,b.Y-a.Y end
    local length = dx and math.sqrt(dx*dx+dy*dy) or 0
    if length < .35 then
        if not part.hidden then part.img:SetVisibility(1) part.hidden=true end
        return
    end
    if part.hidden then part.img:SetVisibility(3) part.hidden=false end
    if part.color ~= c then part.img:SetColorAndOpacity(c) part.color=c end
    -- Avoid a Slate update when both endpoints stayed within a fraction
    -- of a pixel of the last painted line. Always sample the pose itself.
    if part.thickness==thickness and math.abs(part.ax-a.X)<.15 and math.abs(part.ay-a.Y)<.15
        and math.abs(part.bx-b.X)<.15 and math.abs(part.by-b.Y)<.15 then return end
    part.ax,part.ay,part.bx,part.by,part.thickness=a.X,a.Y,b.X,b.Y,thickness
    -- Transform the unit image in a single paint update, without laying
    -- out the whole canvas again for each joint.
    local t = part.transform
    t.Translation.X,t.Translation.Y = (a.X+b.X)/2,(a.Y+b.Y)/2
    t.Scale.X,t.Scale.Y = length+.6,thickness
    t.Angle = math.deg(math.atan(dy,dx))
    part.img:SetRenderTransform(t)
end

-- Distance fades a whole marker through its own widgets. Opacity moves in
-- steps, so Slate is touched only when the value actually changes.
local function fade(m,alpha)
    if m.alpha==alpha then return end
    m.alpha=alpha
    for _,w in ipairs(m.fade) do w:SetRenderOpacity(alpha) end
end

-- Each slot owns a skeletal overlay and a separate higher layer for text.
-- Reuse all Slate widgets across frames and when a different NPC enters view.
local function marker(layer)
    local body = widget(layer,"CanvasPanel")
    place(layer,body,0,0,1920,1080)
    local parts = {}
    for i=1,#esp.links do parts[i]=lineWidget(body) end
    local leader = lineWidget(body)
    local box = widget(layer,"CanvasPanel")
    local slot = place(layer,box,0,0,tagWidth,tagHeight,2)
    slot:SetAlignment({X=.5,Y=1})
    local bg = rect(box,0,0,tagWidth,tagHeight,nearBlack)
    local track = rect(box,4,4,3,26,line)
    local hp = rect(box,4,4,3,26,healthy)
    hp.Slot:SetAlignment({X=0,Y=1})
    hp.Slot:SetPosition({X=4,Y=30})
    local title = text(box,"",65,9,9,white,.5)
    local info = text(box,"",65,25,9,white,.5)
    return {box=box,slot=slot,body=body,parts=parts,leader=leader,bg=bg,track=track,h=tagHeight,
            hp=hp,title=title,info=info,visible=true,fade={box,body}}
end

-- Only surrendered suspects need the third line. Slots are reused across
-- NPCs, so shrink the tag again when the next occupant has no weapon label.
local function weaponLine(m,label)
    if m.weaponLabel==label then return end
    m.weaponLabel=label
    if label then
        if not m.weapon then m.weapon=text(m.box,"",65,24,9,white,.5) end
        m.weapon:SetText(FText(label))
        tint(m.weapon,label=="ARMED" and red or mint)
    end
    m.weapon:SetVisibility(label and 3 or 1)
    local h=tagHeight+(label and 15 or 0)
    if h==m.h then return end
    m.h=h
    m.slot:SetSize({X=tagWidth,Y=h})
    m.bg.Slot:SetSize({X=tagWidth,Y=h})
    m.info.Slot:SetPosition({X=65,Y=h-9})
    m.track.Slot:SetSize({X=3,Y=h-8})
    m.hp.Slot:SetPosition({X=4,Y=h-4})
    m.initialized=false
end

-- All tags share a collision list. NPCs stack above their heads and
-- objectives below their anchors so a crowded room stays readable.
local function position(hud,m,point,w,width,height,below,clearance)
    local placed = hud.placed
    local h=m.h or tagHeight
    local dx = below and 1 or -1
    local y0 = point.Y + dx*(h/2+(clearance or 9))
    local top,bottom = h/2+3,height-h/2-3
    local x,y
    for i=0,#placed do
        local column = math.ceil(i/2)*(i%2==1 and 1 or -1)
        x=math.max(w/2,math.min(width-w/2,point.X+column*(w+4)))
        y=math.max(top,math.min(bottom,y0))
        for _=1,#placed+1 do
            local before = y
            for _,o in ipairs(placed) do
                local gap=(h+o.h)/2+3
                if math.abs(x-o.x)<(w+o.w)/2+4 and math.abs(y-o.y)<gap then
                    y=o.y+dx*gap
                end
            end
            if before==y or y<top or y>bottom then break end
        end
        if y>=top and y<=bottom then break end
    end
    y=math.max(top,math.min(bottom,y))
    m.x,m.y,m.w,m.h=x,y,w,h
    placed[#placed+1]=m
    m.slot:SetPosition({X=x,Y=y+h/2})
    return {X=x,Y=y-dx*h/2}
end

local function npcColor(group,surrendered,locked)
    if group==2 then return cyan end
    if group==3 then return ally end
    return locked and mint or surrendered and sand or red
end

function UI:mark(index,data,width,height)
    local m = self.markers[index]
    if not m then m=marker(self.layer) self.markers[index]=m end
    if not m.visible then
        m.box:SetVisibility(3)
        m.body:SetVisibility(3)
        m.visible=true
    end
    fade(m,data.alpha or 1)
    local c = npcColor(data.group,data.status=="SURRENDER",data.locked)
    if m.status~=data.status or m.color~=c then
        m.title:SetText(FText(data.status))
        tint(m.title,c)
        m.status,m.color=data.status,c
    end
    weaponLine(m,data.weapon)
    local info = (data.locked and "LOCK   " or "")..data.meters.." m   "..(data.hp and data.hp.."%" or "--")
    if m.caption~=info then m.info:SetText(FText(info)) m.caption=info end
    if m.percent~=data.hp or not m.initialized then
        local hp = data.hp or 0
        m.hp:SetVisibility(hp>0 and 3 or 1)
        m.hp.Slot:SetSize({X=3,Y=(m.h-8)*hp/100})
        m.hp:SetColorAndOpacity(hp<=25 and red or hp<=55 and sand or healthy)
        m.percent,m.initialized=data.hp,true
    end
    local thickness = data.meters>30 and 1.6 or data.meters>10 and 2.2 or 3.2
    for i,pair in ipairs(esp.links) do
        segment(m.parts[i],data.joints[pair[1]],data.joints[pair[2]],thickness,c)
    end
    local head = data.head
    local edge = position(self,m,head,tagWidth,width,height,false)
    segment(m.leader,edge,head,1.5,c)
end

local gold, violet = color(1,.78,.12), color(.80,.46,1)
local orange = color(1,.245,.025)
local rose = color(1,.38,.63)
local function goalStyle(goal)
    if goal.trap then return "TRAP",orange end
    if goal.cache then return "CACHE",cyan end
    if goal.report and goal.soft==nil then return "UNREPORTED",rose end
    if goal.evidence and goal.soft==nil then return "EVIDENCE",mint end
    if goal.soft then return "SOFT",violet end
    return "MAIN",gold
end

local wallColor,trailColor=color(.40,.55,.64),color(.10,.61,.47)
local mapSize=minimap.size
local function mapPanel(layer)
    local box=widget(layer,"CanvasPanel")
    local w=mapSize+24
    local slot=place(layer,box,0,34,w,mapSize+50,7)
    slot:SetAlignment({X=1,Y=0})
    rect(box,0,0,w,mapSize+50,color(.006,.012,.019,.90))
    rect(box,12,12,3,14,mint)
    text(box,"MINIMAP",23,18,12,white)
    local step=mapSize/minimap.cells
    text(box,"5 m",w-20-step,18,11,muted,1)
    rect(box,w-12-step,18,step,2,mint)
    for _,x in ipairs({w-12-step,w-13}) do rect(box,x,15,1,8,mint) end
    local area=widget(box,"CanvasPanel")
    place(box,area,12,38,mapSize,mapSize)
    for i=0,minimap.cells do
        rect(area,i*step,0,1,mapSize,line)
        rect(area,0,i*step,mapSize,1,line)
    end
    -- Keep the player above all markers, even directly over a pickup.
    local mid=mapSize/2
    local arrow=widget(area,"CanvasPanel")
    place(area,arrow,mid-10,mid-10,20,20,3)
    for _,width in ipairs({6,3}) do
        for _,side in ipairs({-1,1}) do
            local tip,wing={X=10,Y=3},{X=10+side*6,Y=16}
            segment(lineWidget(arrow),tip,wing,width,width==6 and nearBlack or white)
        end
    end
    return {box=box,area=area,slot=slot,lines={},trail={},pins={}}
end

-- Each pool grows only when more markers are needed. Reuse a pin even if
-- it switches between an objective diamond and an NPC square.
local function dots(area,pool,points,trail)
    for i,p in ipairs(points) do
        local dot=pool[i]
        if not dot then
            local size=trail and 3 or 7
            local image=rect(area,0,0,size,size,trailColor)
            image.Slot:SetAlignment({X=.5,Y=.5})
            image.Slot:SetZOrder(trail and 1 or 2)
            dot={image=image,visible=true}
            pool[i]=dot
        end
        if not dot.visible then dot.image:SetVisibility(3) dot.visible=true end
        if not trail then
            local c,angle
            if p.goal then
                c,angle=select(2,goalStyle(p.goal)),45
            else
                c,angle=npcColor(p.group,p.surrendered,p.locked),0
            end
            if c~=dot.color then dot.image:SetColorAndOpacity(c) dot.color=c end
            if angle~=dot.angle then dot.image:SetRenderTransformAngle(angle) dot.angle=angle end
        end
        if p.X~=dot.x or p.Y~=dot.y then
            dot.image.Slot:SetPosition({X=p.X,Y=p.Y})
            dot.x,dot.y=p.X,p.Y
        end
    end
    for i=#points+1,#pool do
        local dot=pool[i]
        if dot.visible then dot.image:SetVisibility(1) dot.visible=false end
    end
end

function UI:minimap(ctx,suspects,civilians,lock)
    local panel=self.mapPanel
    if not ctx then
        if self.mapState then
            if panel then panel.box:SetVisibility(1) end
            self.mapState=nil
        end
        return
    end
    local map=minimap.sample(ctx,self,suspects,civilians,lock)
    if not map then return end
    if not panel then panel=mapPanel(self.layer) self.mapPanel=panel end
    local scale=self.layout:GetViewportScale(ctx.pc)
    local width=scale>0 and self.layout:GetViewportSize(ctx.pc).X/scale or 0
    if width<=0 then panel.box:SetVisibility(1) return end
    if panel.width~=width then
        panel.slot:SetPosition({X=width-46,Y=34})
        panel.width=width
    end
    panel.box:SetVisibility(3)
    for i,pair in ipairs(map.lines) do
        local part=panel.lines[i] or lineWidget(panel.area)
        panel.lines[i]=part
        segment(part,pair[1],pair[2],2,wallColor)
    end
    for i=#map.lines+1,#panel.lines do segment(panel.lines[i]) end
    dots(panel.area,panel.trail,map.trail,true)
    dots(panel.area,panel.pins,map.pins,false)
end

local function objective(layer)
    local box = widget(layer,"CanvasPanel")
    local slot = place(layer,box,0,0,1,tagHeight,2)
    slot:SetAlignment({X=.5,Y=1})
    local bg = rect(box,0,0,1,tagHeight,nearBlack)
    local bar = rect(box,0,0,3,tagHeight,gold)
    local title = text(box,"",9,9,9,gold)
    local name = text(box,"",9,25,9,white)
    local pin = rect(layer,0,0,7,7,gold)
    pin.Slot:SetAlignment({X=.5,Y=.5})
    pin:SetRenderTransformAngle(45)
    local leader=lineWidget(layer)
    return {box=box,slot=slot,bg=bg,bar=bar,title=title,name=name,pin=pin,
            leader=leader,visible=true,fade={box,pin,leader.img}}
end

local function drawWire(layer,m,wire)
    if wire and not m.wire then
        m.outline=lineWidget(layer)
        m.wire=lineWidget(layer)
        -- Wire widgets arrive after the marker; give them its current fade.
        m.fade[#m.fade+1],m.fade[#m.fade+2]=m.outline.img,m.wire.img
        m.outline.img:SetRenderOpacity(m.alpha or 1)
        m.wire.img:SetRenderOpacity(m.alpha or 1)
    end
    if not m.wire then return end
    local a,b=wire and wire[1],wire and wire[2]
    segment(m.outline,a,b,6,nearBlack)
    segment(m.wire,a,b,3,orange)
end

function UI:objective(index,goal,point,meters,width,height,wire,alpha)
    local m=self.objectives[index]
    if not m then m=objective(self.layer) self.objectives[index]=m end
    if not m.visible then
        m.box:SetVisibility(3)
        m.pin:SetVisibility(3)
        m.visible=true
    end
    drawWire(self.layer,m,wire)
    fade(m,alpha or 1)
    local kind,c=goalStyle(goal)
    if goal.evidence and goal.soft~=nil then kind=kind.." / EVIDENCE" end
    if m.color~=c then
        tint(m.title,c)
        m.bar:SetColorAndOpacity(c)
        m.pin:SetColorAndOpacity(c)
        m.color=c
    end
    local title=kind.."    "..(meters==0 and "<1" or meters).." m"
    if m.caption~=title then m.title:SetText(FText(title)) m.caption=title end
    local compact=goal.trap and meters>25 or false
    if m.label~=goal.name or m.compact~=compact or m.kind~=kind then
        m.name:SetText(FText(goal.name))
        m.name:SetVisibility(compact and 1 or 3)
        m.label,m.compact,m.kind=goal.name,compact,kind
        m.w=compact and 94 or math.max(108,66+8*#kind,18+7.3*#goal.name)
        m.h=compact and 18 or tagHeight
        m.slot:SetSize({X=m.w,Y=m.h})
        m.bg.Slot:SetSize({X=m.w,Y=m.h})
        m.bar.Slot:SetSize({X=3,Y=m.h})
    end
    -- Leave room for the game's interaction prompt beside a nearby report.
    local clearance=goal.report and meters<=6 and 52 or 9
    local edge=position(self,m,point,m.w,width,height,true,clearance)
    m.pin.Slot:SetPosition(point)
    segment(m.leader,edge,point,1.5,c)
end

function UI:hideAfter(count,goals)
    self.placed={}
    if not goals then esp.release(self) end
    for i=(goals or 0)+1,#self.objectives do
        local m=self.objectives[i]
        if m.visible then
            drawWire(self.layer,m,nil)
            m.box:SetVisibility(1)
            m.pin:SetVisibility(1)
            m.leader.img:SetVisibility(1)
            m.leader.hidden=true
            m.visible=false
        end
    end
    for i=count+1,#self.markers do
        local m = self.markers[i]
        if m.visible then
            m.box:SetVisibility(1)
            m.body:SetVisibility(1)
            m.visible=false
        end
    end
end
return UI
