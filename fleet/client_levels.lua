-- PrivateSpace 01/02. A ticket must match both replicated fields of this world.
-- Never edit a class default object, a shared table or a different world.
local base=os.getenv("LOCALAPPDATA")
if not base then return end
local ticketFile=base.."/PrivateSpace/Fleet/Room.levels"
local prefix="/Game/Blueprints/Systems/Upgrades/"
local accepted={
    ["0_Hunter"]=true,["1_Ghost"]=true,["2_Colossus"]=true,["3_Watchman"]=true,
    ["4_Disruptor"]=true,["5_Raider"]=true,["7_Protector"]=true,["9_Paragon"]=true,
    ["12_Infiltrator"]=true,["29_Basilisk"]=true,
}
local current,queued=nil,false
local function valid(obj) return obj and obj:IsValid() end
local function readTicket(path)
    local file=io.open(path or ticketFile,"rb")
    if not file then return end
    local row=file:read(160)
    file:close()
    if not row then return end
    local stamp,interval,id,started=row:match("^(%d+) ([12]) ([%w_%-]+) (%d+)$")
    if not stamp or #id<16 or #id>96 or #started>19 or #stamp>12 or
            math.abs(os.time()-tonumber(stamp))>180 or started:sub(1,1)=="0" then return end
    return {interval=interval,id=id,started=started}
end
local function allowed(gs,ticket)
    if not valid(gs) or gs.R_MatchId:ToString()~=ticket.id or
        string.format("%d",gs.R_MatchStartedUnixTime)~=ticket.started then return end
    local world=gs:GetWorld()
    if not valid(world) or valid(world.AuthorityGameMode) or not valid(world.NetDriver) or
            not valid(world.GameState) or world.GameState:GetAddress()~=gs:GetAddress() then return end
    return world:GetAddress()
end
local function packageAsset(path,name)
    -- Private additive packages have no entry in the original AssetRegistry.bin.
    local helpers=StaticFindObject("/Script/AssetRegistry.Default__AssetRegistryHelpers")
    if not valid(helpers) then return end
    local function key(s) return FName(s,EFindName and EFindName.FNAME_Add or 1) end
    return helpers:GetAsset({
        ObjectPath=key(path),PackageName=key(prefix..name),AssetName=key(name),
        PackagePath=key(prefix:sub(1,-2)),AssetClass=key("DataTable"),
    })
end
local function resolve(name,objectClass)
    local path=prefix..name.."."..name
    local obj=StaticFindObject(path)
    if not valid(obj) then
        pcall(LoadAsset,path)
        obj=StaticFindObject(path)
    end
    if not valid(obj) then
        local ok,asset=pcall(packageAsset,path,name)
        if ok and valid(asset) then obj=asset else obj=StaticFindObject(path) end
    end
    if valid(obj) and obj:IsA(objectClass) and obj:GetFName():ToString()==name then return obj end
end
local function tables(c,ship)
    local pair=c.tables[ship]
    if pair and valid(pair[1]) and valid(pair[2]) then return pair end
    local cls=StaticFindObject("/Script/Engine.DataTable")
    if not valid(cls) then return end
    local name="PS"..c.interval.."_LEVELS_"
    local links=resolve(name.."LNK_SHIP_"..ship,cls)
    local mods=resolve(name.."MOD_SHIP_"..ship,cls)
    if links and mods then
        pair={links,mods}
        c.tables[ship]=pair
        return pair
    end
