local cover=dofile("SoloKit/Scripts/cover.lua")
local function valid() return true end
local function ref(item) return {get=function() return item end} end
local function point(x) return {X=x,Y=0,Z=0} end
local ammo={PenetrationDistance=250,PenetrationLevel=2}
local weapon={IsValid=valid,CurrentAmmoType=ammo,BulletSpawn={IsValid=valid}}
function weapon:IsLethalWeapon() return not self.lessLethal end
function weapon.BulletSpawn:K2_GetComponentLocation() return point(10) end
local ctx={player={},system={}}
function ctx.player:GetEquippedWeapon() return weapon end
local target={}
local profile={IsValid=valid}
function profile:GetPenetrationData(s)
    return {bIsPenetrable=s~=2,ArmourLevel=s==3 and 4 or 0,
            PenetrationDensity=s==4 and 4 or 1,PenetrationMultiplier=1}
end
function FindFirstOf(class) assert(class=="PenetrationData") return profile end

local front,back,view={},{},{}
local function obstacle(x,y,id,material,instance,response,person)
    local owner={IsValid=valid,IsA=function() return person end}
    local component={IsValid=valid}
    function component:GetOwner() return owner end
    function component:GetAddress() return id end
    function component:GetCollisionResponseToChannel(channel) assert(channel==14) return response or 2 end
    local function hit(d)
        return ref({Component=ref(component),Item=instance or -1,Distance=d,
                    PhysMaterial=ref({IsValid=valid,SurfaceType=material or 1})})
    end
    if x then front[#front+1]=hit(x-10) end
    if y then table.insert(back,1,hit(1010-y)) end
end
-- A blocking surface or a person on the camera's own line to the aim point.
local function sight(x,person)
    local owner={IsValid=valid,IsA=function() return person end}
    local component={IsValid=valid}
    function component:GetOwner() return owner end
    function component:GetAddress() return 90+#view end
    function component:GetCollisionResponseToChannel(channel) assert(channel==14) return 2 end
    view[#view+1]=ref({Component=ref(component),Item=-1,Distance=x or 0,
        PhysMaterial=ref({IsValid=valid,SurfaceType=1})})
end
function ctx.system:LineTraceMultiForObjects(p,a,b,types,complex,ignore,draw,out)
    assert(p==ctx.player and complex and ignore[1]==p and ignore[2]==target and ignore[3]==weapon)
    -- The muzzle sits at x=10 and the camera at x=0; the aim point is at 1010.
    assert((a.X==10 and b.X==1010 or a.X==1010 and b.X==10 or a.X==0 and b.X==1010) and draw==0)
    local list=a.X==0 and view or a.X==10 and front or back
    for i,r in ipairs(list) do out[i]=r end
    return #out>0
end
local function check(n,status,aim)
    local path=cover.check(ctx,point(0),point(1010),target)
    assert(path.walls==n and path.meters==10 and path.status==status and path.canAim==aim,
           path.walls.." "..path.status)
    front,back,view={},{},{}
end
check(0,"CLEAR",true)
obstacle(15,60,1,2,nil,0)
check(0,"CLEAR",true)
-- Cover the ammunition could cross is reported but never locked on.
obstacle(20,30,1)
check(1,"EST. PASS",false)
obstacle(20,30,1,1,0)
obstacle(40,50,1,1,1)
check(2,"EST. PASS",false)
obstacle(20,30,1)
obstacle(30,40,2)
check(1,"EST. PASS",false)
obstacle(20,35,1)
obstacle(75,90,2)
check(2,"EST. BLOCKED",false)
for _,surface in ipairs({2,3,4}) do
    obstacle(20,30,1,surface)
    check(1,"EST. BLOCKED",false)
end
obstacle(20,nil,1)
check(1,"UNKNOWN",false)
obstacle(20,30,1,0)
check(1,"UNKNOWN",false)
obstacle(20,30,1,1,nil,2,true)
check(0,"NPC IN LINE",false)
weapon.lessLethal=true
obstacle(20,30,1)
check(1,"EST. BLOCKED",false)
check(0,"CLEAR",true)
-- A clear muzzle is not enough: the camera must see the aim point too.
weapon.lessLethal=false
sight(40)
check(1,"NO LINE OF SIGHT",false)
sight(nil,true)
check(0,"NPC IN LINE",false)
obstacle(20,30,1)
sight(40)
check(1,"EST. PASS",false)
print("OK - projectile collision, instances, wall count, ammo, unknown exits, intervening NPCs, and locks only in clear line of sight")
