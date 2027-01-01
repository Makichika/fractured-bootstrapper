-- Fleet Admin / local owner only. No listener and no chat or RPC commands.

local profile='Solo'
local dir=os.getenv('LOCALAPPDATA')..'/PrivateSpace/Fleet/'
local launch
local function detect()
 if launch then return true end
 local gm=FindFirstOf('SinglePlayerLobbyGameMode')
 if not gm or not gm:IsValid() then return false end
 local authority=gm:GetWorld().AuthorityGameMode
 if not authority or not authority:IsValid() or authority:GetAddress()~=gm:GetAddress() then return false end
 launch=string.format('%016x%016x',os.time(),gm:GetAddress())
 print('[SoloFleet] local authority confirmed\n')
 return true
end
local function read(name,n)
 local f=io.open(dir..name,'rb')
 if f then local s=f:read(n+1);f:close();if s and #s<=n then return s end end
end
local function write(name,data)
 local f=io.open(dir..name,'wb')
 if f then local ok=f:write(data);return f:close() and ok~=nil end
 return false
end
local function valid(o) return o and o:IsValid() end
local function same(a,b) return valid(a) and valid(b) and a:GetAddress()==b:GetAddress() end
local function vector(v) return {X=v.X,Y=v.Y,Z=v.Z} end
local function inside(q,a,m)
 return math.abs(a.X-q.x)<q.w-m and math.abs(a.Y-q.y)<q.h-m and math.abs(a.Z-q.z)<q.d-m
end
-- The sector box is in local space. A quarter turn exchanges its horizontal
-- axes. A half turn keeps them. Reject tilted and oblique boxes rather than
-- expanding the set of valid teleport destinations to an enclosing rectangle.
local function alignSector(box,r)
 if math.abs(r.X)>.00001 or math.abs(r.Y)>.00001 or math.abs(r.W*r.W+r.Z*r.Z-1)>.00001 then return false end
 if math.abs(r.W*r.W-r.Z*r.Z)<.00001 then
  box.w,box.h=box.h,box.w
  return true
 end
 return math.abs(2*r.Z*r.W)<.00001
end
-- Sector IDs are server indices. Filtering changes only the client view.
local function sectorKey(name)
 return (name:lower():gsub('^bp_sector_?',''):gsub('_%d+$',''):gsub('_',''))
end
local function playable(q)
 local key=sectorKey(q.name)
 return q.w>0 and q.h>0 and not (key:find('spawn',1,true) or key:match('^t%d+jump%d*$') or key:match('^jump%d*$'))