end
local function bind(system,c)
    if not valid(system) or system:GetFName():ToString():find("^Default__") then return end
    local world=system:GetWorld()
    if not valid(world) or world:GetAddress()~=c.world then return end
    local from,stats=system.UpgradeNodeLinkTable,system.UpgradeModifiersTable
    if not valid(from) or not valid(stats) then return end
    local ship=from:GetFName():ToString():match("^DT_SHPUPGR_LNK_SHIP_(.+)$")
    if not accepted[ship] or stats:GetFName():ToString()~="DT_SHPUPGR_MOD_SHIP_"..ship then return end
    if c.failed[ship] then return end
    local pair=tables(c,ship)
    if not pair then
        c.failed[ship]=true
        print("[PrivateSpaceLevels] Missing level tables, unchanged\n")
        return
    end
    if not valid(system) or system:GetWorld():GetAddress()~=c.world then return end
    local ok=pcall(function()
        system.UpgradeNodeLinkTable=pair[1]
        system.UpgradeModifiersTable=pair[2]
        assert(system.UpgradeNodeLinkTable:GetAddress()==pair[1]:GetAddress() and
               system.UpgradeModifiersTable:GetAddress()==pair[2]:GetAddress())
    end)
    if not ok then
        system.UpgradeNodeLinkTable=from
        system.UpgradeModifiersTable=stats
        c.failed[ship]=true
        print("[PrivateSpaceLevels] Rejected level tables, unchanged\n")
    else
        c.bound=c.bound+1
        print("[PrivateSpaceLevels] Applied paired tables interval "..c.interval.." to active system\n")
    end
end
local function authorizeWorld(gs,ticket)
    if not ticket then return end
    local world=allowed(gs,ticket)
    if not world then return end
    ticket.world,ticket.gs=world,gs
    ticket.tables,ticket.failed,ticket.bound={},{},0
    current=ticket
    print("[PrivateSpaceLevels] Replicated match confirmed\n")
    return current
end
local worldFile=base.."/PrivateSpace/Fleet/Room.world"
local directFile=base.."/PrivateSpace/Fleet/Room.direct"
local attempted=false
local function lookupDirect(gs)
    if attempted or not valid(gs) then return end
    local id=gs.R_MatchId:ToString()
    local started=string.format("%d",gs.R_MatchStartedUnixTime)
    if #id<16 or #id>96 or not id:match("^[%w_%-]+$") or not started:match("^[1-9]%d*$")
            or #started>19 or not allowed(gs,{id=id,started=started}) then return end
    local file=io.open(worldFile,"wb")
    if not file then return end
    file:write(os.time()," ",id," ",started)
    file:close()
    attempted=true
end

local function onCreated(system)
    if not valid(system) or system:GetFName():ToString():find("^Default__") then return end
    local world=system:GetWorld()
    if not valid(world) then return end
    local c=current or authorizeWorld(world.GameState,readTicket()) or authorizeWorld(world.GameState,readTicket(directFile))
    if c and c.world==world:GetAddress() and allowed(c.gs,c)==c.world then bind(system,c) end
end
local function inspect()
    if not current then
        local ticket=readTicket()
        local direct=readTicket(directFile)
        if attempted and not ticket and not direct then return end
        for _,gs in ipairs(FindAllOf("SpaceMatchGameState") or {}) do
            if authorizeWorld(gs,ticket) or authorizeWorld(gs,direct) then break end
            lookupDirect(gs)
        end
    end
    local c=current
    if not c then return end
    if allowed(c.gs,c)~=c.world then current=nil;return end
    if c.bound>0 and c.next and os.time()<c.next then return end
    c.next=os.time()+2
    for _,obj in ipairs(FindAllOf("ShipUpgradeSystem") or {}) do bind(obj,c) end
end
local warned=false
local function tick()
    if queued then return end
    queued=true
    ExecuteInGameThread(function()
        queued=false
        if not pcall(inspect) and not warned then
            warned=true
            print("[PrivateSpaceLevels] Level binding failed\n")
        end
    end)
end
RegisterLoadMapPreHook(function()
    current=nil;warned=false;attempted=false
    local file=io.open(worldFile,"wb")
    if file then file:close() end
end)
if not pcall(NotifyOnNewObject,"/Script/spacegame.ShipUpgradeSystem",function(system)
    if not pcall(onCreated,system) and not warned then
        warned=true
        print("[PrivateSpaceLevels] Early binding unavailable\n")
    end
end) then
    print("[PrivateSpaceLevels] Creation notification unavailable\n")
end
LoopAsync(300,function()tick();return false end)