end
local function sectors(world)
 local list={}
 local seen={}
 for _,s in ipairs(FindAllOf('Sector') or {}) do
  if valid(s) then
   local b=s.BoxComponent
   if valid(b) and same(b:GetOwner(),s) then
    local t=b:K2_GetComponentToWorld()
    local x=b:GetUnscaledBoxExtent()
    local r=t.Rotation
    local c=t.Translation
    local path=s:GetFullName()
    local name=path:match('%.([^%.]+)$') or 'Sector'
    name=name:gsub('^BP_Sector_?',''):gsub('_%d+$',''):gsub('[^%w_]',''):sub(1,36)
    -- Charon's auxiliary Alpha has a separate detection area on the HUD.
    if name=='Alpha1' and path:find('Map_ActionConquest_Alpha_Design_Halloween',1,true) then name='Unknown' end
    local box={name=name,x=c.X,y=c.Y,z=c.Z,w=x.X*math.abs(t.Scale3D.X),h=x.Y*math.abs(t.Scale3D.Y),d=x.Z*math.abs(t.Scale3D.Z)}
    if alignSector(box,r) and box.w>800 and box.h>800 and box.d>800 then
     if seen[name] then return {} end
     seen[name]=true
     list[#list+1]=box
    end
   end
  end
 end
 table.sort(list,function(a,b) return a.name<b.name end)
 return list
end
local epoch,sequence,generation,round=0,0,0,0
local previous,god,levels,limit={},{},{},{}
local message,ack,mode='READY',0,''
local boxes={}
local fleet={}
local function snapshot()
 local actors,world,gm={},nil,nil
 local ids,waiting={},{}
 for _,s in ipairs(FindAllOf('SpaceGamePlayerState') or {}) do
  if valid(s) and not s.bIsInactive and not s.bOnlySpectator and not s.R_bPlayerDisconnected
     and (s.Team==1 or s.Team==2) and s.PlayerId>0 then
   local c=s:GetOwner()
   if valid(c) and same(c.PlayerState,s) then
    local w=s:GetWorld()
    local g=valid(w) and w.AuthorityGameMode
    if valid(g) then
     if world and not same(world,w) then return end
     world,gm=w,g
     mode=g:GetClass():GetFName():ToString()
     if mode:find('Lobby') or mode:find('Draft') or mode:find('Tutorial') then return end
     local k=s.PlayerId
     if ids[k] then return end
     local old=epoch==w:GetAddress() and previous[k]
     local pilot=s:GetFullName()..'/'..c:GetFullName()
     if old and (old.pilot~=pilot or old.team~=s.Team or old.bot~=s.bIsABot) then old=nil end
     local p=c.Pawn
     if valid(p) and same(p:GetWorld(),w) and p:GetClass():GetFName():ToString():find('ShipPawn')
        and valid(p.HealthComponent) and p.HealthComponent:GetCurrentHealth()>0 then
      local mark=p:GetFullName()
      if not old or old.dead or old.mark~=mark then
       generation=generation+1
       old={mark=mark,key=generation,pilot=pilot,team=s.Team,bot=s.bIsABot}
      end
      local name=s:GetPlayerName():ToString():gsub('[%c|]',' '):sub(1,48)
      actors[old.key]={id=old.key,team=s.Team,bot=s.bIsABot,player=k,s=s,c=c,p=p,h=p.HealthComponent,name=name,pos=vector(p:K2_GetActorLocation())}
      actors[old.key].deathList=waiting
      actors[old.key].deathRow=old.row
      ids[k]=old
     elseif old and old.row and not (fleet.removing and fleet.removing[k..'/'..pilot]) then
      -- Retain display data, never a destroyed UObject, position or command target.
      old.dead=true
      ids[k]=old
      waiting[#waiting+1]=old.row
      if fleet.respawn[k..'/'..pilot] then waiting[#waiting+1]='R '..old.key end
     end
    end
   end
  end
 end
 if not world then previous={};return end
 if epoch~=world:GetAddress() then
  epoch=world:GetAddress();round=round+1;sequence=0;ack=0;message='READY'
  fleet={queue={},owned={},jobs={},events={},toRemove={},applied={},batch=0,notice='READY',guard={},respawn={}}
  god,levels,limit={},{},{}
 end
 previous=ids
 if sequence%20==0 or #boxes==0 then boxes=sectors(world) end
 return actors,gm,waiting
end
local function health(a) return math.floor(a.h:GetCurrentHealth()+.5),math.floor(a.h:GetMaxHealth()+.5) end
local shipIds,rates={},{}
shipIds[1]='80C054A748F1BAABA7FDA09168054B73';rates['80C054A748F1BAABA7FDA09168054B73']={[9]='RefireRateModifierPrimary',[10]='CooldownModifierSecondary',[11]='CooldownModifierSubsystem1',[12]='RefireRateModifierSubsystem2',[13]='CooldownModifierSubsystem3'}
shipIds[2]='6D22A2D740E6D2217A48F4947BCF9861';rates['6D22A2D740E6D2217A48F4947BCF9861']={[9]='RefireRateModifierPrimary',[10]='CooldownModifierSecondary',[11]='CooldownModifierSubsystem1',[12]='RefireRateModifierSubsystem2',[13]='CooldownModifierSubsystem3'}
shipIds[3]='747DEE6D476875B019857EA5D30D170E';rates['747DEE6D476875B019857EA5D30D170E']={[9]='RefireRateModifierPrimary',[10]='CooldownModifierSecondary',[11]='CooldownModifierSubsystem1',[12]='RefireRateModifierSubsystem2',[13]='RefireRateModifierSubsystem3'}
shipIds[4]='5B80159348B5CD480E07EB967950F7C9';rates['5B80159348B5CD480E07EB967950F7C9']={[9]='RefireRateModifierPrimary',[10]='CooldownModifierSecondary',[11]='CooldownModifierSubsystem1',[12]='CooldownModifierSubsystem2',[13]='RefireRateModifierSubsystem3'}
shipIds[5]='A878C8B04B8177BF0BA612B97069ADCD';rates['A878C8B04B8177BF0BA612B97069ADCD']={[9]='RefireRateModifierPrimary',[10]='CooldownModifierSecondary',[11]='RefireRateModifierSubsystem1',[12]='CooldownModifierSubsystem2',[13]='RefireRateModifierSubsystem3'}
shipIds[6]='CCAA8EFC48379FCDB11C24B649795998';rates['CCAA8EFC48379FCDB11C24B649795998']={[9]='RefireRateModifierPrimary',[10]='CooldownModifierSecondary',[11]='CooldownModifierSubsystem1',[12]='RefireRateModifierSubsystem2',[13]='RefireRateModifierSubsystem3'}
shipIds[7]='75AFB889459F2EEF8B6BF5AB61ABD438';rates['75AFB889459F2EEF8B6BF5AB61ABD438']={[9]='RefireRateModifierPrimary',[10]='RefireRateModifierSecondary',[11]='CooldownModifierSubsystem1',[12]='RefireRateModifierSubsystem2',[13]='RefireRateModifierSubsystem3'}
shipIds[8]='B0EAB08C4553A594C34426AE5CE6897A';rates['B0EAB08C4553A594C34426AE5CE6897A']={[9]='RefireRateModifierPrimary',[10]='CooldownModifierSecondary',[11]='CooldownModifierSubsystem1',[12]='RefireRateModifierSubsystem2',[13]='RefireRateModifierSubsystem3'}
shipIds[9]='6CFCB7834AA56ADE1F064E83EBDBECE1';rates['6CFCB7834AA56ADE1F064E83EBDBECE1']={[9]='RefireRateModifierPrimary',[10]='CooldownModifierSecondary',[11]='CooldownModifierSubsystem1',[12]='CooldownModifierSubsystem2',[13]='CooldownModifierSubsystem3'}
shipIds[10]='186BE8CE40151435863FAA9339418EC7';rates['186BE8CE40151435863FAA9339418EC7']={[9]='RefireRateModifierPrimary',[10]='RefireRateModifierSecondary',[11]='RefireRateModifierSubsystem1',[12]='RefireRateModifierSubsystem2',[13]='CooldownModifierSubsystem3'}
shipIds[11]='2FA3BF8A41485B3E77DA3BA2E12E6EEF';rates['2FA3BF8A41485B3E77DA3BA2E12E6EEF']={[9]='RefireRateModifierPrimary',[10]='CooldownModifierSecondary',[11]='CooldownModifierSubsystem1',[12]='CooldownModifierSubsystem2',[13]='CooldownModifierSubsystem3'}
shipIds[12]='0D7F05F34FA2F59D379CF9821E0F5C93';rates['0D7F05F34FA2F59D379CF9821E0F5C93']={[9]='RefireRateModifierPrimary',[10]='CooldownModifierSecondary',[11]='CooldownModifierSubsystem1',[12]='RefireRateModifierSubsystem2',[13]='CooldownModifierSubsystem3'}
shipIds[13]='1CB7531942CAA92F5741739A9124B5C9';rates['1CB7531942CAA92F5741739A9124B5C9']={[9]='RefireRateModifierPrimary',[10]='CooldownModifierSecondary',[11]='CooldownModifierSubsystem1',[12]='RefireRateModifierSubsystem2',[13]='CooldownModifierSubsystem3'}
shipIds[14]='FB09DFA0428992D18A32AEBE47CB9AD1';rates['FB09DFA0428992D18A32AEBE47CB9AD1']={[9]='RefireRateModifierPrimary',[10]='RefireRateModifierSecondary',[11]='CooldownModifierSubsystem1',[12]='RefireRateModifierSubsystem2',[13]='RefireRateModifierSubsystem3'}
shipIds[15]='C890501B4E153EE73B7189A8CA811488';rates['C890501B4E153EE73B7189A8CA811488']={[9]='RefireRateModifierPrimary',[10]='RefireRateModifierSecondary',[11]='CooldownModifierSubsystem1',[12]='CooldownModifierSubsystem2',[13]='CooldownModifierSubsystem3'}
shipIds[16]='3CD44BFB40EDAA2C05E7C99FA24F0731';rates['3CD44BFB40EDAA2C05E7C99FA24F0731']={[9]='RefireRateModifierPrimary',[10]='RefireRateModifierSecondary',[11]='CooldownModifierSubsystem1',[12]='RefireRateModifierSubsystem2',[13]='RefireRateModifierSubsystem3'}
shipIds[17]='94722BAE45AB5D87A57E2A8CAD1C4619';rates['94722BAE45AB5D87A57E2A8CAD1C4619']={[9]='RefireRateModifierPrimary',[10]='RefireRateModifierSecondary',[11]='CooldownModifierSubsystem1',[12]='CooldownModifierSubsystem2',[13]='CooldownModifierSubsystem3'}
shipIds[18]='04F456694A1981252D1370B0D7CFCE94';rates['04F456694A1981252D1370B0D7CFCE94']={[9]='RefireRateModifierPrimary',[10]='CooldownModifierSecondary',[11]='CooldownModifierSubsystem1',[12]='RefireRateModifierSubsystem2',[13]='RefireRateModifierSubsystem3'}
shipIds[19]='EBE532C246872D08ACB1F2BFC16E29A4';rates['EBE532C246872D08ACB1F2BFC16E29A4']={[9]='RefireRateModifierPrimary',[10]='RefireRateModifierSecondary',[11]='CooldownModifierSubsystem1',[12]='CooldownModifierSubsystem2',[13]='CooldownModifierSubsystem3'}
shipIds[20]='026A1CF143A04A2320BB1493FC97E2CF';rates['026A1CF143A04A2320BB1493FC97E2CF']={[9]='RefireRateModifierPrimary',[10]='RefireRateModifierSecondary',[11]='CooldownModifierSubsystem1',[12]='RefireRateModifierSubsystem2',[13]='RefireRateModifierSubsystem3'}
shipIds[21]='05BBCBAA41CB21B6C98E129FE6A9651F';rates['05BBCBAA41CB21B6C98E129FE6A9651F']={[9]='RefireRateModifierPrimary',[10]='RefireRateModifierSecondary',[11]='CooldownModifierSubsystem1',[12]='RefireRateModifierSubsystem2',[13]='RefireRateModifierSubsystem3'}
shipIds[22]='9A93FF8A41BEB20D24C000B52930A637';rates['9A93FF8A41BEB20D24C000B52930A637']={[9]='RefireRateModifierPrimary',[10]='RefireRateModifierSecondary',[11]='CooldownModifierSubsystem1',[12]='CooldownModifierSubsystem2',[13]='CooldownModifierSubsystem3'}
shipIds[23]='19975BA247BC0095F887E78EF5EDA693';rates['19975BA247BC0095F887E78EF5EDA693']={[9]='RefireRateModifierPrimary',[10]='CooldownModifierSecondary',[11]='RefireRateModifierSubsystem1',[12]='CooldownModifierSubsystem2',[13]='CooldownModifierSubsystem3'}
shipIds[24]='1253D6F14151734ECBAA3F8C92C66BDF';rates['1253D6F14151734ECBAA3F8C92C66BDF']={[9]='RefireRateModifierPrimary',[10]='CooldownModifierSecondary',[11]='RefireRateModifierSubsystem1',[12]='RefireRateModifierSubsystem2',[13]='CooldownModifierSubsystem3'}
shipIds[25]='406A83094DAC130A4938D9B809BDBEAB';rates['406A83094DAC130A4938D9B809BDBEAB']={[9]='RefireRateModifierPrimary',[10]='CooldownModifierSecondary',[11]='CooldownModifierSubsystem1',[12]='CooldownModifierSubsystem2',[13]='RefireRateModifierSubsystem3'}
shipIds[26]='54D0DFA14E57170E5CA88AA0B89AF409';rates['54D0DFA14E57170E5CA88AA0B89AF409']={[9]='RefireRateModifierPrimary',[10]='RefireRateModifierSecondary',[11]='CooldownModifierSubsystem1',[12]='RefireRateModifierSubsystem2',[13]='CooldownModifierSubsystem3'}
shipIds[27]='BAC28DC14785A1BB535EFC8C5493363C';rates['BAC28DC14785A1BB535EFC8C5493363C']={[9]='RefireRateModifierPrimary',[10]='CooldownModifierSecondary',[11]='CooldownModifierSubsystem1',[12]='CooldownModifierSubsystem2',[13]='RefireRateModifierSubsystem3'}
shipIds[28]='43F6918449A10D489FB8948394814C10';rates['43F6918449A10D489FB8948394814C10']={[9]='RefireRateModifierPrimary',[10]='RefireRateModifierSecondary',[11]='CooldownModifierSubsystem1',[12]='RefireRateModifierSubsystem2',[13]='CooldownModifierSubsystem3'}
shipIds[29]='E6AB6576452D92A66130C3B9DFC0CAD3';rates['E6AB6576452D92A66130C3B9DFC0CAD3']={[9]='RefireRateModifierPrimary',[10]='CooldownModifierSecondary',[11]='RefireRateModifierSubsystem1',[12]='RefireRateModifierSubsystem2',[13]='CooldownModifierSubsystem3'}
shipIds[30]='631F72BD449A24A05AB022950FD34B28';rates['631F72BD449A24A05AB022950FD34B28']={[9]='RefireRateModifierPrimary',[10]='RefireRateModifierSecondary',[11]='CooldownModifierSubsystem1',[12]='RefireRateModifierSubsystem2',[13]='CooldownModifierSubsystem3'}
shipIds[31]='451B35444A8050A857541BAC1D75753D';rates['451B35444A8050A857541BAC1D75753D']={[9]='RefireRateModifierPrimary',[10]='RefireRateModifierSecondary',[11]='CooldownModifierSubsystem1',[12]='RefireRateModifierSubsystem2',[13]='RefireRateModifierSubsystem3'}
shipIds[32]='CD8A513447E61CF2928BB185AE26138B';rates['CD8A513447E61CF2928BB185AE26138B']={[9]='RefireRateModifierPrimary',[10]='RefireRateModifierSecondary',[11]='CooldownModifierSubsystem1',[12]='RefireRateModifierSubsystem2',[13]='RefireRateModifierSubsystem3'}
shipIds[33]='20090F1A40A2E7A97DDB7A8EA437A69C';rates['20090F1A40A2E7A97DDB7A8EA437A69C']={[9]='RefireRateModifierPrimary',[10]='RefireRateModifierSecondary',[11]='CooldownModifierSubsystem1',[12]='RefireRateModifierSubsystem2',[13]='CooldownModifierSubsystem3'}
shipIds[34]='04F07A294367CA512614BC8A43B052CA';rates['04F07A294367CA512614BC8A43B052CA']={[9]='RefireRateModifierPrimary',[10]='CooldownModifierSecondary',[11]='CooldownModifierSubsystem1',[12]='RefireRateModifierSubsystem2',[13]='CooldownModifierSubsystem3'}
shipIds[35]='7AD71B5846A966A6F05844BFFC9D941E';rates['7AD71B5846A966A6F05844BFFC9D941E']={[9]='RefireRateModifierPrimary',[10]='RefireRateModifierSecondary',[11]='CooldownModifierSubsystem1',[12]='RefireRateModifierSubsystem2',[13]='CooldownModifierSubsystem3'}
shipIds[36]='3D00470D4738A8FA14F637963FF5CE8A';rates['3D00470D4738A8FA14F637963FF5CE8A']={[9]='RefireRateModifierPrimary',[10]='RefireRateModifierSecondary',[11]='CooldownModifierSubsystem1',[12]='RefireRateModifierSubsystem2',[13]='RefireRateModifierSubsystem3'}
local attributes={'DamageModifier','CaptureRateModifier','EnergyRegenRateModifier','MaxThrustSpeedModifier','MaxReverseThrustSpeedModifier','MaxStrafeSpeedModifier','MaxVerticalSpeedModifier','MaxYawSpeedModifier'}
local function applyStatus(a,label,seconds,changes)
 local receiver=a.p.StatusEffectReceiverComponent
 if not valid(receiver) or not same(receiver:GetOwner(),a.p) then return 'UNAVAILABLE' end
 local component=StaticConstructObject(StaticFindObject('/Script/spacegame.GenericStatusModifierComponent'),a.p)
 if not valid(component) then return 'UNAVAILABLE' end
 local props=component.GenericStatusModifierProperties
 local fields={}
 for i,v in ipairs(changes) do fields[i]={ModifierName=v[1],FloatValue=v[2]} end
 props.FloatModifierArray=fields
 if #props.FloatModifierArray~=#fields then return 'BADVALUE' end
 receiver:AddSimpleStatusEffect(
    {Name=label,LocName=FText(label),Duration=seconds,TeamFilter=0,SelfStacking=1,MaxNumStacks=1,
     bDontReplicate=true,bHideFromHUD=true,ArrayIndex=65535,MetadataID=4294967295},
    props,{Inflictor=a.p,Team=a.team},a.p)
 return receiver:HasStatusEffect(label) and 'ADDED' or 'CHECK'
end
local function mobility(a,slow)
 local values=slow and {-.4,-.4,-.25,-.4,-.4,-.25,-.15} or {.3,.3,.3,.3,.3,.3}
 local keys={'ThrustAccelModifier','StrafeAccelModifier','VerticalAccelModifier','MaxStrafeSpeedModifier','MaxThrustSpeedModifier','MaxVerticalSpeedModifier','YawAccelModifier'}
 local changes={}
 for i,v in ipairs(values) do changes[i]={keys[i],v} end
 return applyStatus(a,slow and 'Fleet Slow' or 'Fleet Boost',slow and 10 or 7,changes)
end

local function guidOf(a)
 local g=a.p:GetShipGUID()
 return string.format('%08X%08X%08X%08X',g.A&0xffffffff,g.B&0xffffffff,g.C&0xffffffff,g.D&0xffffffff)
end
local function guidParts(id)
 local function num(k) return tonumber(id:sub(k,k+7),16) end
 return {A=num(1),B=num(9),C=num(17),D=num(25)}
end
local function lastStand()
 return mode:lower():find('horde') or mode:lower():find('laststand') or mode:lower():find('finalstand')
end
-- The map owns these controllers. Only edit a single current pawn, never
-- replace a pilot, schedule a respawn or change the wave's bookkeeping.
local waveActions={heal=true,protect=true,release=true,hp=true,reset=true,stat=true,
 preset=true,resetall=true,restore=true,kill=true,damage=true,slow=true,boost=true,
 plasma=true,level=true,move=true}
local function waveMember(a)
 if not a.bot then return false end
 local logic=FindFirstOf('Map_FinalStand_Logic_C')
 if not valid(logic) then return false end
 local found=false
 logic.Enemies:ForEach(function(_,entry)
  if same(entry:get(),a.c) then found=true end
 end)
 return found
end
local liveModes={BP_FrontLineGameMode_ProvingGrounds_C=true,BP_FrontLineGameMode_Coop_C=true,BP_FrontLineGameMode_Quickplay_C=true,BP_FrontLineGameMode_QuickplayPVP_C=true,BP_FrontLineGameMode_Random_C=true,BP_ActionConquestGameMode_Fog_C=true,BP_ActionConquestGameMode_3v3_C=true,BP_ActionConquestGameMode_Quickplay_C=true,BP_ActionConquestGameMode_QuickplayPVP_C=true,BP_ConquestGameMode_Coop_C=true,
 BP_ConquestGameMode_ProvingGrounds_C=true,BP_ActionConquestGameMode_C=true,BP_FrontLineGameMode_C=true,
 BP_FrontLineGameModeVIP_C=true,BP_PayloadGameMode_C=true,BP_GameMode_Push_C=true}
local function allowFleet()
 return liveModes[mode] or lastStand()
end
local function tag(a)
 return a.player..'/'..a.s:GetFullName()..'/'..a.c:GetFullName()
end
local function lobbyFile(name)
 local path='ue4ss/Mods/PrivateLobby/Scripts/'..name
 return io.open(path,'r') or io.open('spacegame/Binaries/Win64/'..path,'r')
end
local function draftLevels()
 if fleet.drafted then return fleet.drafted end
 fleet.drafted={}
 if profile:match('^PrivateSpace') or profile=='Lab' then
  local f=lobbyFile('applied.txt')
  if f then
   for row in f:lines() do
    local team,id,level=row:match('^BP_RankedDraftingGameMode_C ([12]) (%d+) (%d) true$')
    if id then fleet.drafted[tonumber(id)]={team=tonumber(team),level=tonumber(level)+1} end
   end
   f:close()
  end
 end
 return fleet.drafted
end
local function knownLevel(a)
 if not a.bot then return end
 local pilot=draftLevels()[a.player]
 return levels[tag(a)] or (pilot and pilot.level)
end
local function normalShip(a)
 if not a.bot then return true end
 if fleet.owned[tag(a)] then return true end
 if a.s.R_bIsHelperBot then return false end
 if mode=='BP_FrontLineGameModeVIP_C' then
  local pilot=draftLevels()[a.player]
  if not pilot or pilot.team~=a.team then return false end
 end
 local controller=a.c:GetClass():GetFName():ToString()
 return controller=='BotPlayerController_C'
end
local function collectPoints(gm)
 local points={}
 for _,class in ipairs({'Station','JumpDestination'}) do
  for _,o in ipairs(FindAllOf(class) or {}) do
   -- Stations and jump points live in streaming sublevels with their own world objects.
   if valid(o) and #points<120 and o:GetFullName():find('/Game/Maps/',1,true) then
    local name=o:GetFullName()
    local kind=class=='JumpDestination' and 'jump' or name:find('HomeBase') and 'base' or name:find('MiningFacility') and 'mine' or 'station'
    local team=tonumber(name:match('/T([12])Base/')) or 0
    local v=o:K2_GetActorLocation()
    for _,q in ipairs(boxes) do
     if inside(q,v,0) then
      points[#points+1]=string.format('M %s %d %.0f %.0f %.0f',kind,team,v.X,v.Y,v.Z)
      break
     end
    end
   end
  end
 end
 return points
end
local function cancel()
 limit={}
 fleet.respawn={}
 for _,t in pairs(fleet.owned or {}) do t.fx=nil end
 fleet.queue={};fleet.events={};fleet.toRemove={};fleet.waves=nil;fleet.jobs={}
end
-- Limit live additions to HumanAI's ally observation budget. Never resize
-- matchmaking, the draft or the public session to make room for a command.
local teamLimit=16
local function room(gm,team)
 local n,used=teamLimit,{}
 for _,s in ipairs(FindAllOf('SpaceGamePlayerState') or {}) do
  if valid(s) and not s.bIsInactive and not s.bOnlySpectator and s.Team==team
     and same(s:GetWorld(),gm:GetWorld()) and valid(s:GetOwner()) then
   -- Include players between pawns. Reuse holes without renumbering survivors.
   n=n-1;used[s.R_PlayerIndexInTeam]=true
  end
 end
 for _,task in ipairs(fleet.queue) do if task.team==team then n=n-1 end end
 if n>0 then
  for index=0,teamLimit-1 do if not used[index] then return n,index end end
 end
 return 0
end
local function queue(gm,id,team,level,count,protected,stats,group)
 if not allowFleet() or not id or not rates[id] or level<1 or level>10 or team<1 or team>2 or count<1 or count>40 then return 'DENIED' end
 if lastStand() and team==2 then return 'WAVE' end
 local n=math.min(room(gm,team),count)
 if n==0 then return 'FULL' end
 if not group then fleet.batch=fleet.batch+1;group=fleet.batch end
 for i=1,n do
  fleet.queue[#fleet.queue+1]={team=team,level=level,guid=id,god=protected,stats=stats,batch=group}
 end
 return (n<count and 'CAPPED_' or 'QUEUED_')..n
end
local function create(gm,t)
 if lastStand() and t.team==2 then return 'WAVE' end
 local n,seat=room(gm,t.team)
 if not allowFleet() or n<1 or not valid(gm.DefaultBotControllerClass) then return 'FULL' end
 local lib=StaticFindObject('/Script/spacegame.Default__GameplayBlueprintLibrary')
 local c=lib:ServerSpawnCustomBotPlayer(gm,'Fleet '..round..'-'..sequence,t.team,t.level-1,gm.DefaultBotControllerClass)
 if not valid(c) or not valid(c.PlayerState) or not c.PlayerState.bIsABot or c.PlayerState.Team~=t.team then return 'CHECK' end
 c.PlayerState.R_PlayerIndexInTeam=seat
 t.untilTime=os.time()+35
 t.created=sequence
 fleet.owned[c.PlayerState.PlayerId..'/'..c.PlayerState:GetFullName()..'/'..c:GetFullName()]=t
 c.PlayerState:ServerSetDesiredShipGUID(guidParts(t.guid))
 return 'REQUESTED'
end
local function spawn(a,gm,actors,index,team,level)
 return queue(gm,index==0 and guidOf(a) or shipIds[index],team,level,1)
end
-- UE4SS exposes the first float in each reflected fixed array. Only register
-- read aliases for the remaining elements when both array spans are verified.
local rateLayout
local function exposeRates()
 if rateLayout~=nil then return rateLayout end
 rateLayout=false
 local path='/Script/spacegame.ShipSubsystemsComponent'
 local cls=StaticFindObject(path)
 if not valid(cls) then return false end
 local offsets={}
 cls:ForEachProperty(function(p)
  if p:GetClass():GetFName():ToString()=='FloatProperty' then offsets[p:GetFName():ToString()]=p:GetOffset_Internal() end
 end)
 local first,nextRate,last=offsets.CooldownModifiers,offsets.RefireRateModifiers,offsets.ChargeTimeModifiers
 if not first or not nextRate or not last or nextRate-first~=44 or last-nextRate~=44 then return false end
 for _,name in ipairs({'CooldownModifiers','RefireRateModifiers'}) do
  for i=1,10 do
   RegisterCustomProperty({Name='Fleet'..name..i,Type=PropertyTypes.FloatProperty,BelongsToClass=path,OffsetInternal=offsets[name]+4*i})
  end
 end
 rateLayout=true
 return true
end
local function statKey(a,n)
 local group=rates[guidOf(a)]
 return attributes[n] or (group and group[n])
end
-- The native reader is local to the host. A request never supplies a module,
-- a field name or a pointer. Only live components on this pawn are eligible.
local readLimits
local function includeLimits(a,sc,result)
 local fm=a.p.FlightModelComponent
 if not valid(sc) or not valid(fm) or not same(sc:GetOwner(),a.p) or not same(fm:GetOwner(),a.p) then return end
 if readLimits==nil then
  readLimits=false
  local module=package.loadlib(dir..'FleetLiveSolo.dll','fleet_live')
  if module then readLimits=module end
 end
 if readLimits then
  result[1],result[4],result[5],result[6],result[7],result[8]=readLimits(sc:GetAddress(),fm:GetAddress())
 end
end
local function readings(a)
 local p=a.p
 local result={}
 if not p:IsShipInitialised() or a.h:GetCurrentHealth()<=0 or a.h:GetMaxHealth()<=200 then return result end
 local cap,energy=p.CaptureComponent,p.EnergyComponent
 if valid(cap) then result[2]=cap:GetFinalCaptureRate()*100 end
 if valid(energy) then result[3]=energy:GetEnergyRegenRate() end
 local sc,store=p.SubsystemsComponent,p.ReplicatedDataStoreComponent
 pcall(includeLimits,a,sc,result)
 local group=rates[guidOf(a)]
 if group and valid(sc) and valid(store) then
  local ok,available=pcall(exposeRates)
  for n,key in pairs(group) do
   local ability=key:find('^Cooldown')
   local source=ability and 'CooldownModifiers' or 'RefireRateModifiers'
   local factor=ability and 1+store.R_AbilityCooldownModifier or 1
   local value
   if n==9 then value=sc[source]
   elseif ok and available then value=sc['Fleet'..source..(n-9)] end
   if value and value>.001 and value<=1000 and factor>.001 and factor<100 then
    result[n]=100/(value*factor)
   end
  end
 end
 return result
end
local function liveValues(a)
 local ok,values=pcall(readings,a)
 return ok and values or {}
end
local function displayValues(a)
 local v=liveValues(a)
 local fields={}
 for i=1,19 do
  local x=v[i]
  fields[i]=x and x>=0 and x<100000 and math.floor(100*x+.5) or '-'
 end
 return 'V '..a.id..' '..table.concat(fields,',')
end
-- Only the Fleet contribution is remembered. The engine is the source of
-- truth for any crew bonus, upgrade or temporary effect acquired since Apply.
local function contribution(a,slot,label)
 local saved=fleet.applied[a.id]
 if not saved or not saved[slot] then return 0 end
 if not a.p.StatusEffectReceiverComponent:HasStatusEffect(label) then
  saved[slot]=nil;return 0
 end
 return saved[slot]
end
local function setContribution(a,slot,label,key,delta)
 if delta~=delta or math.abs(delta)>(slot==0 and 10000000 or 1000) then return 'LIMIT' end
 if math.abs(delta)<.000001 then delta=0 end
 local r=applyStatus(a,label,delta==0 and 1 or 7200,{{key,delta}})
 if r=='ADDED' then
  local saved=fleet.applied[a.id] or {}
  saved[slot]=delta~=0 and delta or nil
  fleet.applied[a.id]=saved
 end
 return r
end
local function changeHull(a,n,reset)
 local label='Fleet Admin Hull'
 local old=contribution(a,0,label)
 local current=a.h:GetMaxHealth()
 local initial=current-old
 -- A saturated max can hide upgrades. Measure the actual base without our
 -- modifier in this same game-thread callback, before a downward change.
 local measure=not reset and current==10000000 and old>0 and n>=1000 and n<current
 if measure then
  local result=setContribution(a,0,label,'MaxHealth',0)
  if result~='ADDED' then return result end
  initial=a.h:GetMaxHealth()
  if n<initial*.25 then
   setContribution(a,0,label,'MaxHealth',old)
   return 'LIMIT'
  end
 end
 if reset then
  if old==0 then return 'UNCHANGED' end
  n=initial
 elseif n<1000 or n>10000000 or n<initial*.25 then return 'LIMIT' end
 local r=setContribution(a,0,label,'MaxHealth',n-initial)
 if r=='ADDED' then
  if reset then n=a.h:GetMaxHealth() end
  limit[a.id]={max=math.floor(n+.5),expires=os.time()+2}
 elseif measure then setContribution(a,0,label,'MaxHealth',old) end
 return r
end
local function targetDelta(n,live,old,target)
 if n>=9 then
  if live<=0 or 1+old<=0 then return end
  return live*(1+old)/target-1
 end
 return old+(target-live)/100
end
local function stat(a,n,x)
 local key=statKey(a,n)
 if not key then return 'UNAVAILABLE' end
 local label='Fleet '..key
 if x==0 then return setContribution(a,n,label,key,0) end
 if x<100 or x>1000000 then return 'LIMIT' end
 local old=contribution(a,n,label)
 local live=liveValues(a)[n]
 if not live then return 'UNAVAILABLE' end
 local delta=targetDelta(n,live,old,x/100)
 if not delta or (n>=9 and delta<=-.999) then return 'LIMIT' end
 return setContribution(a,n,label,key,delta)
end
local function preset(a,stats)
 local applied,skipped=0,0
 for i=0,19 do
  local x=stats[i]
  if x and x~=0 then
   local r=i==0 and changeHull(a,x,false) or stat(a,i,x)
   if r=='ADDED' then applied=applied+1 else skipped=skipped+1 end
  end
 end
 return 'APPLIED_'..applied..'_SKIP_'..skipped
end
local function restore(a,normal)
 local ok=true
 local saved=fleet.applied[a.id] or {}
 for n=1,19 do
  if saved[n] and stat(a,n,0)~='ADDED' then ok=false end
 end
 if saved[0] then
  local outcome=changeHull(a,0,true)
  if outcome~='ADDED' and outcome~='UNCHANGED' then ok=false end
 end
 if normal then
  if god[a.id] then a.h:SetInvulnerable(false);god[a.id]=nil end
  a.h:SetHealth(a.h:GetMaxHealth())
 end
 return ok and 'RESET' or 'CHECK'
end
local function battle(gm,t)
 local total=0
 local batch=t.batch or fleet.batch+1
 for team=1,2 do
  for i=1,math.min(room(gm,team),t[team]) do
   local id=t.guid or shipIds[math.random(#shipIds)]
   local level=t.level==0 and math.random(10) or t.level
   if queue(gm,id,team,level,1,false,t.stats,batch)=='QUEUED_1' then total=total+1 end
  end
 end
 if total==0 then return 'FULL' end
 if not t.batch then fleet.batch=batch end
 return (total<t[1]+t[2] and 'CAPPED_' or 'QUEUED_')..total
end

local frigates={'SmallBeamShip','SmallGunnerShip','SmallHealerShip','SmallKamikaziShip','SmallMissileShip','SmallShieldingShip'}
local function escorts()
 fleet.escorts=fleet.escorts or {}
 return fleet.escorts
end
local function liveFrigates(gm)
 local objects={}
 for _,o in ipairs(FindAllOf('MovingTurretPlatform') or {}) do
  if valid(o) and same(o:GetWorld(),gm:GetWorld()) and not o:IsActorBeingDestroyed() then
   objects[o:GetFullName()]=o
  end
 end
 return objects
end
local function clearEscorts(gm,k,keepJobs)
 local group=escorts()[k]
 local count=0
 if group then
  for key,o in pairs(liveFrigates(gm)) do
   if group.units[key]==o:GetAddress() then o:K2_DestroyActor();count=count+1 end
  end
  escorts()[k]=nil
 end
 if not keepJobs then
  for i=#fleet.jobs,1,-1 do
   if fleet.jobs[i].target==k then table.remove(fleet.jobs,i) end
  end
 end
 return count
end
local function addEscorts(a,n,count)
 if lastStand() and a.team==2 then return 'WAVE' end
 if not frigates[n] or count<1 or count>20 or not allowFleet() then return 'DENIED' end
 local k=tag(a)
 local total=0
 for _,g in pairs(escorts()) do for _,qty in pairs(g.types) do total=total+qty end end
 if count+total+#fleet.jobs>20 then return 'LIMIT' end
 for i=1,count do fleet.jobs[#fleet.jobs+1]={target=k,kind=n,expires=os.time()+45} end
 return 'QUEUED_'..count
end
local function makeEscort(a,gm,job)
 local name=frigates[job.kind]
 local path='/Game/Blueprints/SimpleAIShips/'..name..'.'..name
 local cls=StaticFindObject(path..'_C')
 if not valid(cls) then LoadAsset(path);cls=StaticFindObject(path..'_C') end
 if not valid(cls) then return 'NO_CLASS' end
 local lib=StaticFindObject('/Script/spacegame.Default__GameplayBlueprintLibrary')
 local f=lib:ServerSpawnSmallAIShip(gm,a.c,cls,a.team)
 if not valid(f) or f:GetClass():GetFName():ToString()~=name..'_C' then return 'CHECK' end
 local g=escorts()[job.target] or {id=a.id,team=a.team,units={},types={}}
 escorts()[job.target]=g
 g.units[f:GetFullName()]=f:GetAddress()
 g.types[job.kind]=(g.types[job.kind] or 0)+1
 f:SetEscortTarget(a.p)
 return 'ESCORT_READY'
end
local function relocate(a)
 local g=escorts()[tag(a)]
 if g then g.relocate=true end
end
local function escortTick(actors,gm)
 fleet.markers={}
 if not allowFleet() or (not next(escorts()) and #fleet.jobs==0) then return end
 local found={}
 for _,a in pairs(actors) do found[tag(a)]=a end
 local objects=liveFrigates(gm)
 for k,g in pairs(escorts()) do
  local a=found[k]
  if a and a.h:GetCurrentHealth()>0 and not a.p:IsJumping() and a.p:IsShipInitialised() then
   g.missing=nil
   if g.team~=a.team or g.id~=a.id or g.relocate then
    clearEscorts(gm,k,a.team==g.team)
    if a.team==g.team then
     for kind,n in pairs(g.types) do addEscorts(a,kind,n) end
    end
   else
    for key,ptr in pairs(g.units) do
     local f=objects[key]
     if f and f:GetAddress()==ptr then
      local v=f:K2_GetActorLocation()
      table.insert(fleet.markers,string.format('M frigate %d %.0f %.0f %.0f',a.team,v.X,v.Y,v.Z))
     end
    end
   end
  elseif not a then
   g.missing=g.missing or os.time()
   if os.time()-g.missing>90 then clearEscorts(gm,k) end
  end
 end
 if sequence%2==0 and #fleet.jobs>0 then
  local job=fleet.jobs[1]
  local a=found[job.target]
  if os.time()>job.expires then table.remove(fleet.jobs,1);fleet.notice='EXPIRED'
  elseif a and a.h:GetCurrentHealth()>0 and a.p:IsShipInitialised() and not a.p:IsJumping() then
   table.remove(fleet.jobs,1)
   fleet.notice=makeEscort(a,gm,job)
  end
 end
end

local dummyClass='BP_AI_ShipPawn_Firing_Range_DoNothing'
local function dummy(a)
 return a.p:GetClass():GetFName():ToString()==dummyClass..'_C'
end
local function aiClass(name)
 local path='/Game/Blueprints/Ai/'..name..'.'..name
 if not valid(StaticFindObject(path..'_C')) then LoadAsset(path) end
 return StaticFindObject(path..'_C')
end
local function rangeTarget(gm,a,guid,team,fx)
 if lastStand() then return 'WAVE' end
 if not allowFleet() or not rates[guid] or (team~=1 and team~=2) then return 'DENIED' end
 local n,seat=room(gm,team)
 if n==0 then return 'FULL' end
 local lib=StaticFindObject('/Script/spacegame.Default__GameplayBlueprintLibrary')
 local pawnClass,controller=aiClass(dummyClass),aiClass('FiringRangeAIController')
 local original=gm.DefaultShipAIControllerClass
 if not valid(pawnClass) or not valid(controller) or not valid(original)
    or original:GetFName():ToString()~='SpaceGameAIController' then return 'NO_CLASS' end
 local name='Range-'..launch:sub(1,8)..'-'..round..'-'..sequence
 -- No yields here. The factory reads this instance property synchronously.
 gm.DefaultShipAIControllerClass=controller
 -- This factory takes a string, unlike ServerSetDesiredShipGUID (FGuid).
 local ok,p=pcall(function() return lib:ServerSpawnAIShipByGUID(a.p,name,guid,team,a.p,pawnClass) end)
 gm.DefaultShipAIControllerClass=original
 if not same(gm.DefaultShipAIControllerClass,original) then return 'CHECK_CLASS' end
 if not ok or not valid(p) then return 'SPAWN_FAILED' end
 local c,s=p.Controller,p.PlayerState
 if not valid(c) or not valid(s) or not same(c.PlayerState,s) or not s.bIsABot or s.Team~=team
    or not same(c:GetClass(),controller) or not same(p:GetClass(),pawnClass) then
  lib:ServerDestroyAIPlayer(gm,name)
  return 'CHECK_TARGET'
 end
 s.R_PlayerIndexInTeam=seat
 fleet.batch=fleet.batch+1
 fleet.owned[tag({player=s.PlayerId,s=s,c=c})]={team=team,guid=guid,level=1,range=name,fx=fx,batch=fleet.batch,created=sequence,untilTime=os.time()+35}
 return 'RANGE_DEPLOYED'
end
local function removeBot(a,actors,gm)
 local k=tag(a)
 local t=fleet.owned[k]
 if dummy(a) then
  if not t or not t.range then return 'NATIVE' end
  local lib=StaticFindObject('/Script/spacegame.Default__GameplayBlueprintLibrary')
  if not lib:ServerDestroyAIPlayer(gm,t.range) then return 'CHECK_REMOVE' end
 else
  if t and t.range then return 'CHECK_TARGET' end
  gm:RemoveAIPlayer(a.c)
 end
 actors[a.id]=nil
 clearEscorts(gm,k)
 fleet.owned[k]=nil;fleet.events[k]=nil;levels[k]=nil;fleet.respawn[k]=nil
 fleet.removing=fleet.removing or {}
 fleet.removing[k]=os.time()+12
 return 'REQUESTED'
end
local function canTransfer(a,actors)
 if lastStand() or mode=='BP_FrontLineGameModeVIP_C' or not allowFleet() then return false end
 local policy=os.getenv('MAKICHIKA_FS_PVE_ONLY')
 if policy and policy~='0' then return false end
 if profile=='Solo' then return true end
 if profile:match('^PrivateSpace') or profile=='Lab' then
  if a.bot then return true end
  local f=lobbyFile('seats.txt')
  if not f then return false end
  local allowed=false
  for row in f:lines() do
   local id=row:match('^(%d+) [12] %d 0$')
   if tonumber(id)==a.player then allowed=true end
  end
  f:close()
  return allowed
 end
 -- Public pre-draft voting can select PvE after the process was started.
 -- Require evidence of two human sides before moving a human to red.
 if not a.bot and a.team==2 then return true end
 for _,v in pairs(actors) do if not v.bot and v.team==2 then return true end end
 return false
end
local function transfer(a,actors,gm)
 if not canTransfer(a,actors) then return 'TEAM_LOCKED' end
 if not a.p:IsShipInitialised() or a.h:GetMaxHealth()<=200 or a.p:IsWarpingHome()
    or (a.bot and a.h:IsInvulnerable()) then return 'BUSY' end
 local team=3-a.team
 local n,seat=room(gm,team)
 if n==0 then return 'FULL' end
 local k=tag(a)
 if fleet.toRemove[k] or fleet.events[k] then return 'BUSY' end
 local old=a.s.R_PlayerIndexInTeam
 local ok=pcall(function()
  a.s.Team=team;a.s.R_PlayerIndexInTeam=seat
  assert(a.s:GetTeam()==team and a.s.R_PlayerIndexInTeam==seat)
  if a.bot then a.h:ServerDie() else a.c:ServerForceRespawn() end
 end)
 actors[a.id]=nil
 if not ok then
  if valid(a.s) then a.s.Team=a.team;a.s.R_PlayerIndexInTeam=old end
  return 'CHECK_TEAM'
 end
 if fleet.owned[k] then fleet.owned[k].team=team end
 fleet.events[k]={id=a.id,team=team,seat=seat,expires=os.time()+90}
 return 'TRANSFER_PENDING'
end
-- Never leave the last enemy invulnerable when the owner leaves the console.
-- Re-resolve the exact pawn generation. Never retain Unreal objects across ticks.
local function releaseWaveGuard(a)
 if god[a.id]=='wave' then
  if a.h:IsInvulnerable() then a.h:SetInvulnerable(false) end
  god[a.id]=nil
 end
end
local function expireWaveGuards(actors,force)
 if not fleet.waveGuards then return end
 for id,guard in pairs(fleet.waveGuards) do
  local a=actors and actors[id]
  if not a or god[id]~='wave' or force or os.time()>=guard.deadline then
   -- Losing a controller or its wave list must also end our temporary grant.
   -- A pilot between snapshots may have lost its roster entry before the pawn.
   if god[id]=='wave' and not a then
    for _,p in ipairs(FindAllOf('ShipPawn') or {}) do
     if valid(p) and p:GetAddress()==guard.pawn and p:GetFullName()==guard.name
       and valid(p.HealthComponent) and p.HealthComponent:GetAddress()==guard.health then
      a={id=id,h=p.HealthComponent}
      break
     end
    end
   end
   if a then releaseWaveGuard(a) end
   god[id]=nil
   fleet.waveGuards[id]=nil
  end
 end
 if not next(fleet.waveGuards) then fleet.waveGuards=nil end
end
local function change(a,op,n,actors,gm,x,y)
 local p,h=a.p,a.h
 if h:GetCurrentHealth()<=0 or not same(a.c.Pawn,p) then return 'BUSY' end
 if p:IsJumping() and not (a.wave and op=='kill') then return 'BUSY' end
 if lastStand() and a.team==2 and not a.wave then return 'WAVE' end
 if not a.wave and not normalShip(a) then return 'OBJECTIVE' end
 if dummy(a) and (op=='level' or op=='refit' or op=='transfer' or op=='respawn' or op=='escort') then return 'RANGE_ONLY' end
 if op=='heal' then
  h:SetHealth(h:GetMaxHealth())
 elseif op=='protect' then
  local guard=fleet.guard[a.team]
  if guard then guard[tag(a)]=nil end
  if h:IsInvulnerable() then return 'ALREADY' end
  if a.wave then
   fleet.waveGuards=fleet.waveGuards or {}
   fleet.waveGuards[a.id]={deadline=os.time()+15,pawn=p:GetAddress(),health=h:GetAddress(),name=p:GetFullName()}
  end
  god[a.id]=a.wave and 'wave' or true
  h:SetInvulnerable(true)
 elseif op=='release' then
  local guard=fleet.guard[a.team]
  if guard then guard[tag(a)]=true end
  if not god[a.id] then return 'NATIVE' end
  h:SetInvulnerable(false);god[a.id]=nil
 elseif op=='hp' or op=='reset' then
  return changeHull(a,n,op=='reset')
 elseif op=='stat' and y==4 and n>=1 and n<=19 then
  return stat(a,n,x)
 elseif op=='restore' or op=='resetall' then
  fleet.respawn[tag(a)]=nil
  if op=='restore' and fleet.guard[a.team] then fleet.guard[a.team][tag(a)]=true end
  return restore(a,op=='restore')
 elseif op=='escort' then return addEscorts(a,n,x)
 elseif op=='disband' then return 'REMOVED_'..clearEscorts(gm,tag(a))
 elseif op=='kill' and allowFleet() then
  if a.wave then releaseWaveGuard(a) end
  if h:IsInvulnerable() then return 'PROTECTED' end
  actors[a.id]=nil
  if a.deathRow then a.deathList[#a.deathList+1]=a.deathRow end;h:ServerDie();return 'REQUESTED'
 elseif op=='damage' then
  if h:IsInvulnerable() or h:GetCurrentHealth()<=100 then return 'PROTECTED' end
  h:ApplySimpleDamage(100,a.s)
 elseif op=='range' and y>=0 and y<=4 then
  return rangeTarget(gm,a,n==0 and guidOf(a) or shipIds[n],x,y)
 elseif (op=='respawn' or op=='refit') and allowFleet() then
  if not p:IsShipInitialised() or h:GetMaxHealth()<=200 or p:IsWarpingHome() or (a.bot and h:IsInvulnerable()) then return 'BUSY' end
  if op=='refit' then
   if not shipIds[n] then return 'UNKNOWN' end
   fleet.respawn[tag(a)]=nil
   local guid=guidParts(shipIds[n])
   if not a.bot then a.c:ServerUpdateDesiredShipIndexAndGUID(n-1,guid) end
   a.s.bUseForcedLoadout=false
   a.s:ServerSetDesiredShipGUID(guid)
  end
  fleet.events[tag(a)]={id=a.id,guid=op=='refit' and shipIds[n] or guidOf(a),expires=os.time()+70}
  actors[a.id]=nil
  if a.deathRow then a.deathList[#a.deathList+1]=a.deathRow end
  if a.bot then h:ServerDie() else a.c:ServerForceRespawn() end
  return 'REQUESTED'
 elseif op=='transfer' and allowFleet() and n==3-a.team then
  return transfer(a,actors,gm)

 elseif op=='slow' or op=='boost' then return mobility(a,op=='slow')
 elseif op=='plasma' then
  if h:IsInvulnerable() or h:GetCurrentHealth()<=9 then return 'PROTECTED' end
  h:ApplySimpleDamage(9,a.s)
 elseif op=='spawn' then return spawn(a,gm,actors,n,x,y)
 elseif op=='remove' and a.bot and allowFleet() then
  return removeBot(a,actors,gm)
 elseif op=='level' and a.bot and n>=1 and n<=10 then
  a.c:SetBotDifficultyType(n-1);levels[tag(a)]=n
 elseif op=='move' then
  local q=boxes[n]
  if q and not playable(q) then return 'STAGING' end
  if not q or not x or not y or h:GetMaxHealth()<=200 or p:IsWarpingHome() or not p:IsShipInitialised() then return 'BUSY' end
  local dest={X=x,Y=y,Z=inside(q,a.pos,700) and a.pos.Z or q.z+math.min(q.d*.25,3000)}
  if not inside(q,dest,700) then return 'BOUNDS' end
  for _,other in pairs(actors) do
   if other~=a and (other.pos.X-x)^2+(other.pos.Y-y)^2+(other.pos.Z-dest.Z)^2<1200^2 then return 'OCCUPIED' end
  end
  local lib=StaticFindObject('/Script/Engine.Default__KismetSystemLibrary')
  local occupied={}
  if lib:SphereOverlapActors(gm,dest,700,{0,1,2,3,4,5},StaticFindObject('/Script/Engine.Actor'),{p},occupied) then
   return 'COLLISION'
  end
  p:TeleportShip(dest,3)
  local actual=p:K2_GetActorLocation()
  if not inside(q,actual,0) or math.abs(actual.X-x)>600 or math.abs(actual.Y-y)>600 then return 'CHECK' end
  a.pos=vector(actual)
  relocate(a)
 else return 'DENIED' end
 return 'OK'
end
local function ownedAction(actors,op,n)
 if not allowFleet() then return 'DENIED' end
 if op=='rangefx' and (lastStand() or n<0 or n>4) then return 'DENIED' end
 local latest,key,count=nil,nil,0
 for id,a in pairs(actors) do
  local k=tag(a)
  local t=fleet.owned[k]
  if a.bot and t and t.ready and not fleet.toRemove[k] and not (lastStand() and a.team==2)
    and t.team==a.team and t.guid==guidOf(a) and a.h:GetCurrentHealth()>0 and normalShip(a) then
   if op=='rangefx' then
    if t.range and dummy(a) then t.fx=n;count=count+1 end
   elseif not latest or t.created>latest.created or (t.created==latest.created and id>latest.id) then
    latest={created=t.created,id=id};key=k
   end
  end
 end
 if op=='rangefx' then return 'TARGETS_'..count end
 if not key then return 'NO_SPAWN' end
 fleet.toRemove[key]=os.time()+40
 return 'REMOVAL_QUEUED'
end
local function queueRemoval(actors,team,undo)
 if not allowFleet() then return 'DENIED' end
 if undo then
  if fleet.waves and fleet.waves.batch==fleet.batch then fleet.waves=nil end
  for i=#fleet.queue,1,-1 do if fleet.queue[i].batch==fleet.batch then table.remove(fleet.queue,i) end end
  for k,t in pairs(fleet.owned) do if t.batch==fleet.batch then fleet.toRemove[k]=os.time()+40 end end
 else
  if team~=1 and team~=2 then return 'DENIED' end
  if lastStand() and team==2 then return 'WAVE' end
  if fleet.waves and fleet.waves.team==team then fleet.waves=nil end
  for i=#fleet.queue,1,-1 do if fleet.queue[i].team==team then table.remove(fleet.queue,i) end end
  for _,a in pairs(actors) do
   if a.bot and a.team==team and normalShip(a) then fleet.toRemove[tag(a)]=os.time()+30 end
  end
 end
 return 'REMOVAL_QUEUED'
end
local function readStats(data)
 if data=='' then return {} end
 if not data:match('^ V4,%d+[,0-9]+$') then return end
 local values={}
 local n=0
 for token in (data:sub(5)..','):gmatch('(.-),') do
  local x=tonumber(token)
  if n>19 or not x or (x~=0 and (x<(n==0 and 1000 or 100) or x>(n==0 and 10000000 or 1000000))) then return end
  values[n]=x;n=n+1
 end
 if n==20 then return values end
end
local function teamGuard(actors,team,on)
 if not allowFleet() or (team~=1 and team~=2) then return 'DENIED' end
 if lastStand() and team==2 then return 'WAVE' end
 fleet.guard[team]=on and {} or nil
 if not on then
  for _,a in pairs(actors) do
   if a.team==team and a.bot and god[a.id]=='team' and normalShip(a) then
    a.h:SetInvulnerable(false);god[a.id]=nil
   end
  end
 end
 return on and 'GUARD_ON' or 'GUARD_OFF'
end
-- Four fixed files per profile. No player names, commands or user-supplied paths.
-- Version 1 of the V20 scenario format. Ally and Enemy are absolute team IDs.
-- Match the pinned shipIds order, including Black Widow's space.
local scenario={}
do
 local hulls={
  'Aegis','Basilisk','Black Widow','Brawler','Centurion','Colossus','Destroyer','Displacer',
  'Disruptor','Endeavor','Enforcer','Equalizer','Executioner','Furion','Ghost','Gladiator',
  'Guardian','Hunter','Infiltrator','Interceptor','Leviathan','Overseer','Paladin','Paragon',
  'Persecutor','Pioneer','Protector','Punisher','Raider','Ranger','Raven','Reaper','Sentinel',
  'Superlifter','Venturer','Watchman'
 }
 local names,ids={},{}
 for i,name in ipairs(hulls) do
  names[shipIds[i]]=name
  ids[name:lower()]=shipIds[i]
 end
 function scenario.encode(rows)
  local entries={}
  for i,t in ipairs(rows) do
   if not names[t.guid] or not t.level then return nil end
   entries[i]=string.format('    {"Ship":"%s","Side":"%s","Difficulty":%d,"Count":1,"God":%s}',
    names[t.guid],t.team==1 and 'Ally' or 'Enemy',t.level-1,t.protect and 'true' or 'false')
  end
  table.sort(entries)
  return '{\n  "Version":1,\n  "Ships":[\n'..table.concat(entries,',\n')..'\n  ]\n}\n'
 end

 -- Only consume the closed schema emitted by ConvertTo-Json. No arbitrary
 -- nesting, paths, escaped strings, dynamic names or user-supplied code.
 local function parse(data)
  local pos=data:sub(1,3)=='\239\187\191' and 4 or 1
  local function ws()
   pos=data:match('^[ \r\n\t]*()',pos)
  end
  local function accept(token)
   ws()
   if data:sub(pos,pos+#token-1)~=token then return false end
   pos=pos+#token
   return true
  end
  local function word()
   ws()
   local s,nextPos=data:match('^"([A-Za-z0-9 ]+)"()',pos)
   assert(s and #s<=32)
   pos=nextPos
   return s:lower()
  end
  local function integer()
   ws()
   local value,nextPos=data:match('^([0-9][0-9]?)()',pos)
   assert(value and (#value==1 or value:sub(1,1)~='0'))
   pos=nextPos
   return tonumber(value)
  end
  local function boolean()
   if accept('true') then return true end
   assert(accept('false'))
   return false
  end
  local function object(schema,count)
   assert(accept('{'))
   local fields={}
   for i=1,count do
    if i>1 then assert(accept(',')) end
    local k=word()
    assert(schema[k] and fields[k]==nil and accept(':'))
    fields[k]=schema[k]()
   end
   assert(accept('}'))
   return fields
  end
  local shape={ship=word,side=word,difficulty=integer,count=integer,god=boolean}
  local teams={ally=1,enemy=2}
  local function ships()
   assert(accept('['))
   local rows={}
   repeat
    local item=object(shape,5)
    local guid,team=ids[item.ship],teams[item.side]
    assert(guid and team and item.difficulty<=9 and item.count>=1 and #rows+item.count<=40)
    for i=1,item.count do
     rows[#rows+1]={guid=guid,team=team,level=item.difficulty+1,protect=item.god}
    end
   until not accept(',')
   assert(accept(']'))
   return rows
  end
  local root=object({version=integer,ships=ships},2)
  ws()
  assert(root.version==1 and pos==#data+1)
  return root.ships
 end
 function scenario.decode(data)
  local ok,rows=pcall(parse,data)
  if ok then return rows end
 end
end

local function roster(actors,gm,slot,save,format,stats)
 if slot<1 or slot>4 then return 'DENIED' end
 if format~=nil and format~=0 and format~=1 then return 'DENIED' end
 local json=format==1
 local path=profile..'.roster'..slot
 if json then path=profile..'.scenario'..slot..'.json' end
 local bound=json and 65536 or 1500
 if save then
  local rows={}
  for _,a in pairs(actors) do
   if a.bot and not (lastStand() and a.team==2) and normalShip(a) and not dummy(a) then
    local guid=guidOf(a)
    if rates[guid] then
     if json then
      rows[#rows+1]={guid=guid,team=a.team,level=knownLevel(a),protect=god[a.id]}
     else
      rows[#rows+1]=table.concat({guid,a.team,knownLevel(a) or 10,god[a.id] and 1 or 0},' ')
     end
    end
   end
  end
  if #rows==0 or #rows>teamLimit*2 then return 'NO_SAVE' end
  local data
  if json then
   data=scenario.encode(rows)
   if not data then return 'UNKNOWN_LEVEL' end
  else
   table.sort(rows)
   data='FLEET1\n'..table.concat(rows,'\n')..'\nEND'
  end
  if not write(path,data) or read(path,bound)~=data then return 'SAVE_FAILED' end
  return 'SAVED_'..#rows
 end
 local data=read(path,bound)
 if not data then return 'NO_SAVE' end
 local rows
 if json then
  rows=scenario.decode(data)
  if not rows then return 'BAD_SAVE' end
  if #rows+#fleet.queue>40 then return 'QUEUE_LIMIT' end
 else
  local body=data:match('^FLEET1\n(.+)\nEND$')
  if not body then return 'BAD_SAVE' end
  rows={}
  for row in (body..'\n'):gmatch('(.-)\n') do
   local guid,team,level,protect=row:match('^(%x+) ([12]) (%d%d?) ([01])$')
   level,team=tonumber(level),tonumber(team)
   if not rates[guid] or not level or level<1 or level>10 or #rows>=teamLimit*2 then return 'BAD_SAVE' end
   rows[#rows+1]={guid=guid,team=team,level=level,protect=protect=='1'}
  end
 end
 if lastStand() then
  for _,t in ipairs(rows) do if t.team==2 then return 'WAVE' end end
 end
 local added=0
 for _,t in ipairs(rows) do
  if queue(gm,t.guid,t.team,t.level,1,t.protect,stats,fleet.batch+1)=='QUEUED_1' then added=added+1 end
 end
 if added==0 then return 'FULL' end
 fleet.batch=fleet.batch+1
 return (added<#rows and 'CAPPED_' or 'QUEUED_')..added
end
local function work(actors,gm)
 if not allowFleet() then return end
 local now=os.time()
 local w=fleet.waves
 if w and now>=w.due then
  w[w.team]=w.first+w.index*w.step
  fleet.notice=battle(gm,w)..'_WAVE_'..(w.index+1)
  w.due=now+w.gap;w.index=w.index+1
  if w.index>=w.count then fleet.waves=nil end
 end
 for k,event in pairs(fleet.events) do
  if event.expires<now then fleet.notice='NOT_CONFIRMED';fleet.events[k]=nil end
 end
 for k,expiry in pairs(fleet.toRemove) do if now>expiry then fleet.toRemove[k]=nil;fleet.notice='NOT_CONFIRMED' end end
 if fleet.removing and next(fleet.removing) then
  local present={}
  for _,s in ipairs(FindAllOf('SpaceGamePlayerState') or {}) do
   if valid(s) and not s.bIsInactive and same(s:GetWorld(),gm:GetWorld()) and valid(s:GetOwner()) then
    present[tag({player=s.PlayerId,s=s,c=s:GetOwner()})]=true
   end
  end
  for k,expiry in pairs(fleet.removing) do
   if not present[k] or now>expiry then
    fleet.removing[k]=nil;fleet.notice=present[k] and 'NOT_CONFIRMED' or 'REMOVED'
   end
  end
 end
 for id,a in pairs(actors) do
  local k=tag(a)
  local ev=fleet.events[k]
  local plan=fleet.respawn[k]
  if plan and plan.id~=id and not fleet.toRemove[k] and a.h:GetCurrentHealth()>0 and a.h:GetMaxHealth()>200
     and a.p:IsShipInitialised() and not a.p:IsJumping() then
   if not normalShip(a) or (lastStand() and a.team==2) or guidOf(a)~=plan.guid then
    fleet.respawn[k]=nil;fleet.notice='PROFILE_STOPPED'
   else
    plan.id=id
    fleet.notice=preset(a,plan.stats)
   end
  end
  local guard=fleet.guard[a.team]
  if guard and not guard[k] and not ev and not fleet.toRemove[k] and a.bot and not (lastStand() and a.team==2)
     and normalShip(a) and not dummy(a) and a.h:GetCurrentHealth()>0 and not a.h:IsInvulnerable()
     and a.p:IsShipInitialised() and not a.p:IsJumping() then
   a.h:SetInvulnerable(true);god[id]='team'
  end
  if ev and ev.id~=id and a.h:GetMaxHealth()>200 and a.h:GetCurrentHealth()>0 and a.p:IsShipInitialised()
     and ((ev.team and ev.team==a.team and a.s.R_PlayerIndexInTeam==ev.seat and valid(a.p.TargetableComponent)
           and a.p.TargetableComponent.Team==ev.team) or (ev.guid and guidOf(a)==ev.guid)) then
   fleet.events[k]=nil;fleet.notice=ev.team and 'TEAM_CHANGED' or 'HULL_READY'
  end
  local t=fleet.owned[k]
  if t and not t.ready and not t.warned and t.untilTime<now then t.warned=true;fleet.notice='CHECK_HULL' end
  if a.bot and not (lastStand() and a.team==2) and (t or fleet.toRemove[k]) and normalShip(a)
     and a.h:GetCurrentHealth()>0 and a.p:IsShipInitialised() and not a.p:IsJumping() then
   if fleet.toRemove[k] then
    fleet.toRemove[k]=nil
    fleet.notice=removeBot(a,actors,gm)
    return
   elseif t and t.team==a.team and guidOf(a)==t.guid and t.ready and t.fx and t.fx>0 and sequence%2==0 then
    change(a,({'slow','boost','plasma','damage'})[t.fx],0,actors,gm)
   elseif t and t.team==a.team and guidOf(a)==t.guid and not t.ready and a.h:GetMaxHealth()>200 then
    t.ready=true;levels[k]=levels[k] or t.level
    if t.stats and next(t.stats) then fleet.notice=preset(a,t.stats) end
    if t.god and not a.h:IsInvulnerable() then change(a,'protect',0,actors,gm) end
   end
  end
 end
 if #fleet.queue>0 and sequence%4==0 then
  fleet.notice=create(gm,table.remove(fleet.queue,1))
 end
end

local function execute(data,actors,gm,right)
 local token,seq,op,id,n,x,y,tail=data:match('^(%x+%-%d+) (%d+) (%l+) (%d+) (%-?%d+) (%-?%d+) (%-?%d+)(.*)$')
 if token~=launch..'-'..round then return end
 seq,id,n,x,y=tonumber(seq),tonumber(id),tonumber(n),tonumber(x),tonumber(y)
 if seq<=ack or seq>sequence or sequence-seq>4 or math.abs(n)>((op=='hp' or op=='reset') and 10000000 or 1000000) or math.abs(x)>5000000 or math.abs(y)>5000000 then return end
 ack=seq
 if right~='control' then message='DENIED';return end
 local a=actors[id]
 if a and lastStand() and a.team==2 then
  if not waveActions[op] or not waveMember(a) then message='WAVE';return end
  a.wave=true
 end
 if op=='cancel' then cancel();message='CANCELED'
 elseif op=='stopships' then fleet.queue={};fleet.waves=nil;message='SPAWNS_STOPPED'
 elseif op=='stopqueue' then
  fleet.queue={};message='QUEUE_STOPPED'
 elseif op=='stopwaves' then
  local w=fleet.waves
  if w then
   for i=#fleet.queue,1,-1 do if fleet.queue[i].batch==w.batch then table.remove(fleet.queue,i) end end
   fleet.waves=nil
  end
  message=w and 'WAVES_STOPPED' or 'NO_WAVES'
 elseif (op=='rangefx' or op=='undolast') and id==0 then message=ownedAction(actors,op,n)
 elseif op=='undo' or op=='purge' then message=queueRemoval(actors,n,op=='undo')
 elseif op=='queue' and a and not (lastStand() and a.team==2) then
  local count,protect,stats=tail:match('^ (%d+) ([01])(.*)$')
  stats=stats and readStats(stats)
  if not stats then message='DENIED';return end
  message=queue(gm,n==0 and guidOf(a) or shipIds[n],x,y,tonumber(count),protect=='1',stats)
 elseif op=='repeatstats' and allowFleet() and a and normalShip(a) and not dummy(a) and not (lastStand() and a.team==2) then
  local k=tag(a)
  if n==0 then fleet.respawn[k]=nil;message='PROFILE_STOPPED';return end
  local stats=readStats(tail)
  if n~=1 or not stats or a.h:GetCurrentHealth()<=0 or not a.p:IsShipInitialised() then message='DENIED';return end
  message='EMPTY_PROFILE'
  for _,v in pairs(stats) do
   if v~=0 then
    fleet.respawn[k]={id=id,guid=guidOf(a),stats=stats}
    message='ON_RESPAWN'
    break
   end
  end
 elseif op=='preset' and a and a.h:GetCurrentHealth()>0 and not a.p:IsJumping() and (a.wave or normalShip(a)) then
  local stats=readStats(tail)
  message=stats and preset(a,stats) or 'DENIED'
 elseif op=='battle' and allowFleet() and not lastStand() and a and x>=0 and x<=teamLimit and n>=0 and n<=teamLimit and n+x>0 and y>=0 and y<=10 then
  local index,raw=tail:match('^ (%d+)(.*)$')
  index=tonumber(index)
  local stats=raw and readStats(raw)
  if not stats or not index or index>#shipIds then message='DENIED';return end
  message=battle(gm,{n,x,level=y,guid=shipIds[index],stats=stats})
 elseif op=='waves' and allowFleet() and not lastStand() and a and n>=1 and n<=50 and x>=1 and x<=teamLimit and y>=0 and y<=10 then
  if fleet.waves then message='STOP_WAVES_FIRST';return end
  local gap,index,level,team,raw=tail:match('^ (%d+) (%d+) (%d+) ([12])(.*)$')
  gap,index,level,team=tonumber(gap),tonumber(index),tonumber(level),tonumber(team)
  local stats=raw and readStats(raw)
  if not stats or not gap or gap<10 or gap>3600 or index>#shipIds or level>10 then message='DENIED';return end
  fleet.batch=fleet.batch+1
  fleet.waves={0,0,batch=fleet.batch,count=n,first=x,step=y,index=0,gap=gap,team=team,due=os.time(),guid=shipIds[index],level=level,stats=stats}
  message='WAVES_TEAM_'..team
 elseif (op=='save' or op=='load') and allowFleet() then
  local stats=readStats(tail)
  message=stats and roster(actors,gm,n,op=='save',x,stats) or 'DENIED'
 elseif op=='guard' and (x==0 or x==1) then
  message=teamGuard(actors,n,x==1)
 elseif id==0 and (op=='heal' or op=='protect' or op=='release') and n>=0 and n<=2 then
  local count=0
  for _,v in pairs(actors) do
   if v.bot and (n==0 or v.team==n) and change(v,op,0,actors,gm)=='OK' then count=count+1 end
  end
  message='BOTS_'..count
 elseif op=='speed' and n>=5 and n<=500 then
  local lib=StaticFindObject('/Script/Engine.Default__GameplayStatics')
  lib:SetGlobalTimeDilation(gm,n/100)
  message=string.format('SPEED_%.2f',lib:GetGlobalTimeDilation(gm))
 elseif a then message=change(a,op,n,actors,gm,x,y)
 else message='STALE' end
end
local pending,lastError,lastWatch=false,nil,0
local function ownerPresent(pilot,team)
 local owner=read('owner',64)
 if not owner or owner=='' then return false end
 for _,s in ipairs(FindAllOf('SpaceGamePlayerState') or {}) do
  if valid(s) and not s.bIsABot and not s.bIsInactive and not s.bOnlySpectator and
    s.PlayerId==pilot and s.Team==team and s:GetPlayerName():ToString()==owner then
   local c=s:GetOwner()
   if valid(c) and same(c.PlayerState,s) then return true end
  end
 end
 return false
end
local previousWatch
local function authorization()
 return 'control',tonumber(read(profile..'.watch',16) or '')
end
-- Profile-local aggregate only. Independent from F1 grants and targeting state.
local nextCount,lastCount,nextRefresh=0,nil,0
local function countTeams(now)
 local humans,bots,seen=0,0,{}
 for _,s in ipairs(FindAllOf('SpaceGamePlayerState') or {}) do
  if valid(s) and not s.bIsInactive and not s.bOnlySpectator and (s.Team==1 or s.Team==2) and s.PlayerId>0 then
   local c=s:GetOwner()
   if valid(c) and same(c.PlayerState,s) then
    if seen[s.PlayerId] then return end
    seen[s.PlayerId]=true
    if s.bIsABot then bots=bots+1 else humans=humans+1 end
   end
  end
 end
 local counts=humans..' '..bots
 if counts~=lastCount or now>=nextRefresh then
  if write(profile..'.counts',counts..'\n') then lastCount=counts;nextRefresh=now+15 end
 end
end
local lastLease
-- Share high hull values through directed, empty notifications. Integer HP
-- fits exactly in a float through 10M. Keep the shared UE net format intact.
local sendHull
do
 local tracked,nextScan={},0
 local function collect(s,viewers,ships)
  if not valid(s) or s.bIsInactive or s.bOnlySpectator or s.PlayerId<=0 or (s.Team~=1 and s.Team~=2) then return end
  local c=s:GetOwner()
  if not valid(c) or not same(c.PlayerState,s) then return end
  local w=s:GetWorld()
  if not valid(w) or not valid(w.AuthorityGameMode) then return end
  local p=c.Pawn
  if not s.bIsABot then viewers[#viewers+1]={c=c,p=p,team=s.Team,w=w} end
  if not valid(p) or not same(p.PlayerState,s) or not same(p:GetWorld(),w) then return end
  local h=p.HealthComponent
  if not valid(h) then return end
  local mx=math.floor(h:GetMaxHealth()+.5)
  if mx<1048575 or mx>10000000 then return end
  local hp=math.floor(h:GetCurrentHealth()+.5)
  if hp<=0 or hp>mx then return end
  ships[#ships+1]={id=s.PlayerId,team=s.Team,w=w,p=p,addr=h:GetAddress(),hp=hp,mx=mx}
 end
 local function spotted(v,a)
  if not valid(v.p) or not valid(v.p.HealthComponent) or v.p.HealthComponent:GetCurrentHealth()<=0
     or v.p:HasBeenJammed() or not valid(a.p.TargetableComponent) then return false end
  if a.p:IsCloaked() and not a.p:IsCloakRevealed() then return false end
  return a.p.TargetableComponent:IsVisibleToEnemyPlayer()
      and (a.p:HasBeenDetected() or a.p:HasBeenForceSpotted())
 end
 function sendHull()
  local now=os.time()
  if not next(tracked) and now==nextScan then return end
  nextScan=now
  local live,viewers,ships={},{},{}
  for _,s in ipairs(FindAllOf('SpaceGamePlayerState') or {}) do collect(s,viewers,ships) end
  for _,a in ipairs(ships) do
   local prior=tracked[a.addr]
   local seen={}
   local top,cur
   for _,v in ipairs(viewers) do
    if same(v.w,a.w) and (v.team==a.team or spotted(v,a)) then
     local key=v.c:GetAddress()
     seen[key]=true
     local refresh=not prior or prior.time~=now or prior.id~=a.id or not prior.seen[key]
     if refresh or prior.mx~=a.mx then
      top=top or FName('Makichika_HullMax_v1_'..a.id,EFindName.FNAME_Add)
      v.c:ClientMessage('',top,-a.mx)
     end
     if a.hp>=1048575 and (refresh or prior.hp~=a.hp) then
      cur=cur or FName('Makichika_HullNow_v1_'..a.id,EFindName.FNAME_Add)
      v.c:ClientMessage('',cur,-a.hp)
     end
    end
   end
   live[a.addr]={time=now,id=a.id,hp=a.hp,mx=a.mx,seen=seen}
  end
  tracked=live
 end
end

local function tick()
 if not detect() then return end
 pcall(sendHull)
 if os.time()~=lastLease then
  lastLease=os.time()
  write('Solo.lease',tostring(lastLease))
 end
 local now=os.time()
 if now>=nextCount then
  nextCount=now+3
  pcall(countTeams,now)
 end
 local right,t=authorization()
 if t==0 then lastWatch=0 elseif t and math.abs(os.time()-t)<=2 then lastWatch=t end
 if math.abs(os.time()-lastWatch)>2 or (right~='view' and right~='control') then
  if fleet.waveGuards then expireWaveGuards(snapshot(),true) end
  if sequence>0 then
   cancel()
   write(profile..'.state','')
   sequence=0;ack=0;round=round+1
  end
  return
 end
 local actors,gm,waiting=snapshot()
 expireWaveGuards(actors,right~='control')
 if not actors then return end
 if right=='control' then work(actors,gm);escortTick(actors,gm) else cancel() end
 local cmd=read(profile..'.request',320)
 if cmd then
  local ok,err=pcall(execute,cmd,actors,gm,right)
  if not ok then message='ERROR';if lastError~=err then print('[FleetAdmin] '..tostring(err)..'\n');lastError=err end end
 end
 sequence=sequence+1
 local out={table.concat({launch..'-'..round,sequence,os.time(),profile,mode,right,ack,message},' ')}
 if not fleet.points or sequence%40==1 then fleet.points=collectPoints(gm) end
 for _,v in ipairs(fleet.points) do out[#out+1]=v end
 local pendingCount=#fleet.queue+#fleet.jobs
 for _ in pairs(fleet.toRemove) do pendingCount=pendingCount+1 end
 for _ in pairs(fleet.removing or {}) do pendingCount=pendingCount+1 end
 out[#out+1]='Q '..pendingCount..' '..fleet.notice
 out[#out+1]='G '..(fleet.guard[1] and 1 or 0)..' '..(fleet.guard[2] and 1 or 0)
 for _,v in ipairs(fleet.markers or {}) do out[#out+1]=v end
 for i,q in ipairs(boxes) do
  out[#out+1]=string.format('S %d %.0f %.0f %.0f %.0f %.0f %.0f %s',i,q.x,q.y,q.z,q.w,q.h,q.d,q.name)
 end
 for _,row in ipairs(waiting) do out[#out+1]=row end
 for id,a in pairs(actors) do
  local hp,mx=health(a)
  local plan=limit[id]
  if right=='control' and plan then
   if mx==plan.max then
    if hp>mx then a.h:SetHealth(mx);hp,mx=health(a) end
    limit[id]=nil
   elseif os.time()>plan.expires then
    if hp>mx and mx>0 then a.h:SetHealth(mx);hp,mx=health(a) end
    message='CHECK';limit[id]=nil
   end
  end
  local guid=guidOf(a)
  if fleet.respawn[tag(a)] then out[#out+1]='R '..id end
  local entry=previous[a.player]
  local lvl=knownLevel(a) or 0
  local target=dummy(a)
  if entry and not target and not (lastStand() and a.team==2) then
   if hp>0 or not entry.row then
    entry.row=string.format('D %d %d %d %d %d %d %s %s',id,a.player,a.team,a.bot and 1 or 0,math.max(0,hp),lvl,guid,a.name)
   end
  end
  if hp<=0 then
   if entry and entry.row then entry.dead=true;out[#out+1]=entry.row end
  else
  out[#out+1]=string.format('P %d %d %d %d %d %d %.0f %.0f %.0f %d %d %s %s',id,a.player,a.team,a.bot and 1 or 0,hp,mx,a.pos.X,a.pos.Y,a.pos.Z,a.h:IsInvulnerable() and 1 or 0,lvl,guid,target and 'Range target' or a.name)
  out[#out+1]=displayValues(a)
  end
 end
 for id in pairs(fleet.applied) do
  if not actors[id] then fleet.applied[id]=nil;limit[id]=nil end
 end
 write(profile..'.state',table.concat(out,'\n')..'\nEND')
end
LoopAsync(250,function()
 if pending then return end
 pending=true
 ExecuteInGameThread(function()
  local ok,err=pcall(tick)
  pending=false
  if not ok and err~=lastError then lastError=err;print('[FleetAdmin] '..tostring(err)..'\n') end
 end)
end)
