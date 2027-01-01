-- Owner console, rendered inside W_MainHUD_01. Never reads other pawns on the client.
local dir=(os.getenv('LOCALAPPDATA')..'/PrivateSpace/Fleet')..'/'
local ships,catalog={},{}
catalog[1]="Aegis";ships['80C054A748F1BAABA7FDA09168054B73']=catalog[1]
catalog[2]="Basilisk";ships['6D22A2D740E6D2217A48F4947BCF9861']=catalog[2]
catalog[3]="Black Widow";ships['747DEE6D476875B019857EA5D30D170E']=catalog[3]
catalog[4]="Brawler";ships['5B80159348B5CD480E07EB967950F7C9']=catalog[4]
catalog[5]="Centurion";ships['A878C8B04B8177BF0BA612B97069ADCD']=catalog[5]
catalog[6]="Colossus";ships['CCAA8EFC48379FCDB11C24B649795998']=catalog[6]
catalog[7]="Destroyer";ships['75AFB889459F2EEF8B6BF5AB61ABD438']=catalog[7]
catalog[8]="Displacer";ships['B0EAB08C4553A594C34426AE5CE6897A']=catalog[8]
catalog[9]="Disruptor";ships['6CFCB7834AA56ADE1F064E83EBDBECE1']=catalog[9]
catalog[10]="Endeavor";ships['186BE8CE40151435863FAA9339418EC7']=catalog[10]
catalog[11]="Enforcer";ships['2FA3BF8A41485B3E77DA3BA2E12E6EEF']=catalog[11]
catalog[12]="Equalizer";ships['0D7F05F34FA2F59D379CF9821E0F5C93']=catalog[12]
catalog[13]="Executioner";ships['1CB7531942CAA92F5741739A9124B5C9']=catalog[13]
catalog[14]="Furion";ships['FB09DFA0428992D18A32AEBE47CB9AD1']=catalog[14]
catalog[15]="Ghost";ships['C890501B4E153EE73B7189A8CA811488']=catalog[15]
catalog[16]="Gladiator";ships['3CD44BFB40EDAA2C05E7C99FA24F0731']=catalog[16]
catalog[17]="Guardian";ships['94722BAE45AB5D87A57E2A8CAD1C4619']=catalog[17]
catalog[18]="Hunter";ships['04F456694A1981252D1370B0D7CFCE94']=catalog[18]
catalog[19]="Infiltrator";ships['EBE532C246872D08ACB1F2BFC16E29A4']=catalog[19]
catalog[20]="Interceptor";ships['026A1CF143A04A2320BB1493FC97E2CF']=catalog[20]
catalog[21]="Leviathan";ships['05BBCBAA41CB21B6C98E129FE6A9651F']=catalog[21]
catalog[22]="Overseer";ships['9A93FF8A41BEB20D24C000B52930A637']=catalog[22]
catalog[23]="Paladin";ships['19975BA247BC0095F887E78EF5EDA693']=catalog[23]
catalog[24]="Paragon";ships['1253D6F14151734ECBAA3F8C92C66BDF']=catalog[24]
catalog[25]="Persecutor";ships['406A83094DAC130A4938D9B809BDBEAB']=catalog[25]
catalog[26]="Pioneer";ships['54D0DFA14E57170E5CA88AA0B89AF409']=catalog[26]
catalog[27]="Protector";ships['BAC28DC14785A1BB535EFC8C5493363C']=catalog[27]
catalog[28]="Punisher";ships['43F6918449A10D489FB8948394814C10']=catalog[28]
catalog[29]="Raider";ships['E6AB6576452D92A66130C3B9DFC0CAD3']=catalog[29]
catalog[30]="Ranger";ships['631F72BD449A24A05AB022950FD34B28']=catalog[30]
catalog[31]="Raven";ships['451B35444A8050A857541BAC1D75753D']=catalog[31]
catalog[32]="Reaper";ships['CD8A513447E61CF2928BB185AE26138B']=catalog[32]
catalog[33]="Sentinel";ships['20090F1A40A2E7A97DDB7A8EA437A69C']=catalog[33]
catalog[34]="Superlifter";ships['04F07A294367CA512614BC8A43B052CA']=catalog[34]
catalog[35]="Venturer";ships['7AD71B5846A966A6F05844BFFC9D941E']=catalog[35]
catalog[36]="Watchman";ships['3D00470D4738A8FA14F637963FF5CE8A']=catalog[36]
local function read(name,n)
 local f=io.open(dir..name,'rb')
 if f then local s=f:read(n+1);f:close();if s and #s<=n then return s end end
end
local function write(name,data)
 local f=io.open(dir..name,'wb');if not f then return end
 f:write(data);f:close();return true
end
local function grant()
 for _,channel in ipairs({'Solo','Room'}) do
  local t=tonumber(read(channel..'.lease',16) or '')
  if t and math.abs(os.time()-t)<=2 then return channel,'control' end
 end
 local value=read('grant',80) or ''
 local profile,right=value:match('^(%w+) (%l+)$')
 if right=='control' or right=='view' then return profile,right end
end
local function decode(profile)
 local data=read(profile..'.state',32768)
 if not data or data:sub(-4)~='\nEND' then return end
 local token,seq,t,server,mode,right,ack,status=data:match('^(%x+%-%d+) (%d+) (%d+) (%w+) ([%w_]+) (%l+) (%d+) ([%w_%.]+)\n')
 if server~=profile or math.abs(os.time()-tonumber(t))>2 then return end
 local s={token=token,seq=seq,mode=mode,right=right,ack=ack,status=status,players={},roster={},sectors={},byid={},pois={},pending=0,event="READY"}
 for row in data:gmatch('[^\n]+') do
  if row:sub(1,2)=='P ' then
   local id,player,team,bot,hp,mx,x,y,z,god,level,guid,name=row:match('^P (%d+) (%d+) ([12]) ([01]) (%d+) (%d+) (%-?%d+) (%-?%d+) (%-?%d+) ([01]) (%d+) (%x+) (.*)$')
   if not id then return end
   local a={id=id,num=tonumber(player),team=tonumber(team),bot=bot=='1',hp=tonumber(hp),mx=tonumber(mx),x=tonumber(x),y=tonumber(y),z=tonumber(z),god=god=='1',level=tonumber(level),name=name,ship=ships[guid] or 'Ship'}
   a.live={}
   s.byid[id]=a;table.insert(s.players,a)
   s.roster[#s.roster+1]=a
  elseif row:sub(1,2)=='D ' then
   local id,player,team,bot,prior,level,guid,name=row:match('^D (%d+) (%d+) ([12]) ([01]) (%d+) (%d+) (%x+) (.*)$')
   if not id then return end
   s.roster[#s.roster+1]={dead=true,num=tonumber(player),team=tonumber(team),bot=bot=='1',
    hp=0,sortHP=tonumber(prior),level=tonumber(level),name=name,ship=ships[guid] or 'Ship'}
  elseif row:sub(1,2)=='V ' then
   local id,values=row:match('^V (%d+) ([%d,%-]+)$')
   local a=s.byid[id]
   if a then
    local n=0
    for raw in values:gmatch('[^,]+') do n=n+1;a.live[n]=tonumber(raw) end
   end
  elseif row:sub(1,2)=='M ' then
   local kind,team,x,y,z=row:match('^M (%l+) ([012]) (%-?%d+) (%-?%d+) (%-?%d+)$')
   if kind then s.pois[#s.pois+1]={kind=kind,team=tonumber(team),x=tonumber(x),y=tonumber(y),z=tonumber(z)} end
  elseif row:sub(1,2)=='R ' then
   local id=row:match('^R (%d+)$')
   if id then s.respawn=s.respawn or {};s.respawn[id]=true end
  elseif row:sub(1,2)=='G ' then
   local blue,red=row:match('^G ([01]) ([01])$')
   s.guard={blue=='1',red=='1'}
  elseif profile=='Room' and row:sub(1,2)=='L ' then
   s.roomRoster=row:match('^L ([0-9A-Za-z]+)$')
  elseif row:sub(1,2)=='Q ' then
   local n,event=row:match('^Q (%d+) ([%w_]+)$')
   if n then s.pending=tonumber(n);s.event=event end
  elseif row:sub(1,2)=='S ' then
   local i,x,y,z,w,h,d,name=row:match('^S (%d+) (%-?%d+) (%-?%d+) (%-?%d+) (%d+) (%d+) (%d+) ([%w_]+)$')
   if i then table.insert(s.sectors,{i=i,x=tonumber(x),y=tonumber(y),z=tonumber(z),w=tonumber(w),h=tonumber(h),d=tonumber(d),name=name}) end
  end
 end
 return s
end
local function valid(o) return o and o:IsValid() end
local active,ui,busy=false,nil,false
-- Discovery stays within this Windows user's Fleet directory. Never use a
-- network-supplied name as a path or a player name alone as an access grant.
local function ownerPilot(pc)
 local state=pc.PlayerState
 if not valid(state) or state.bIsABot or state.bIsInactive or state.bOnlySpectator then return end
 local channel=grant()
 if channel~='Room' and channel~='Solo' then
  local owner=read('owner',64)
  if not owner or owner=='' or state:GetPlayerName():ToString()~=owner then return end
 end
 if state.PlayerId<=0 or (state.Team~=1 and state.Team~=2) then return end
 return tostring(state.PlayerId)..' '..tostring(state.Team)
end
local function heartbeat()
 local t=tostring(os.time())
 if ui.authorization=='Automatic' then
  t=table.concat({t,ui.pilot,ui.lookup,ui.profile},' ')
 end
 write((ui.authorization=='Solo' or ui.authorization=='Room') and ui.authorization..'.watch' or 'watch',t)
end
local function discover()
 local candidate,launch
 local routes=read('routes',1024) or ''
 for name in routes:gmatch('[^\r\n]+') do
  if #name<=64 and name:match('^%w+$') and name~='Automatic' then
   local answer=read(name..'.offer',140) or ''
   local lookup,t,run=answer:match('^(%d+) (%d+) (%x+)$')
   if lookup==ui.lookup and #run==32 and math.abs(os.time()-tonumber(t))<=2 then
    if candidate and candidate~=name then return nil,'MULTIPLE MATCHES' end
    candidate,launch=name,run
   end
  end
 end
 return candidate,launch
end
local function color(r,g,b,a) return {R=r,G=g,B=b,A=a or 1} end
-- Fleet panels use the PrivateSpace lobby palette in linear UMG colour.
local function ink(rgb)
 return color(((rgb>>16)/255)^2.2,(((rgb>>8)&255)/255)^2.2,((rgb&255)/255)^2.2)
end
local black,panel,field=ink(0x090b0d),ink(0x101214),ink(0x171a1c)
local button,grid,edge=ink(0x373022),ink(0x252a2d),ink(0x454a4d)
local white,muted,gold,amber=ink(0xf1f1ef),ink(0xc3c9cc),ink(0xffedb9),ink(0xedd797)
local rim,outline,bronze=ink(0xc5cbcd),ink(0x62696a),ink(0xb69758)
local bar,shade=ink(0x1d2225),ink(0x111416)
local selection={ink(0x4e4329),ink(0x403621),ink(0x342c1c),ink(0x221e14)}
local launch={ink(0x702d1d),ink(0x60271a),ink(0x512016),ink(0x431912)}
local copper,cream=ink(0xce8c65),ink(0xfff4db)
local teamColor={color(.075,.56,1),color(1,.13,.075)}
local function short(str,n)
 if not utf8.len(str) then return '?' end
 local cut=utf8.offset(str,n+1)
 return cut and str:sub(1,cut-1) or str
end
local function node(kind,x,y,w,h)
 ui.count=ui.count+1
 -- Keep each widget and its slot attached for the lifetime of the panel.
 local pool=ui.pool[kind]
 pool.used=pool.used+1
 local item=pool[pool.used]
 if not item then
  local obj=StaticConstructObject(StaticFindObject('/Script/UMG.'..kind),ui.tree)
  local slot=ui.canvas:AddChildToCanvas(obj)
  slot:SetZOrder(ui.count)
  obj:SetVisibility(4)
  item={obj=obj,slot=slot,z=ui.count}
  pool[pool.used]=item
 elseif item.z~=ui.count then
  item.slot:SetZOrder(ui.count);item.z=ui.count
 end
 if item.x~=x or item.y~=y then item.slot:SetPosition({X=x,Y=y});item.x,item.y=x,y end
 if item.w~=w or item.h~=h then item.slot:SetSize({X=w,Y=h});item.w,item.h=w,h end
 if item.hidden then item.obj:SetVisibility(4);item.hidden=false end
 return item
end
local function box(x,y,w,h,c)
 local a=node('Border',x,y,w,h)
 if a.c~=c then a.obj:SetBrushColor(c);a.c=c end
end
local function text(x,y,value,c,scale)
 local a=node('TextBlock',x,y,1400,62)
 if a.str~=value then a.obj:SetText(FText(tostring(value)));a.str=value end
 if a.c~=c then a.obj:SetColorAndOpacity({SpecifiedColor=c,ColorUseRule=0});a.c=c end
 scale=scale or .65
 if a.scale~=scale then
  a.obj:SetRenderTransformPivot({X=0,Y=0})
  a.obj:SetRenderScale({X=scale,Y=scale});a.scale=scale
 end
end
local function region(x,y,w,h,fn)
 table.insert(ui.regions,{x=x,y=y,w=w,h=h,fn=fn})
end
local function frame(x,y,w,h,stroke,fill)
 box(x,y,w,h,stroke)
 box(x+1.5,y+1.5,w-3,h-3,fill)
end
local function btn(x,y,w,title,fn,on)
 local primary=title=='APPLY PROFILE NOW' or title=='CONFIRM' or title=='MOVE' or (title=='APPLY' and y==360)
 local tab=y==169 and x<630
 local accent=primary and launch or on and selection
 if accent then
  box(x,y,w,42,primary and copper or bronze)
  for i=1,4 do box(x+2,y+2+(i-1)*9.5,w-4,9.5,accent[i]) end
 elseif title=='STOP FLEET' then
  box(x+14,y+35,w-28,1,outline)
 else
  frame(x,y,w,42,tab and edge or outline,tab and black or bar)
  if not tab then box(x+2,y+22,w-4,18,shade) end
 end
 local scale=math.min(tab and .60 or .63,(w-12)/math.max(1,#title*22))
 local caption=primary and cream or on and gold or tab and muted or white
 text(x+math.max(6,(w-#title*21*scale)/2),y+8,title,caption,scale)
 region(x,y,w,42,fn)
end
local close,paint
-- The host and the client share the 36-entry F1 catalogue in the same order.
-- Two printable bytes per bot keep 32 entries plus a V4 profile below 320 bytes.
local function fleetCodec(ids)
 local digits='0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefgh'
 local order={}
 for k,id in ipairs(ids) do order[id]=k end
 local function encode(guid,team,level,protect)
  local k=order[guid]
  if not k or (team~=1 and team~=2) or not level or level<0 or level>10 then return end
  local flags=1+level*4+(team-1)*2+(protect and 1 or 0)
  return digits:sub(k,k)..digits:sub(flags,flags)
 end
 local function decode(raw)
  if not raw or #raw==0 or #raw>64 or #raw%2~=0 then return end
  local list={}
  for i=1,#raw,2 do
   local id=digits:find(raw:sub(i,i),1,true)
   local flags=digits:find(raw:sub(i+1,i+1),1,true)
   if not id or not ids[id] or not flags then return end
   flags=flags-1
   list[#list+1]={guid=ids[id],team=1+((flags>>1)&1),level=flags>>2,protect=(flags&1)==1}
  end
  return list
 end
 return encode,decode
end
local roomRoster
do
 local shipIds,indices={},{}
 for i,name in ipairs(catalog) do indices[name]=i end
 for guid,name in pairs(ships) do shipIds[indices[name]]=guid end
 local encode,decode=fleetCodec(shipIds)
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


 roomRoster=function(save,slot,format,snapshot)
  if not slot or slot<1 or slot>4 or slot%1~=0 or (format~=0 and format~=1) then return 'BAD_SAVE' end
  -- These are the four Solo slots on this PC. Room never sends a filename.
  local json=format==1
  local file=json and ('Solo.scenario'..slot..'.json') or ('Solo.roster'..slot)
  local bound=json and 65536 or 1500
  if save then
   local rows=decode(snapshot)
   if not rows then return 'NO_SAVE' end
   local lines={}
   for _,r in ipairs(rows) do
    if r.level==0 then
     if json then return 'UNKNOWN_LEVEL' end
     r.level=10
    end
    lines[#lines+1]=table.concat({r.guid,r.team,r.level,r.protect and 1 or 0},' ')
   end
   table.sort(lines)
   local data=json and scenario.encode(rows) or 'FLEET1\n'..table.concat(lines,'\n')..'\nEND'
   if not write(file,data) or read(file,bound)~=data then return 'SAVE_FAILED' end
   return 'SAVED_'..#rows
  end
  local data=read(file,bound)
  if not data then return 'NO_SAVE' end
  local rows
  if json then
   rows=scenario.decode(data)
  else
   local body=data:match('^FLEET1\n(.+)\nEND$')
   if not body then return 'BAD_SAVE' end
   rows={}
   for row in (body..'\n'):gmatch('(.-)\n') do
    local guid,team,level,protect=row:match('^(%x+) ([12]) (%d%d?) ([01])$')
    rows[#rows+1]={guid=guid,team=tonumber(team),level=tonumber(level),protect=protect=='1'}
   end
  end
  if not rows or #rows==0 or #rows>32 then return 'BAD_SAVE' end
  local parts={}
  for i,t in ipairs(rows) do
   if not t.level or t.level<1 then return 'BAD_SAVE' end
   parts[i]=encode(t.guid,t.team,t.level,t.protect)
   if not parts[i] then return 'BAD_SAVE' end
  end
  return nil,table.concat(parts)
 end
end

local function send(op,id,n,x,y,extra)
 local s=ui.s
 local auth,right=grant()
 if not s or auth~=ui.authorization or right~='control' or ui.right~='control' or s.right~='control' then ui.notice='VIEW ONLY';return end
 if ui.pilot and ownerPilot(ui.pc)~=ui.pilot then return end
 if ui.wait then return end
 if auth=='Room' and (op=='save' or op=='load') then
  local result,packed=roomRoster(op=='save',n,x,s.roomRoster)
  if result then ui.notice=result;ui.redraw=true;return end
  op,id,n,x,y='roster',0,#packed//2,0,0
  extra=packed..(extra and (' '..extra) or '')
 end
 local data=table.concat({s.token,s.seq,op,id,n or 0,x or 0,y or 0},' ')
 if extra then data=data..' '..extra end
 if #data>320 then ui.notice='REQUEST TOO LONG';return end
 ui.command=op:upper()
 if write(ui.profile..'.request',data) then ui.wait=s.seq;ui.notice='SENDING  /  '..op:upper() end
end
local function selectShip(a)
 ui.confirm=nil;ui.repeating=nil;ui.edit=nil;ui.id=a.id;ui.target={num=a.num,team=a.team,name=a.name,ship=a.ship,bot=a.bot};ui.level=a.level>0 and a.level or 10;ui.point=nil
end
local function zoom(delta)
 ui.zoom=math.max(1,math.min(8,ui.zoom+delta))
end
local function contains(q,a)
 return math.abs(q.x-a.x)<q.w and math.abs(q.y-a.y)<q.h and math.abs(q.z-a.z)<q.d
end
-- Sector IDs are server indices. Filtering changes only the client view.
local function sectorKey(name)
 return (name:lower():gsub('^bp_sector_?',''):gsub('_%d+$',''):gsub('_',''))
end
local function playable(q)
 local key=sectorKey(q.name)
 return q.w>0 and q.h>0 and not (key:find('spawn',1,true) or key:match('^t%d+jump%d*$') or key:match('^jump%d*$'))
end
local function nativeLayout(list)
 local map,alias={},{}
 local function family(k)
  return k:match('^(%a+)%d+$') or k
 end
 for _,q in ipairs(list) do
  local k=sectorKey(q.name)
  local f=family(k)
  if alias[f]==nil then alias[f]=k else alias[f]=false end
 end
 local function readWidget(v)
  if not (valid(v) and valid(v.Sector) and v.Width>0 and v.Height>0) then return end
  local path=v.Sector:GetFullName()
  local id=path:match('%.ShipDetectionArea_?([%w_]+)$') or path:match('%.BP_Sector_?([%w_]+)$')
  if id and id:find('^Blueprint') then
   local team=path:match('Map_Push_Logic_(T[12])Sector')
   if team then id=team
   elseif path:find('Map_Frontline_Logic',1,true) or path:find('Map_Payload_Logic',1,true) then id='FrontLine' end
  end
  if not id then return end
  local key=sectorKey(id)
  if key:match('^t[12]base$') then key=key..'1' end
  local size=v.MinimapSize
  if size.X<=0 or size.Y<=0 then return end
  local x,y,w,h=v.Left/size.X,v.Top/size.Y,v.Width/size.X,v.Height/size.Y
  if x>=0 and y>=0 and x+w<=1.01 and y+h<=1.01 then
   local ok,label=pcall(function() return v.SectorName:GetText():ToString() end)
   local rect={x=x,y=y,w=w,h=h,label=ok and label or nil}
   map[key]=rect
   local other=alias[family(key)]
   if other and not map[other] then map[other]=rect end
  end
 end
 for _,v in ipairs(FindAllOf('W_MinimapSector_C') or {}) do pcall(readWidget,v) end
 return map
end

-- Keep the physical arrangement if the HUD is still loading or reuses rectangles.
-- Treat small offsets between aligned lanes as one row or column.
local function spatialLayout(list,sx,sy)
 local function axis(k,extent,sign)
  local sorted,groups,rank={},{},{}
  for i,q in ipairs(list) do sorted[i]=q end
  table.sort(sorted,function(a,b) return sign*a[k]<sign*b[k] end)
  for _,q in ipairs(sorted) do
   local last=groups[#groups]
   if not last or math.abs(last[k]-q[k])>=math.min(last[extent],q[extent]) then
    groups[#groups+1]=q
   end
   rank[q]=#groups
  end
  return rank,#groups
 end
 local col,nx=axis('x','w',sx)
 local row,ny=axis('y','h',sy)
 local rects,seen,total={},{},{}
 for _,q in ipairs(list) do
  local cell=(row[q]-1)*nx+col[q]
  total[cell]=(total[cell] or 0)+1
 end
 for _,q in ipairs(list) do
  local cell=(row[q]-1)*nx+col[q]
  local j=seen[cell] or 0
  seen[cell]=j+1
  rects[q]={x=(col[q]-1+j/total[cell])/nx+.006,y=(row[q]-1)/ny+.006,
            w=1/nx/total[cell]-.012,h=1/ny-.012}
 end
 return rects
end

local function chartAxes(sectors,layout,home)
 local sx=home==2 and 1 or -1
 local sy=sx
 if not layout then return sx,sy end
 local bestX,bestY=0,0
 for i,a in ipairs(sectors) do
  local p=layout[sectorKey(a.name)]
  if p then
   for j=i+1,#sectors do
    local b=sectors[j]
    local q=layout[sectorKey(b.name)]
    if q then
     local dx=(p.x+p.w/2-q.x-q.w/2)*(a.x-b.x)
     local dy=(p.y+p.h/2-q.y-q.h/2)*(a.y-b.y)
     if math.abs(dx)>bestX then bestX=math.abs(dx);sx=dx>0 and 1 or -1 end
     if math.abs(dy)>bestY then bestY=math.abs(dy);sy=dy>0 and 1 or -1 end
    end
   end
  end
 end
 return sx,sy
end

local function chartSymbol(kind,x,y,c)
 if kind=='mine' then
  box(x-6,y-2,12,4,c)
 elseif kind=='station' then
  box(x-6,y-2,12,4,c);box(x-2,y-6,4,12,c)
 elseif kind=='base' then
  box(x-7,y-7,14,14,c);box(x-4,y-4,8,8,field)
 elseif kind=='jump' then
  box(x-6,y-5,3,10,c);box(x+3,y-5,3,10,c)
 elseif kind=='frigate' then
  box(x-2,y-3,4,6,c)
 end
end

-- Each click resolves against the projected positions visible on this frame.
-- Repeated clicks cycle through nearby ships, including exact overlaps.
local function pickShip(hits,q,x,y)
 local near={}
 for _,hit in ipairs(hits) do
  local d=(x-hit.x)^2+(y-hit.y)^2
  if d<=18^2 then near[#near+1]={a=hit.a,d=d} end
 end
 if #near==0 then return false end
 table.sort(near,function(a,b)
  if a.d==b.d then return a.a.id<b.a.id end
  return a.d<b.d
 end)
 local i,last=1,ui.lastPick
 if last and last.i==q.i and last.id==ui.id and (last.x-x)^2+(last.y-y)^2<=64 then
  for j,v in ipairs(near) do if v.a.id==ui.id then i=j%#near+1;break end end
 end
 local a=near[i].a
 selectShip(a)
 ui.lastPick={x=x,y=y,i=q.i,id=a.id}
 if #near>1 then ui.notice='NEARBY  '..i..' / '..#near..'    CLICK AGAIN TO CYCLE'
 else ui.notice='SELECTED  /  '..short(a.name,22) end
 return true
end

local function drawMap(s,selected)
 local l,t,w,h=640,227,1006,660
 box(l,t,w,h,panel)
 local home=ui.pc.PlayerState.Team
 local signature={}
 for i,q in ipairs(s.sectors) do signature[i]=table.concat({q.i,q.name,q.x,q.y,q.z,q.w,q.h,q.d},':') end
 local shape=table.concat(signature,'|')
 if ui.chartRun~=s.token or ui.chartMode~=s.mode or ui.chartHome~=home or ui.chartShape~=shape then
  ui.chartShape=shape
  ui.chartRun,ui.chartMode,ui.chartHome=s.token,s.mode,home
  ui.focus=nil;ui.point=nil;ui.pan=nil;ui.lastPick=nil;ui.center=false;ui.zoom=1
  ui.layout=nil
 end
 local count={0,0}
 for _,a in ipairs(s.players) do
  if count[a.team] then count[a.team]=count[a.team]+1 end
 end
 local list={}
 local focus
 for _,q in ipairs(s.sectors) do
  if playable(q) then
   list[#list+1]=q
   if q.i==ui.focus then focus=q end
  end
 end
 if not ui.layout or ui.tick%40==0 then
  local ok,data=pcall(nativeLayout,list)
  ui.layout=ok and data or {}
 end
 local sx,sy=chartAxes(list,ui.layout,home)
 if focus then list={focus}
 elseif ui.focus then
  ui.focus=nil;ui.point=nil;ui.zoom=1;ui.center=false
 end
 if not focus or ui.center or ui.zoom==1 then ui.pan=nil end
 local native=ui.layout and not focus
 local placed={}
 for _,q in ipairs(list) do
  if native then
   local rect=ui.layout[sectorKey(q.name)]
   if not rect then native=false;break end
   -- Some minimaps reuse a hidden rectangle for several destinations.
   for _,other in ipairs(placed) do
    local dx=math.min(rect.x+rect.w,other.x+other.w)-math.max(rect.x,other.x)
    local dy=math.min(rect.y+rect.h,other.y+other.h)-math.max(rect.y,other.y)
    if dx>.005 and dy>.005 then native=false;break end
   end
   placed[#placed+1]=rect
  end
 end
 local fallback=not native and spatialLayout(list,sx,sy)
 local left,right=l+14,l+w-143
 for i,x in ipairs({left,right}) do
  text(x,t+8,'TEAM  0'..i,teamColor[i],.57)
  text(x,t+43,count[i]..' SHIPS',white,.51)
  box(x,t+84,120,2,teamColor[i])
 end
 local layers={
  base=ui.bases~=false,station=ui.bases~=false,mine=ui.mines~=false,
  jump=ui.jump,frigate=ui.frigates~=false
 }
 text(left,t+116,'LAYERS',muted,.52)
 for i,k in ipairs({'bases','mines','frigates'}) do
  btn(left,t+151+(i-1)*50,126,k:upper(),function(_,_,rightClick)
   if not rightClick then ui[k]=ui[k]==false end
  end,ui[k]~=false)
 end
 text(right,t+116,'KEY',muted,.52)
 for i,kind in ipairs({'base','station','mine','jump','frigate'}) do
  local y=t+164+(i-1)*36
  local c=layers[kind] and gold or edge
  chartSymbol(kind,right+8,y,c)
  text(right+26,y-11,kind:upper(),layers[kind] and white or muted,.44)
 end
 text(left,t+h-44,focus and 'FOCUS' or (native and 'LIVE' or 'MAP'),gold,.54)
 text(right,t+h-44,'x'..ui.zoom..'.0',muted,.55)
 if #list==0 then text(l+360,t+h/2,'AWAITING SECTORS',muted,.63) end
 for i,q in ipairs(list) do
  local name=sectorKey(q.name)
  local rect=native and ui.layout[name] or fallback[q]
  local x,y=l+(w-h)/2+rect.x*h,t+rect.y*h
  local sw,sh=rect.w*h,rect.h*h
  local team=tonumber(name:match('^t([12])') or '')
  local c=teamColor[team] or edge
  local layout=ui.layout and ui.layout[name]
  local label=layout and layout.label
  if not label or label=='' then label=name:match('^t[12]$') or name:gsub('%d+$','') end
  if name:match('^t[12]base') and label==name:gsub('%d+$','') then label='T'..team..' BASE' end
  if name=='unknown' then label='CHARON' end
  local cx,cy=q.x,q.y
  local factor=math.min(sw/(2*q.w),sh/(2*q.h))*ui.zoom
  local mx,my=x+sw/2,y+sh/2
  if focus then
   local limX=math.max(0,q.w-sw/(2*factor))
   local limY=math.max(0,q.h-sh/(2*factor))
   local function clamp(v,mid,r) return math.max(mid-r,math.min(mid+r,v)) end
   local target=(ui.center and selected and contains(q,selected)) and selected or ui.pan
   if target then cx=clamp(target.x,q.x,limX);cy=clamp(target.y,q.y,limY) end
   text(left,t+351,'PAN',muted,.52)
   for _,b in ipairs({{1,0,'^'},{0,1,'<'},{1,1,'o'},{2,1,'>'},{1,2,'v'}}) do
    local dx,dy=b[1]-1,b[2]-1
    btn(left+43*b[1],t+389+46*b[2],39,b[3],function(_,_,rightClick)
     if rightClick then return end
     ui.center=false
     if dx==0 and dy==0 then ui.pan=nil;return end
     if ui.zoom==1 then zoom(1) end
     ui.pan={x=cx+sx*dx*sw/(4*factor),y=cy+sy*dy*sh/(4*factor)}
    end)
   end
   text(right,t+351,'CENTER',muted,.52)
   text(right,t+386,'X '..math.floor(cx),white,.46)
   text(right,t+418,'Y '..math.floor(cy),white,.46)
  end
  local function project(a)
   local px=mx+sx*(a.x-cx)*factor
   local py=my+sy*(a.y-cy)*factor
   if px>=x and py>=y and px<x+sw and py<y+sh then return px,py end
  end
  box(x,y,sw,sh,field)
  local ox,oy=mx+sx*(q.x-cx)*factor,my+sy*(q.y-cy)*factor
  if ox>x and ox<x+sw then box(ox,y,1,sh,grid) end
  if oy>y and oy<y+sh then box(x,oy,sw,1,grid) end
  box(x,y,sw,1,c);box(x,y+sh-1,sw,1,c)
  box(x,y,1,sh,edge);box(x+sw-1,y,1,sh,edge)
  box(x,y,15,3,c);box(x+sw-15,y+sh-3,15,3,c)
  text(x+6,y+3,label:upper(),teamColor[team] or white,math.min(.52,(sw-12)/(#label*22)))
  for _,p in ipairs(s.pois or {}) do
   if layers[p.kind] and contains(q,p) then
    local px,py=project(p)
    if px then chartSymbol(p.kind,px,py,teamColor[p.team] or muted) end
   end
  end
  local hits={}
  local function highlight(px,py)
   box(px-10,py-10,20,2,amber);box(px-10,py+8,20,2,amber)
   box(px-10,py-10,2,20,amber);box(px+8,py-10,2,20,amber)
  end
  local chosen
  for _,a in ipairs(s.players) do
   if ui.show[a.team] and contains(q,a) then
    local px,py=project(a)
    if px then
     local hit={x=px,y=py,a=a}
     hits[#hits+1]=hit
     if a==selected then chosen=hit end
     box(px-5,py-5,10,10,teamColor[a.team])
    end
   end
  end
  if chosen then
   box(chosen.x-5,chosen.y-5,10,10,teamColor[chosen.a.team])
   highlight(chosen.x,chosen.y)
  end
  if ui.point and ui.point.i==q.i then
   local px,py=project(ui.point)
   if px then highlight(px,py);box(px-2,py-2,4,4,amber) end
  end
  region(x,y,sw,sh,function(px,py,rightClick)
   if not rightClick then
    if pickShip(hits,q,px,py) then return end
    ui.focus=not focus and q.i or nil
    ui.zoom=1;ui.center=false;ui.pan=nil;ui.point=nil;ui.lastPick=nil
    return
   end
   if pickShip(hits,q,px,py) then ui.tab=1;ui.repeating=nil;return end
   if not selected then return end
   local dx=math.floor(cx+sx*(px-mx)/factor+.5)
   local dy=math.floor(cy+sy*(py-my)/factor+.5)
   if math.abs(dx-q.x)>=q.w-700 or math.abs(dy-q.y)>=q.h-700 then
    ui.point=nil;ui.notice='OUTSIDE SECTOR';return
   end
   ui.point={i=q.i,x=dx,y=dy}
   ui.notice='CONFIRM MOVE  /  '..q.name..'  '..dx..'  '..dy
  end)
 end
end


local attributes={'DAMAGE','CAPTURE RATE','ENERGY REGEN','FORWARD SPEED','REVERSE SPEED','STRAFE SPEED','VERTICAL SPEED','TURN SPEED','PRIMARY RATE','SECONDARY RATE','SYSTEM 1','SYSTEM 2','SYSTEM 3','SYSTEM 4','SYSTEM 5','SYSTEM 6','SYSTEM 7','SYSTEM 8','SYSTEM 9'}
local function confirmed(x,y,w,name,key,action)
 btn(x,y,w,ui.confirm==key and 'CONFIRM' or name,function()
  if ui.confirm==key then ui.confirm=nil;action() else ui.confirm=key end
 end,ui.confirm==key)
end
-- Fixed point values use integer wire units. A repaint never writes to the editor.
local function formatted(value,scale)
 if scale==1 then return tostring(value) end
 return (string.format(scale==10 and '%.1f' or '%.2f',value/scale):gsub('0+$',''):gsub('%.$',''))
end
local function finishEdit(cancel)
 local e=ui.edit
 if not e then return true end
 if not cancel and not e.all then
  local value=tonumber(e.input)
  value=value and math.floor(value*e.scale+.5)
  if not value or value<e.low or value>e.high then
   e.error=true;ui.redraw=true;return false
  end
  e.commit(value)
 end
 ui.edit=nil;ui.redraw=true
 return true
end
local function typeNumber(key)
 local e=ui.edit
 if not e then return end
 if key=='ESCAPE' then finishEdit(true);return end
 if key=='RETURN' then finishEdit(false);return end
 local input=e.all and '' or e.input
 if key=='BACKSPACE' then input=input:sub(1,-2)
 elseif key=='DEL' then input=''
 elseif key=='.' then
  if e.scale==1 or input:find('%.') then return end
  input=(input=='' and '0' or input)..'.'
 elseif key:match('^%d$') then
  local fraction=input:match('%.(%d*)$')
  if #input>=9 or (fraction and #fraction>=(e.scale==10 and 1 or 2)) then return end
  input=input..key
 else return end
 e.input=input;e.all=false;e.error=false;ui.redraw=true
end
local function beginNumber(key,value,low,high,scale,commit)
 if not value or (ui.edit and ui.edit.key==key) then return end
 ui.confirm=nil;ui.edit={key=key,input=formatted(value,scale),all=true,low=low,high=high,scale=scale,commit=commit}
end
local function numberField(x,y,w,title,key,value,low,high,scale,commit,suffix)
 -- Rebind a draft to the current field, never to an old widget callback.
 local draft=ui.resumeEdit
 if draft and draft.key==key then
  beginNumber(key,value,low,high,scale,commit)
  if ui.edit then ui.edit.input=draft.input;ui.edit.all=draft.all;ui.edit.error=draft.error end
  ui.resumeEdit=nil
 end
 local e=ui.edit and ui.edit.key==key and ui.edit
 local label=e and (e.input..(e.all and '' or '|')) or formatted(value,scale)
 local caption=title..label..(suffix or '')
 box(x,y,w,42,e and button or field)
 box(x,y+40,w,2,e and (e.error and amber or gold) or edge)
 text(x+8,y+7,caption,e and (e.error and amber or gold) or white,math.min(.55,(w-12)/math.max(1,#caption*23)))
 region(x,y,w,42,function()
  beginNumber(key,value,low,high,scale,commit)
 end)
 ui.regions[#ui.regions].input=key
end
local function stepper(x,y,w,title,key,low,high,scale)
 btn(x,y,52,'-',function() ui[key]=math.max(low,ui[key]-1);ui.confirm=nil end)
 numberField(x+56,y,w-112,title,key,ui[key],low,high,scale or 1,function(value) ui[key]=value end)
 btn(x+w-52,y,52,'+',function() ui[key]=math.min(high,ui[key]+1);ui.confirm=nil end)
end
local function hullIndex(a)
 for i,name in ipairs(catalog) do if name==a.ship then return i end end
end
local function chooseHull(x,y,key)
 key=key or 'index'
 local function step(d) ui[key]=(ui[key]+d)%(#catalog+1);ui.confirm=nil end
 btn(x,y,52,'<',function() step(-1) end)
 text(x+65,y+7,catalog[ui[key]] or 'CURRENT HULL',white,.54)
 btn(x+277,y,52,'>',function() step(1) end)
end
local function encoded()
 local values={}
 for n=0,#attributes do values[#values+1]=ui.build[n] or 0 end
 return 'V4,'..table.concat(values,',')
end
-- Two alternating generations keep the previous save intact on a short write.
local function profileFile(loading)
 local slot=ui.slot
 if not slot or slot%1~=0 or slot<1 or slot>4 then return end
 local prefix='FleetStats-'..slot
 local function parse(name)
  local raw=read(name,256)
  if not raw then return end
  local version,body=raw:match('^(%d+):(V4,[%d,]+):END$')
  if not version or #version>10 then return end
  local data,i={},0
  for word in (body:sub(4)..','):gmatch('([^,]*),') do
   local v=tonumber(word)
   if not v or i>#attributes or #word>(i==0 and 8 or 7) then return end
   if v~=0 then
    if v<(i==0 and 1000 or 100) or v>(i==0 and 10000000 or 1000000) then return end
    data[i]=v
   end
   i=i+1
  end
  if i==#attributes+1 and next(data) then return {seq=tonumber(version),data=data,body=body} end
 end
 local first,second=prefix..'-a.txt',prefix..'-b.txt'
 local a,b=parse(first),parse(second)
 local newest=a and (not b or a.seq>=b.seq) and a or b
 if loading then
  if not newest then ui.notice='NO VALID SAVE IN SLOT '..slot;return end
  if next(ui.build) and newest.body~=encoded() and ui.confirm~='load' then
   ui.confirm='load';ui.notice='CONFIRM REPLACING CURRENT VALUES';return
  end
  ui.confirm=nil;ui.build=newest.data;ui.profiles[slot]=ui.build
  ui.notice='PROFILE '..slot..' LOADED  /  NOT APPLIED'
 else
  ui.confirm=nil
  if not next(ui.build) then ui.notice='EDIT A VALUE BEFORE SAVING';return end
  local target=newest==a and second or first
  local body=encoded()
  local generation=(newest and newest.seq or 0)+1
  local ok=write(target,generation..':'..body..':END') and parse(target)
  ui.notice=ok and ok.seq==generation and ok.body==body and 'PROFILE '..slot..' SAVED ON THIS PC' or 'SAVE FAILED'
 end
end

local function waveShip(a)
 local mode=ui.s.mode:lower()
 return a.bot and a.team==2 and (mode:find('horde') or mode:find('laststand') or mode:find('finalstand'))
end
local function controls(x,a)
 btn(x+16,311,158,'HEAL',function() send('heal',a.id) end)
 btn(x+181,311,173,waveShip(a) and 'GOD 15s' or 'GOD ON',function() send('protect',a.id) end)
 btn(x+361,311,185,'GOD OFF',function() send('release',a.id) end)
 confirmed(x+16,361,158,'KILL','kill'..a.id,function() send('kill',a.id) end)
 confirmed(x+181,361,173,'RESTORE','restore',function() send('restore',a.id) end)
 if waveShip(a) then
  text(x+21,420,'LAST STAND   /   WAVE ENEMY',amber,.60)
  text(x+21,463,'KILL counts as a death for this wave.',muted,.55)
  return
 end
 btn(x+361,361,185,'CLONE',function()
  local hull=hullIndex(a)
  if not hull then ui.notice='UNKNOWN HULL';return end
  if a.bot and a.level<1 then ui.notice='UNKNOWN LEVEL  /  APPLY AI FIRST';return end
  ui.spawnHull=hull;ui.side=a.team;ui.spawnLevel=a.bot and a.level or 5;ui.qty=1
  ui.spawnGod=false;ui.tab=6;ui.spawnPage=1;ui.confirm=nil
 end)
 chooseHull(x+16,411)
 confirmed(x+354,411,192,ui.index>0 and 'REFIT' or 'RESPAWN','change',function()
  send(ui.index>0 and 'refit' or 'respawn',a.id,ui.index)
 end)
 confirmed(x+16,461,180,'TO TEAM '..(3-a.team),'transfer',function() send('transfer',a.id,3-a.team) end)
 if a.bot then confirmed(x+203,461,168,'REMOVE AI','remove',function() send('remove',a.id) end) end
 btn(x+378,461,168,'ESCORTS',function() ui.tab=6;ui.spawnPage=2;ui.confirm=nil end)
end
local function stats(x,a)
 local n=ui.stat
 local key='stat'..n
 local scale=n==0 and 1 or 100
 local low,high=n==0 and 1000 or 100,n==0 and 10000000 or 1000000
 local value=n==0 and a.mx or a.live[n]
 local suffix=n==0 and ' HP' or '%'
 local build=ui.build
 local function current() return build[n] or value end
 local function set(v) build[n]=v end
 local function adjust(d)
  if current() then set(math.max(low,math.min(high,current()+d*500))) end
 end
 local function apply(reset)
  if reset then build[n]=nil end
  if n==0 then send(reset and 'reset' or 'hp',a.id,reset and 0 or current())
  elseif reset or (value and current()) then send('stat',a.id,n,reset and 0 or current(),4)
  else ui.notice='NO LIVE READING' end
 end
 local function choose(d)
  ui.stat=(ui.stat+d)%(#attributes+1);ui.confirm=nil
 end
local live=value and formatted(value,scale)..suffix or 'N/A'
 local armed=ui.s.respawn and ui.s.respawn[a.id]
 local draft=next(build)~=nil
 local available=not waveShip(a) and ui.s.right=='control'
 local function saveRespawn()
  if not next(build) then ui.notice='EDIT A STAT FIRST';return end
  send('repeatstats',a.id,1,0,0,encoded())
 end
 local function pickProfile(slot)
  ui.confirm=nil
  ui.slot=slot
  ui.build=ui.profiles[slot] or {}
  ui.profiles[slot]=ui.build
 end
 ui.profiles[ui.slot]=build
 text(x+18,270,'LIVE   '..live,gold,.59)
 text(x+282,270,ui.edit and 'EDITING' or build[n] and 'PROFILE VALUE' or 'CLICK TO EDIT',muted,.54)
 btn(x+16,310,48,'<',function() choose(-1) end)
 btn(x+69,310,201,attributes[n] or 'MAX HEALTH',function() ui.list=true end,true)
 btn(x+275,310,48,'>',function() choose(1) end)
 if current() or (ui.edit and ui.edit.key==key) then
  numberField(x+330,310,146,'',key,current(),low,high,scale,set,suffix)
 else text(x+335,317,'N/A',muted,.55) end
 btn(x+481,310,34,'-',function() adjust(-1) end)
 btn(x+520,310,34,'+',function() adjust(1) end)
 btn(x+16,360,127,'APPLY',function() apply(false) end,true)
 btn(x+149,360,115,'RESET',function() apply(true) end)
 btn(x+270,360,284,ui.list and 'SHOW MAP' or 'STATS & PROFILES',function() ui.list=not ui.list end)
 box(x+16,414,538,90,field)
 box(x+16,414,5,90,armed and amber or outline)
 text(x+31,422,'ON RESPAWN',white,.66)
 text(x+213,422,armed and 'ON' or 'OFF',armed and gold or muted,.66)
 if available then
  if armed then
   btn(x+286,416,146,'UPDATE',saveRespawn,true)
   btn(x+438,416,116,'TURN OFF',function() send('repeatstats',a.id,0) end)
  else btn(x+302,416,252,'USE PROFILE '..ui.slot,saveRespawn) end
 end
 local hint=not available and 'Unavailable for this ship or role' or
   armed and 'Same hull   /   Update after edits' or
   draft and 'Repeat this profile after each death' or 'Edit a value first, then use profile'
 text(x+31,466,hint,muted,.56)
 if not ui.list then return end
 box(640,164,1005,722,black)
 box(640,164,1005,65,panel)
 box(640,229,1005,1,edge)
 text(666,176,'SHIP STATS',white,.76)
 text(926,184,'Select a row to edit',muted,.59)
 text(1365,184,'PROFILE '..ui.slot..' / 4',amber,.60)
 for col=0,1 do
  local c=658+col*490
  text(c+12,235,col==0 and 'HULL & FLIGHT' or 'WEAPONS & SYSTEMS',amber,.53)
  text(c+248,235,'LIVE',muted,.53)
  text(c+358,235,'PROFILE',amber,.53)
 end
 for i=0,#attributes do
  local c=658+math.floor(i/10)*490
  local y=272+i%10*46
  local v=i==0 and a.mx or a.live[i]
  local unit=i==0 and '' or '%'
  local factor=i==0 and 1 or 100
  local function display(num) return num and formatted(num,factor)..unit or '-' end
  box(c,y,480,45,i==n and button or i%2==0 and black or panel)
  box(c,y+45,480,1,grid)
  if i==n then box(c,y,4,42,gold) end
  text(c+12,y+8,attributes[i] or 'MAX HEALTH',i==n and gold or white,.58)
  text(c+248,y+8,display(v),white,.57)
  text(c+358,y+8,display(build[i]),build[i] and gold or muted,.57)
  region(c,y,480,42,function()
   ui.stat=i;ui.confirm=nil
   if build[i] or v then beginNumber('stat'..i,build[i] or v,i==0 and 1000 or 100,i==0 and 10000000 or 1000000,factor,function(num) build[i]=num end) end
  end)
 end
 box(658,751,970,2,edge)
 text(665,768,'PROFILE',white,.64)
 for slot=1,4 do
  btn(810+(slot-1)*80,762,74,tostring(slot),function() pickProfile(slot) end,ui.slot==slot)
 end
 local count=0
 for i=0,#attributes do if build[i] then count=count+1 end end
 text(1144,772,count==0 and 'Empty' or count..(count==1 and ' value' or ' values'),muted,.55)
 btn(1320,762,144,'SAVE',function() profileFile(false) end)
 btn(1474,762,151,ui.confirm=='load' and 'CONFIRM' or 'LOAD',function() profileFile(true) end,ui.confirm=='load')
 btn(661,815,328,'APPLY PROFILE NOW',function() send('preset',a.id,0,0,0,encoded()) end,true)
 btn(999,815,337,ui.useBuild and 'NEW BOTS   /   ON' or 'NEW BOTS   /   OFF',function() ui.useBuild=not ui.useBuild end,ui.useBuild)
 confirmed(1346,815,279,'RESET ALL','resetall',function()
  ui.build={};ui.profiles[ui.slot]=ui.build;send('resetall',a.id)
 end)
end
local effectNames={'SLOW','BOOST','PLASMA','DAMAGE'}
local effectKeys={'slow','boost','plasma','damage'}
-- The release build inserts audited metadata. Only numeric allowlisted effects leave the client.
local definitions={
{2,"Ally Boost","BP_SYS_ABLTY_AGILITY_BOOST_PULSE_ALLIED_Sentinel","Speed up allied ships","","10s","StatusEffectWarhead_182","EStatusEffectCategory::MovementBuff, EStatusEffectCategory::Buff, EStatusEffectCategory::Boost","Content/Blueprints/Systems/Subsystems/BP_SYS_ABLTY_AGILITY_BOOST_PULSE_ALLIED_Sentinel.uasset"},
{3,"Plasma","BP_SYS_ABLTY_PlasmaShield","","Plasma","0.25s","StatusEffectWarhead2E647684843375006C83A3A9010D23920","EStatusEffectCategory::DamageOverTime, EStatusEffectCategory::Debuff","Content/Blueprints/Systems/Subsystems/BP_SYS_ABLTY_PlasmaShield.uasset"},
{1,"Slow","SlowAbility_Disruptor","Ships flight model slowed","Electricity","10s","StatusEffectWarhead_2","EStatusEffectCategory::MovementImpairing, EStatusEffectCategory::DebuffAssist","Content/Blueprints/Systems/Subsystems/SlowAbility_Disruptor.uasset"},
{0,"(╯°□°）╯︵ ┻━%","BP_AOE_WhizbangShortAllyBuff","","","2s","SecretStatusEffectWarhead_GEN_VARIABLE","","Content/Blueprints/Sectors/BP_AOE_WhizbangShortAllyBuff.uasset"},
{0,"(╯°□°）╯︵ ┻━┻","BP_AOE_BonusDamage_FTUE","","","2s","SecretStatusEffectWarhead_GEN_VARIABLE","","Content/Blueprints/Sectors/BP_AOE_BonusDamage_FTUE.uasset"},
{0,"(╯°□°）╯︵ ┻━┻","BP_AOE_BonusDamage_PvETutorial","","","","SecretStatusEffectWarhead_GEN_VARIABLE","","Content/Blueprints/Systems/AoE/BP_AOE_BonusDamage_PvETutorial.uasset"},
{0,"(╯°□°）╯︵ ┻━┻","BP_AOE_HalloweenBot","","","2s","SecretStatusEffectWarhead_GEN_VARIABLE","","Content/Blueprints/Sectors/BP_AOE_HalloweenBot.uasset"},
{0,"(╯°□°）╯︵ ┻━┻ II","BP_AOE_XmasBotG2","","","2s","SecretStatusEffectWarhead_GEN_VARIABLE","","Content/Blueprints/Sectors/BP_AOE_XmasBotG2.uasset"},
{0,"(╯°□°）╯︵ ┻━┻ III","BP_AOE_XmasBotG3","","","2s","SecretStatusEffectWarhead_GEN_VARIABLE","","Content/Blueprints/Sectors/BP_AOE_XmasBotG3.uasset"},
{0,"(╯°□°）╯︵ ┻━┻ IV","BP_AOE_XmasBotG4","","","2s","SecretStatusEffectWarhead_GEN_VARIABLE","","Content/Blueprints/Sectors/BP_AOE_XmasBotG4.uasset"},
{0,"Abilities Disabled","BP_SYS_ABLTY_DISABLE_INFILTRATOR","Deactivates the target abilities during a specific amount of time","","8s","StatusEffectWarhead_178","EStatusEffectCategory::Stun, EStatusEffectCategory::DebuffAssist","Content/Blueprints/Systems/Subsystems/BP_SYS_ABLTY_DISABLE_INFILTRATOR.uasset"},
{0,"Abilities Disabled","BP_SYS_ABLTY_PRJ_ABILITYSHUTDOWN_FLAGSHIP","Deactivates the target abilities during a specific amount of time","","5s","StatusEffectWarhead_0","EStatusEffectCategory::DisableAbility, EStatusEffectCategory::DebuffAssist, EStatusEffectCategory::Debuff","Content/Blueprints/Systems/Subsystems/BP_SYS_ABLTY_PRJ_ABILITYSHUTDOWN_FLAGSHIP.uasset"},
{0,"Abilities Disabled","BP_SYS_ABLTY_PRJ_STUNDISABLEABILITIES","Deactivates the target abilities during a specific amount of time","","10s","StatusEffectWarhead_0","EStatusEffectCategory::DisableAbility, EStatusEffectCategory::DebuffAssist, EStatusEffectCategory::Debuff","Content/Blueprints/Systems/Subsystems/BP_SYS_ABLTY_PRJ_STUNDISABLEABILITIES.uasset"},
{0,"Abilities Suppressed","BP_SYS_ABLTY_AOE_AbilityShutdown_Brawler","Suppresses use of abilities","Electricity","8s","StatusEffectWarhead_2","EStatusEffectCategory::DisableAbility, EStatusEffectCategory::MovementImpairing","Content/Blueprints/Systems/Subsystems/BP_SYS_ABLTY_AOE_AbilityShutdown_Brawler.uasset"},
{0,"Abilities Suppressed","BP_SYS_ABLTY_AOE_HeavyBlinkSuppression","Suppresses use of abilities","Electricity","4s","StatusEffectWarhead_2","EStatusEffectCategory::DisableAbility, EStatusEffectCategory::MovementImpairing","Content/Blueprints/Systems/Subsystems/BP_SYS_ABLTY_AOE_HeavyBlinkSuppression.uasset"},
{0,"Absorb","BP_SYS_ABLTY_HITSCAN_LEECHBEAM_Persecutor_01","","","0.2s","StatusEffectWarhead4C0C13CD4E01BDE0D39C47A152F4CDA9","EStatusEffectCategory::Debuff, EStatusEffectCategory::DamageOverTime","Content/Blueprints/Systems/Subsystems/BP_SYS_ABLTY_HITSCAN_LEECHBEAM_Persecutor_01.uasset"},
{0,"Accelerated Cloak","BP_ABLTY_ACCELERATED_CLOAK","Cloak speed boost","","","StatusEffectWarhead_0","","Content/Blueprints/Systems/Subsystems/BP_ABLTY_ACCELERATED_CLOAK.uasset"},
{0,"AGILITY BOOST","BP_SYS_ABLTY_PROJSHIELD_REAPER_AGILITY_01","","","4s","StatusEffectWarhead_0","","Content/Blueprints/Systems/Subsystems/BP_SYS_ABLTY_PROJSHIELD_REAPER_AGILITY_01.uasset"},
{0,"Ally Boost","BP_SYS_ABLTY_AGILITY_BOOST_PULSE_Sentinel","Speed up allied ships","","10s","StatusEffectWarhead_182","EStatusEffectCategory::MovementBuff, EStatusEffectCategory::Buff, EStatusEffectCategory::Boost","Content/Blueprints/Systems/Subsystems/BP_SYS_ABLTY_AGILITY_BOOST_PULSE_Sentinel.uasset"},
{0,"Ally Boost","BP_SYS_ABLTY_AGILITY_BOOST_PULSE_THREAT_Sentinel","Speed up allied ships","","10s","StatusEffectWarhead_182","EStatusEffectCategory::MovementBuff, EStatusEffectCategory::Buff, EStatusEffectCategory::Boost","Content/Blueprints/Systems/Subsystems/BP_SYS_ABLTY_AGILITY_BOOST_PULSE_THREAT_Sentinel.uasset"},
{0,"Ally Tugboated","BP_SYS_LNCHBAY_TUGBOAT_DRONES_Superlifter","","","3s","StatusEffectWarhead - ALLIED_GEN_VARIABLE","EStatusEffectCategory::MovementBuff, EStatusEffectCategory::BuffAssist","Content/Blueprints/Systems/Subsystems/BP_SYS_LNCHBAY_TUGBOAT_DRONES_Superlifter.uasset"},
{0,"Ambush","BP_SYS_WEAP_AMBUSH_GHOST","","","5s","StatusEffectWarhead_0","EStatusEffectCategory::Buff","Content/Blueprints/Systems/Subsystems/BP_SYS_WEAP_AMBUSH_GHOST.uasset"},
{0,"Ambush","TestHitscanAmbush","Target will have damage received increased","","8s","StatusEffectWarhead_0","EStatusEffectCategory::Stun","Content/Blueprints/Systems/Subsystems/TestHitscanAmbush.uasset"},
{0,"Ambush","TestSelfWarheadSubsystem","Target will have damage received increased","","","StatusEffectWarhead_GEN_VARIABLE","EStatusEffectCategory::Stun","Content/Blueprints/Systems/Subsystems/TestSelfWarheadSubsystem.uasset"},
{0,"Ambush Buff","Weapon_SelfAmbushBuff","Target will have damage received increased","","","StatusEffectWarhead_GEN_VARIABLE","EStatusEffectCategory::Stun","Content/Blueprints/Systems/Subsystems/Weapon_SelfAmbushBuff.uasset"},
{0,"Anchored","BP_SYS_WEAP_PRJ_LR_Basilisk_Graviton_Anchor","Slows target ship","","4.7s","StatusEffectWarheadFC50E9744CF9345F3853CDA922827A6E","EStatusEffectCategory::DebuffAssist, EStatusEffectCategory::DisableAbility","Content/Blueprints/Systems/Subsystems/BP_SYS_WEAP_PRJ_LR_Basilisk_Graviton_Anchor.uasset"},
{0,"Area Disarm","BP_SYS_ABLTY_DISARM_INFILTRATOR_01","Deactivates the target weapons during a specific amount of time","","5s","StatusEffectWarhead_178","EStatusEffectCategory::Stun, EStatusEffectCategory::DebuffAssist","Content/Blueprints/Systems/Subsystems/BP_SYS_ABLTY_DISARM_INFILTRATOR_01.uasset"},
{0,"Armor Corrosion","BP_SYS_LNCHBAY_ARMORCORRODERDRONE_Furion","Mitigate Damage","Plasma","3s","Dummy Status (to show armour corrosion)_GEN_VARIABLE","EStatusEffectCategory::Debuff","Content/Blueprints/Systems/Subsystems/BP_SYS_LNCHBAY_ARMORCORRODERDRONE_Furion.uasset"},
{0,"Armor Corrosion","BP_SYS_LNCHBAY_ARMORCORRODERDRONE_WATCHMAN","Mitigate Damage","Plasma","3s","Dummy Status (to show armour corrosion)_GEN_VARIABLE","EStatusEffectCategory::Debuff","Content/Blueprints/Systems/Subsystems/BP_SYS_LNCHBAY_ARMORCORRODERDRONE_WATCHMAN.uasset"},
{0,"Auto Orientate","BP_SYS_WEAP_AutoOrientate_Overseer","","","1s","StatusEffectWarheadD14156EC4F93B0CBFBB3EDA665690F18","","Content/Blueprints/Systems/Subsystems/BP_SYS_WEAP_AutoOrientate_Overseer.uasset"},
{0,"Auto Orientate","BP_SYS_WEAP_AutoPilot_Pioneer","","","1s","StatusEffectWarheadD14156EC4F93B0CBFBB3EDA665690F18","","Content/Blueprints/Systems/Subsystems/BP_SYS_WEAP_AutoPilot_Pioneer.uasset"},
{0,"Auto Orientate","BP_SYS_WEAP_HITS_FluxBeam_Overseer","","","1s","StatusEffectWarhead1_GEN_VARIABLE","","Content/Blueprints/Systems/Subsystems/BP_SYS_WEAP_HITS_FluxBeam_Overseer.uasset"},
{0,"Awesome Buff","TestHitscanComplexBuff","Acceleration increased by 30%. Max Speed increased by 20%. Healing effects increased by 15%. All damage reduced by 10%.","","6s","StatusEffectWarhead_0","","Content/Blueprints/Systems/Subsystems/TestHitscanComplexBuff.uasset"},
{0,"Base Detect","BP_AOE_ForwardStation_CapZone_Detect","","","","StatusEffectWarhead_0","","Content/Blueprints/Maps/Conquest/Stations/ForwardStation/BP_AOE_ForwardStation_CapZone_Detect.uasset"},
{0,"Base Detect","BP_AOE_FrontLineBase_Detect","","","","StatusEffectWarhead_0","","Content/Blueprints/Maps/FrontLine/Stations/HomeBase/Hull/BP_AOE_FrontLineBase_Detect.uasset"},
{0,"Base Detect","BP_AOE_HomeBase_CapZoneDetect","","","","StatusEffectWarhead_0","","Content/Blueprints/Maps/Conquest/Stations/HomeBase/CapZone/BP_AOE_HomeBase_CapZoneDetect.uasset"},
{0,"Base Detect","BP_AOE_HomeBase_Detect","","","","StatusEffectWarhead_0","","Content/Blueprints/Maps/ResourceMode/Stations/HomeBase/Hull/BP_AOE_HomeBase_Detect.uasset"},
{0,"Base Detect","BP_AOE_MiningFacility_Detect","","","","StatusEffectWarhead_0","","Content/Blueprints/Maps/Conquest/Stations/MiningFacility/BP_AOE_MiningFacility_Detect.uasset"},
{0,"Base Detect","BP_BaseAreaEffectDetect","","","","StatusEffectWarhead_0","","Content/Blueprints/BP_BaseAreaEffectDetect.uasset"},
{0,"Base Disable","BP_SYS_ABLTY_BASEDISABLE_01","Deactivates the base systems for a specific amount of time","","15s","StatusEffectWarhead_0","","Content/Blueprints/Systems/Subsystems/BP_SYS_ABLTY_BASEDISABLE_01.uasset"},
{0,"Base Disable","BP_SYS_ABLTY_SHUTDOWN_01","Deactivates the base systems for a specific amount of time","","15s","StatusEffectWarhead_0","","Content/Blueprints/Systems/Subsystems/BP_SYS_ABLTY_SHUTDOWN_01.uasset"},
{0,"Base Heal","BP_AOE_HOmeBase_HealUpgrade","","","","StatusEffectWarhead_5","","Content/Blueprints/Maps/ResourceMode/Stations/HomeBase/Hull/BP_AOE_HOmeBase_HealUpgrade.uasset"},
{0,"Base Heal","BP_AOE_HomeBase_HealUpgrade_FTUE","","","","StatusEffectWarhead_5","","Content/Blueprints/Maps/ResourceMode/Stations/HomeBase/Hull/BP_AOE_HomeBase_HealUpgrade_FTUE.uasset"},
{0,"Beacon Spotted","BP_AOE_ForwardStation_Beacon","","","","StatusEffectWarhead_0","","Content/Blueprints/Maps/Conquest/Stations/ForwardStation/BP_AOE_ForwardStation_Beacon.uasset"},
{0,"BeaconSpotted","BP_FWD_STN_AOE_BEACON","","","","StatusEffectWarhead_0","","Content/Blueprints/Maps/ResourceMode/Stations/JumpStation/Beacon/BP_FWD_STN_AOE_BEACON.uasset"},
{0,"BeaconSpotted","BP_FwdStation_Beacon_AOE","","","","StatusEffectWarhead_0","","Content/Blueprints/Maps/Conquest/Stations/ForwardStation/BP_FwdStation_Beacon_AOE.uasset"},
{0,"BeamTravelling","BP_SYS_ABLTY_SOLARSAIL_Gladiator","","","1s","StatusEffectWarhead_0","EStatusEffectCategory::Boost, EStatusEffectCategory::Buff, EStatusEffectCategory::MovementBuff","Content/Blueprints/Systems/Subsystems/BP_SYS_ABLTY_SOLARSAIL_Gladiator.uasset"},
{0,"Boost","BP_SYS_ABLTY_BOOST","","","7s","StatusEffectWarhead_0","EStatusEffectCategory::MovementImpairing, EStatusEffectCategory::MovementBuff, EStatusEffectCategory::Boost","Content/Blueprints/Systems/Subsystems/BP_SYS_ABLTY_BOOST.uasset"},
{0,"Boost","BP_SYS_ABLTY_BOOST_Enforcer","","","6s","StatusEffectWarhead_0","EStatusEffectCategory::MovementBuff, EStatusEffectCategory::Boost","Content/Blueprints/Systems/Subsystems/BP_SYS_ABLTY_BOOST_Enforcer.uasset"},
{0,"Boost","BP_SYS_ABLTY_BOOST_Enforcer_02","","","5s","StatusEffectWarhead_0","EStatusEffectCategory::MovementBuff, EStatusEffectCategory::Boost","Content/Blueprints/Systems/Subsystems/BP_SYS_ABLTY_BOOST_Enforcer_02.uasset"},
{0,"Boost","BP_SYS_ABLTY_BOOST_Enforcer_02_Legendary","","","5s","StatusEffectWarhead_0","EStatusEffectCategory::MovementImpairing, EStatusEffectCategory::MovementBuff, EStatusEffectCategory::Boost","Content/Blueprints/Systems/Subsystems/BP_SYS_ABLTY_BOOST_Enforcer_02_Legendary.uasset"},
{0,"Boost","BP_SYS_ABLTY_BOOST_Enforcer_03","","","7s","StatusEffectWarhead_0","EStatusEffectCategory::MovementBuff, EStatusEffectCategory::Boost","Content/Blueprints/Systems/Subsystems/BP_SYS_ABLTY_BOOST_Enforcer_03.uasset"},
{0,"Boost","BP_SYS_ABLTY_BOOST_Enforcer_03_Legendary","","","7s","StatusEffectWarhead_0","EStatusEffectCategory::MovementImpairing, EStatusEffectCategory::MovementBuff, EStatusEffectCategory::Boost","Content/Blueprints/Systems/Subsystems/BP_SYS_ABLTY_BOOST_Enforcer_03_Legendary.uasset"},
{0,"Boost","BP_SYS_ABLTY_BOOST_Enforcer_Legendary","","","6s","StatusEffectWarhead_0","EStatusEffectCategory::MovementImpairing, EStatusEffectCategory::MovementBuff, EStatusEffectCategory::Boost","Content/Blueprints/Systems/Subsystems/BP_SYS_ABLTY_BOOST_Enforcer_Legendary.uasset"},
{0,"BOOST","BP_SYS_ABLTY_BOOST_Furion","","","6s","StatusEffectWarhead_0","EStatusEffectCategory::MovementImpairing, EStatusEffectCategory::MovementBuff, EStatusEffectCategory::Boost","Content/Blueprints/Systems/Subsystems/BP_SYS_ABLTY_BOOST_Furion.uasset"},
{0,"Boost","BP_SYS_ABLTY_BOOST_GYRO","","","4.5s","StatusEffectWarhead_0","EStatusEffectCategory::MovementImpairing, EStatusEffectCategory::MovementBuff, EStatusEffectCategory::Boost","Content/Blueprints/Systems/Subsystems/BP_SYS_ABLTY_BOOST_GYRO.uasset"},
{0,"BOOST","BP_SYS_ABLTY_BOOST_GYRO_Gladiator","","","5s","StatusEffectWarhead_0","EStatusEffectCategory::MovementImpairing, EStatusEffectCategory::MovementBuff, EStatusEffectCategory::Boost","Content/Blueprints/Systems/Subsystems/BP_SYS_ABLTY_BOOST_GYRO_Gladiator.uasset"},
{0,"BOOST","BP_SYS_ABLTY_BOOST_Guardian","","","5s","StatusEffectWarhead_0","EStatusEffectCategory::MovementImpairing, EStatusEffectCategory::MovementBuff, EStatusEffectCategory::Boost","Content/Blueprints/Systems/Subsystems/BP_SYS_ABLTY_BOOST_Guardian.uasset"},
{0,"BOOST","BP_SYS_ABLTY_BOOST_Punisher","","","6s","StatusEffectWarhead_0","EStatusEffectCategory::MovementImpairing, EStatusEffectCategory::MovementBuff, EStatusEffectCategory::Boost","Content/Blueprints/Systems/Subsystems/BP_SYS_ABLTY_BOOST_Punisher.uasset"},
{0,"Boost","BP_SYS_ABLTY_BOOST_SHORTER","","","3.5s","StatusEffectWarhead_0","EStatusEffectCategory::MovementImpairing, EStatusEffectCategory::MovementBuff, EStatusEffectCategory::Boost","Content/Blueprints/Systems/Subsystems/BP_SYS_ABLTY_BOOST_SHORTER.uasset"},
{0,"BOOST","BP_SYS_ABLTY_BOOST_Sentinel","","","5s","StatusEffectWarhead_0","EStatusEffectCategory::MovementBuff, EStatusEffectCategory::Buff","Content/Blueprints/Systems/Subsystems/BP_SYS_ABLTY_BOOST_Sentinel.uasset"},
{0,"BOOST","BP_SYS_ABLTY_BOOST_Sniper","","","4s","StatusEffectWarhead_0","EStatusEffectCategory::Boost","Content/Blueprints/Systems/Subsystems/BP_SYS_ABLTY_BOOST_Sniper.uasset"},
{0,"Boost","BP_SYS_ABLTY_MAGBOOST_Furion","","","2s","StatusEffectWarhead_0","EStatusEffectCategory::MovementBuff, EStatusEffectCategory::Boost","Content/Blueprints/Systems/Subsystems/BP_SYS_ABLTY_MAGBOOST_Furion.uasset"},
{0,"Boost","BP_SYS_ABLTY_MAGBOOST_Overseer","","","2s","StatusEffectWarhead_0","EStatusEffectCategory::MovementBuff, EStatusEffectCategory::Boost","Content/Blueprints/Systems/Subsystems/BP_SYS_ABLTY_MAGBOOST_Overseer.uasset"},
{0,"BOOST","BP_SYS_ABLTY_PRJ_BOOST_GATE_AFTERBURNER","Speed Boost","","2s","StatusEffectWarhead_0","EStatusEffectCategory::Boost","Content/Blueprints/Systems/Subsystems/BP_SYS_ABLTY_PRJ_BOOST_GATE_AFTERBURNER.uasset"},
{0,"Boost","BP_SYS_ABLTY_PRJ_SUSTAINED_BOOST_GATE","Speed Boost","","2s","StatusEffectWarhead_0","EStatusEffectCategory::Boost","Content/Blueprints/Systems/Subsystems/BP_SYS_ABLTY_PRJ_SUSTAINED_BOOST_GATE.uasset"},
{0,"Boost","BP_SYS_AOE_BoostGate","Speed Boost","","2s","StatusEffectWarhead_GEN_VARIABLE","EStatusEffectCategory::Boost","Content/Blueprints/Systems/AoE/BP_SYS_AOE_BoostGate.uasset"},
{0,"Boost","BP_SYS_AOE_BoostGateBig","Speed Boost","","1.2s","StatusEffectWarhead_GEN_VARIABLE","EStatusEffectCategory::Boost","Content/Blueprints/Systems/AoE/BP_SYS_AOE_BoostGateBig.uasset"},
{0,"Boost Capture","BP_SYS_AOE_CapModBuoy_01","","","","StatusEffectWarhead_267","","Content/Blueprints/Systems/AoE/BP_SYS_AOE_CapModBuoy_01.uasset"},
{0,"Boost Capture","BP_SYS_AOE_CapModBuoy_Paragon","","","","StatusEffectWarhead_267","","Content/Blueprints/Systems/AoE/BP_SYS_AOE_CapModBuoy_Paragon.uasset"},
{0,"Boost Capture","BP_SYS_AOE_CapModBuoy_Raid_01","","","","StatusEffectWarhead_267","","Content/Blueprints/Systems/AoE/BP_SYS_AOE_CapModBuoy_Raid_01.uasset"},
{0,"Boost Capture","BP_SYS_LNCHBAY_CAPMODDRONE_01","","","","StatusEffectWarhead_166","","Content/Blueprints/Systems/Subsystems/BP_SYS_LNCHBAY_CAPMODDRONE_01.uasset"},
{0,"BOOST_SELF","BP_SYS_ABLTY_AGILITY_BOOST_PULSE_ALLIED_Sentinel","","","6s","StatusEffectWarhead_1139","EStatusEffectCategory::MovementBuff, EStatusEffectCategory::Buff, EStatusEffectCategory::Boost","Content/Blueprints/Systems/Subsystems/BP_SYS_ABLTY_AGILITY_BOOST_PULSE_ALLIED_Sentinel.uasset"},
{0,"BoostStats","BP_AOE_AiShootingPerformanceTest","","","","StatusEffectWarhead_0","","Content/Blueprints/Ai/BP_AOE_AiShootingPerformanceTest.uasset"},
{0,"BP_AOE_FTUE_DisableEverythingButasfdasdf","BP_AOE_FTUE_DisableEverythingButasfdasdf","","","1s","EnablePrimaryWarhead_GEN_VARIABLE","","Content/Blueprints/Sectors/BP_AOE_FTUE_DisableEverythingButasfdasdf.uasset"},
{0,"BP_AOE_FTUE_DisableEverythingButJump","BP_AOE_FTUE_DisableEverythingButJump","","","1s","EnablePrimaryWarhead_GEN_VARIABLE","","Content/Blueprints/Sectors/BP_AOE_FTUE_DisableEverythingButJump.uasset"},
{0,"BP_AOE_FTUE_DisableEverythingButMain","BP_AOE_FTUE_DisableEverythingButMain","","","1s","EnablePrimaryWarhead_GEN_VARIABLE","","Content/Blueprints/Sectors/BP_AOE_FTUE_DisableEverythingButMain.uasset"},
{0,"BP_AOE_FTUE_DisableEverythingButMissiles","BP_AOE_FTUE_DisableEverythingButMissiles","","","1s","EnablePrimaryWarhead_GEN_VARIABLE","","Content/Blueprints/Sectors/BP_AOE_FTUE_DisableEverythingButMissiles.uasset"},
{0,"BP_AOE_FTUE_DisableEverythingButSecondary","BP_AOE_FTUE_DisableEverythingButSecondary","","","1s","EnablePrimaryWarhead_GEN_VARIABLE","","Content/Blueprints/Sectors/BP_AOE_FTUE_DisableEverythingButSecondary.uasset"},
{0,"BP_AOE_FTUE_DisableJumpHomeEnemy","BP_AOE_FTUE_DisableJumpHomeEnemy","","","1s","EnablePrimaryWarhead_GEN_VARIABLE","","Content/Blueprints/Sectors/BP_AOE_FTUE_DisableJumpHomeEnemy.uasset"},
{0,"BP_AOE_FTUE_DisableJumpHomeOnlyAlly","BP_AOE_FTUE_DisableJumpHomeOnlyAlly","","","","EnablePrimaryWarhead_GEN_VARIABLE","","Content/Blueprints/Sectors/BP_AOE_FTUE_DisableJumpHomeOnlyAlly.uasset"},
{0,"BP_AOE_FTUE_DisablePointDefenseOnly","BP_AOE_FTUE_DisablePointDefenseOnly","","","1s","EnablePrimaryWarhead_GEN_VARIABLE","","Content/Blueprints/Sectors/BP_AOE_FTUE_DisablePointDefenseOnly.uasset"},
{0,"BP_AOE_FTUE_EnableMissiles","BP_AOE_FTUE_EnableMissiles","","","","StatusEffectWarhead_0","","Content/Blueprints/Sectors/BP_AOE_FTUE_EnableMissiles.uasset"},
{0,"BP_AOE_FTUE_EnablePrimary","BP_AOE_FTUE_EnablePrimary","","","","EnablePrimaryWarhead_GEN_VARIABLE","","Content/Blueprints/Sectors/BP_AOE_FTUE_EnablePrimary.uasset"},
{0,"BP_AOE_FTUE_EnableSecondary","BP_AOE_FTUE_EnableSecondary","","","","StatusEffectWarhead_0","","Content/Blueprints/Sectors/BP_AOE_FTUE_EnableSecondary.uasset"},
{0,"BP_AoE_SuppressPD_FiringRange","BP_AoE_SuppressPD_FiringRange","","","","StatusEffectWarhead_GEN_VARIABLE","","Content/Blueprints/BP_AoE_SuppressPD_FiringRange.uasset"},
{0,"BP_AOE_SupressMovement_FTUE","BP_AOE_SupressMovement_FTUE","","","","StatusEffectWarhead_0","","Content/Blueprints/Sectors/BP_AOE_SupressMovement_FTUE.uasset"},
{0,"BP_AOE_SupressWeapons_FTUE","BP_AOE_SupressWeapons_FTUE","","","","StatusEffectWarhead_0","","Content/Blueprints/Sectors/BP_AOE_SupressWeapons_FTUE.uasset"},
{0,"BP_FWD_STN_AOE_DETECT","BP_FWD_STN_AOE_DETECT","","","","StatusEffectWarhead_0","","Content/Blueprints/Stations/FWD_STN/BP_FWD_STN_AOE_DETECT.uasset"},
{0,"BP_FWD_STN_AOE_HEAL_UPGRADE","BP_FWD_STN_AOE_HEAL_UPGRADE","","","","StatusEffectWarhead_0","","Content/Blueprints/Stations/FWD_STN/BP_FWD_STN_AOE_HEAL_UPGRADE.uasset"},
{0,"BP_GammaBoss_Turret_System","BP_GammaBoss_Turret_System","","","10s","StatusEffectWarhead_80","","Content/Blueprints/Stations/Gamma/BP_GammaBoss_Turret_System.uasset"},
{0,"BP_SYS_ABLTY_AGILITY_BOOST_PULSE_ALLIED_Sentinel_P1","BP_SYS_ABLTY_AGILITY_BOOST_PULSE_ALLIED_Sentinel_P1","","","","StatusEffectWarhead_1139","","Content/Blueprints/Systems/Subsystems/BP_SYS_ABLTY_AGILITY_BOOST_PULSE_ALLIED_Sentinel_P1.uasset"},
{0,"BP_SYS_ABLTY_AGILITY_BOOST_PULSE_Sentinel_P1","BP_SYS_ABLTY_AGILITY_BOOST_PULSE_Sentinel_P1","","","","StatusEffectWarhead_1139","","Content/Blueprints/Systems/Subsystems/BP_SYS_ABLTY_AGILITY_BOOST_PULSE_Sentinel_P1.uasset"},
{0,"BP_SYS_ABLTY_AGILITY_BOOST_PULSE_THREAT_Sentinel_P1","BP_SYS_ABLTY_AGILITY_BOOST_PULSE_THREAT_Sentinel_P1","","","","StatusEffectWarhead_1139","","Content/Blueprints/Systems/Subsystems/BP_SYS_ABLTY_AGILITY_BOOST_PULSE_THREAT_Sentinel_P1.uasset"},
{0,"BP_SYS_ABLTY_AoE_EnergyLeechField","BP_SYS_ABLTY_AoE_EnergyLeechField","","","5s","StatusEffectWarhead_4","","Content/Blueprints/Systems/Subsystems/BP_SYS_ABLTY_AoE_EnergyLeechField.uasset"},
{0,"BP_SYS_ABLTY_BOOST_Centurion","BP_SYS_ABLTY_BOOST_Centurion","Speed up allied ships","","","StatusEffectWarhead_182","","Content/Blueprints/Systems/Subsystems/BP_SYS_ABLTY_BOOST_Centurion.uasset"},
{0,"BP_SYS_ABLTY_ENERGY_OVERLOAD_CENTURION_01","BP_SYS_ABLTY_ENERGY_OVERLOAD_CENTURION_01","","","6s","StatusEffectWarhead_AudioOnly_GEN_VARIABLE","","Content/Blueprints/Systems/Subsystems/BP_SYS_ABLTY_ENERGY_OVERLOAD_CENTURION_01.uasset"},
{0,"BP_SYS_ABLTY_HITSCAN_LEECHBEAMBURST_Persecutor","BP_SYS_ABLTY_HITSCAN_LEECHBEAMBURST_Persecutor","","","8s","StatusEffectWarhead17A46C9B946F6808462B9A7B63AA1B9B8","","Content/Blueprints/Systems/Subsystems/BP_SYS_ABLTY_HITSCAN_LEECHBEAMBURST_Persecutor.uasset"},
{0,"BP_SYS_ABLTY_HITSCAN_LEECHDRAIN_Persecutor","BP_SYS_ABLTY_HITSCAN_LEECHDRAIN_Persecutor","","","10s","StatusEffectWarhead17A46C9B946F6808462B9A7B63AA1B9B8","","Content/Blueprints/Systems/Subsystems/BP_SYS_ABLTY_HITSCAN_LEECHDRAIN_Persecutor.uasset"},
{0,"BP_SYS_ABLTY_JAMMING_Guardian","BP_SYS_ABLTY_JAMMING_Guardian","Blocks map information for period","","10s","StatusEffectWarhead_2","","Content/Blueprints/Systems/Subsystems/BP_SYS_ABLTY_JAMMING_Guardian.uasset"},
{0,"BP_SYS_ABLTY_OVERDRIVE_Executioner","BP_SYS_ABLTY_OVERDRIVE_Executioner","Speed up allied ships","","","StatusEffectWarhead_182","","Content/Blueprints/Systems/Subsystems/BP_SYS_ABLTY_OVERDRIVE_Executioner.uasset"},
{0,"BP_SYS_ABLTY_PRJ_SPAWNBUOY_JUMPPOINT_Ultimate_A","BP_SYS_ABLTY_PRJ_SPAWNBUOY_JUMPPOINT_Ultimate_A","","","","StatusEffectWarhead_0","","Content/Blueprints/Systems/Subsystems/BP_SYS_ABLTY_PRJ_SPAWNBUOY_JUMPPOINT_Ultimate_A.uasset"},
{0,"BP_SYS_ABLTY_PRJ_SPAWNBUOY_PULSAR_CHARGE_Basilisk","BP_SYS_ABLTY_PRJ_SPAWNBUOY_PULSAR_CHARGE_Basilisk","","","1s","StatusEffectWarheadB4446F4E42E85C536DC948BC77F6CAD3","","Content/Blueprints/Systems/Subsystems/BP_SYS_ABLTY_PRJ_SPAWNBUOY_PULSAR_CHARGE_Basilisk.uasset"},
{0,"BP_SYS_ABLTY_PRJ_SPAWNBUOY_RAPID_JUMPPOINT_Ultimate_A","BP_SYS_ABLTY_PRJ_SPAWNBUOY_RAPID_JUMPPOINT_Ultimate_A","","","","StatusEffectWarhead_0","","Content/Blueprints/Systems/Subsystems/BP_SYS_ABLTY_PRJ_SPAWNBUOY_RAPID_JUMPPOINT_Ultimate_A.uasset"},
{0,"BP_SYS_ABLTY_TRANSFERENCE_BARRIER_Aegis","BP_SYS_ABLTY_TRANSFERENCE_BARRIER_Aegis","","","","StatusEffectWarhead2_GEN_VARIABLE","","Content/Blueprints/Systems/Subsystems/BP_SYS_ABLTY_TRANSFERENCE_BARRIER_Aegis.uasset"},
{0,"BP_SYS_ABLTY_TRANSFERENCE_BARRIER_Aegis_Ult01","BP_SYS_ABLTY_TRANSFERENCE_BARRIER_Aegis_Ult01","","","","StatusEffectWarhead_691","","Content/Blueprints/Systems/Subsystems/BP_SYS_ABLTY_TRANSFERENCE_BARRIER_Aegis_Ult01.uasset"},
{0,"BP_SYS_AOE_CapModBuoy_Guard_01","BP_SYS_AOE_CapModBuoy_Guard_01","","","","StatusEffectWarhead_267","","Content/Blueprints/Systems/AoE/BP_SYS_AOE_CapModBuoy_Guard_01.uasset"},
{0,"BP_SYS_AOE_CapModBuoy_Raid_01","BP_SYS_AOE_CapModBuoy_Raid_01","","","","StatusEffectWarhead_266","","Content/Blueprints/Systems/AoE/BP_SYS_AOE_CapModBuoy_Raid_01.uasset"},
{0,"BP_SYS_AOE_UpgradeBuoy_01","BP_SYS_AOE_UpgradeBuoy_01","","","1s","StatusEffectWarhead_83","","Content/Blueprints/Systems/AoE/BP_SYS_AOE_UpgradeBuoy_01.uasset"},
{0,"BP_SYS_BLINK_CHRONAL_Executioner","BP_SYS_BLINK_CHRONAL_Executioner","","","2s","StatusEffectWarhead80272D694E2A36426813CC90EDDEA75A","","Content/Blueprints/Systems/Subsystems/BP_SYS_BLINK_CHRONAL_Executioner.uasset"},
{0,"BP_SYS_BLINK_EXECUTIONER","BP_SYS_BLINK_EXECUTIONER","","","2s","StatusEffectWarhead80272D694E2A36426813CC90EDDEA75A","","Content/Blueprints/Systems/Subsystems/BP_SYS_BLINK_EXECUTIONER.uasset"},
{0,"BP_SYS_BLINK_HUNTER","BP_SYS_BLINK_HUNTER","","","2s","StatusEffectWarhead80272D694E2A36426813CC90EDDEA75A","","Content/Blueprints/Systems/Subsystems/BP_SYS_BLINK_HUNTER.uasset"},
{0,"BP_SYS_BLINK_SHIFT_BUOY_AEGIS","BP_SYS_BLINK_SHIFT_BUOY_AEGIS","","","2s","StatusEffectWarhead80272D694E2A36426813CC90EDDEA75A","","Content/Blueprints/Systems/Subsystems/BP_SYS_BLINK_SHIFT_BUOY_AEGIS.uasset"},
{0,"BP_SYS_LNCHBAY_BOMBERS_DumbFire_Carrier","BP_SYS_LNCHBAY_BOMBERS_DumbFire_Carrier","","","1s","StatusEffectWarhead_GEN_VARIABLE","","Content/Blueprints/Systems/Subsystems/BP_SYS_LNCHBAY_BOMBERS_DumbFire_Carrier.uasset"},
{0,"Bp_Sys_ShipData_ship_0","Bp_Sys_ShipData_ship_0","","","","StatusEffectWarhead442085CE429ADE633D300CBDFB4A4C71","","Content/Blueprints/Systems/ShipData/Bp_Sys_ShipData_ship_0.uasset"},
{0,"Bp_Sys_ShipData_ship_1","Bp_Sys_ShipData_ship_1","","","","StatusEffectWarhead14CE98694B33EB4CEAD84DA9EA5EDAA7","","Content/Blueprints/Systems/ShipData/Bp_Sys_ShipData_ship_1.uasset"},
{0,"Bp_Sys_ShipData_ship_2","Bp_Sys_ShipData_ship_2","","","","StatusEffectWarheadEC5E90E94AC7685775C7A7AD6CA02896","","Content/Blueprints/Systems/ShipData/Bp_Sys_ShipData_ship_2.uasset"},
{0,"Bp_Sys_ShipData_ship_3","Bp_Sys_ShipData_ship_3","","","","StatusEffectWarheadEA9196EC4755ACF33196D6920FBA944E","","Content/Blueprints/Systems/ShipData/Bp_Sys_ShipData_ship_3.uasset"},
{0,"Bp_Sys_ShipData_ship_4","Bp_Sys_ShipData_ship_4","","","","StatusEffectWarhead6B19E08942F9810CB613BBBB24EC0B52","","Content/Blueprints/Systems/ShipData/Bp_Sys_ShipData_ship_4.uasset"},
{0,"Bp_Sys_ShipData_ship_5","Bp_Sys_ShipData_ship_5","","","","StatusEffectWarhead34CCAE0B41A7FFBD293652917289CAC0","","Content/Blueprints/Systems/ShipData/Bp_Sys_ShipData_ship_5.uasset"},
{0,"Bp_Sys_ShipData_ship_6","Bp_Sys_ShipData_ship_6","","","","StatusEffectWarheadEEE7E70F47B52411117A34A7FA4E749A","","Content/Blueprints/Systems/ShipData/Bp_Sys_ShipData_ship_6.uasset"},
{0,"Bp_Sys_ShipData_ship_M00_C02_A","Bp_Sys_ShipData_ship_M00_C02_A","","","","StatusEffectWarheadA2BA21A34CD60C2AE795E7B7275D7376","","Content/Blueprints/Systems/ShipData/Bp_Sys_ShipData_ship_M00_C02_A.uasset"},
{0,"Bp_Sys_ShipData_ship_M00_C06_Enforcer","Bp_Sys_ShipData_ship_M00_C06_Enforcer","","","","StatusEffectWarhead9F856E17463BFAA0584588B0AD45553B","","Content/Blueprints/Systems/ShipData/Bp_Sys_ShipData_ship_M00_C06_Enforcer.uasset"},
{0,"Bp_Sys_ShipData_ship_M00_C08_Overseer","Bp_Sys_ShipData_ship_M00_C08_Overseer","","","","StatusEffectWarhead9E06AEB9466D64625D77269A85910A04","","Content/Blueprints/Systems/ShipData/Bp_Sys_ShipData_ship_M00_C08_Overseer.uasset"},
{0,"Bp_Sys_ShipData_ship_M00_C09_Carrier","Bp_Sys_ShipData_ship_M00_C09_Carrier","","","","StatusEffectWarheadCA60660D4DD5FE9DEDD3C281D7DD2643","","Content/Blueprints/Systems/ShipData/Bp_Sys_ShipData_ship_M00_C09_Carrier.uasset"},
{0,"Bp_Sys_ShipData_ship_M00_C12_Infiltrator","Bp_Sys_ShipData_ship_M00_C12_Infiltrator","","","","StatusEffectWarhead496991834F053C54170B058B5280163E","","Content/Blueprints/Systems/ShipData/Bp_Sys_ShipData_ship_M00_C12_Infiltrator.uasset"},
{0,"Bp_Sys_ShipData_ship_M00_C18_Venturer","Bp_Sys_ShipData_ship_M00_C18_Venturer","","","","StatusEffectWarhead342FA83B440D3E2EF37761A3D2616068","","Content/Blueprints/Systems/ShipData/Bp_Sys_ShipData_ship_M00_C18_Venturer.uasset"},
{0,"Bp_Sys_ShipData_ship_M00_C19_Pioneer","Bp_Sys_ShipData_ship_M00_C19_Pioneer","","","","StatusEffectWarheadBB58A71E484F5A2B584B1BAF7DDA1522","","Content/Blueprints/Systems/ShipData/Bp_Sys_ShipData_ship_M00_C19_Pioneer.uasset"},
{0,"Bp_Sys_ShipData_ship_M00_C20_Sentinel","Bp_Sys_ShipData_ship_M00_C20_Sentinel","","","","StatusEffectWarheadDB0B844245D34A5FF67E35A7E5310101","","Content/Blueprints/Systems/ShipData/Bp_Sys_ShipData_ship_M00_C20_Sentinel.uasset"},
{0,"Bp_Sys_ShipData_ship_M00_C24_Gladiator","Bp_Sys_ShipData_ship_M00_C24_Gladiator","","","","StatusEffectWarhead4691F5AF4E96B2EFC1D748B2BC0AF2C8","","Content/Blueprints/Systems/ShipData/Bp_Sys_ShipData_ship_M00_C24_Gladiator.uasset"},
{0,"Bp_Sys_ShipData_ship_M00_C30_Superlifter","Bp_Sys_ShipData_ship_M00_C30_Superlifter","","","","StatusEffectWarhead7AD7C95243B8A61ECDDA94AC55E0029C","","Content/Blueprints/Systems/ShipData/Bp_Sys_ShipData_ship_M00_C30_Superlifter.uasset"},
{0,"Bp_Sys_ShipData_ship_M00_C34_Centurion","Bp_Sys_ShipData_ship_M00_C34_Centurion","","","","StatusEffectWarhead4691F5AF4E96B2EFC1D748B2BC0AF2C8","","Content/Blueprints/Systems/ShipData/Bp_Sys_ShipData_ship_M00_C34_Centurion.uasset"},
{0,"Bp_Sys_ShipData_ship_M00_C38_Furion","Bp_Sys_ShipData_ship_M00_C38_Furion","","","","StatusEffectWarhead9F856E17463BFAA0584588B0AD45553B","","Content/Blueprints/Systems/ShipData/Bp_Sys_ShipData_ship_M00_C38_Furion.uasset"},
{0,"Bp_Sys_ShipData_ship_M01_C01_Assassin","Bp_Sys_ShipData_ship_M01_C01_Assassin","","","","StatusEffectWarhead5595E42A45A7574F17A018BB6B37C583","","Content/Blueprints/Systems/ShipData/Bp_Sys_ShipData_ship_M01_C01_Assassin.uasset"},
{0,"Bp_Sys_ShipData_ship_M01_C01_Flagship","Bp_Sys_ShipData_ship_M01_C01_Flagship","","","","StatusEffectWarhead116A9920495E4D006F83E6A36929AC21","","Content/Blueprints/Systems/ShipData/Bp_Sys_ShipData_ship_M01_C01_Flagship.uasset"},
{0,"Bp_Sys_ShipData_ship_M01_C10_Brawler","Bp_Sys_ShipData_ship_M01_C10_Brawler","","","","StatusEffectWarhead32DEF84A4ACB9E0C2A4E9097EA01204A","","Content/Blueprints/Systems/ShipData/Bp_Sys_ShipData_ship_M01_C10_Brawler.uasset"},
{0,"Bp_Sys_ShipData_ship_M01_C144_USR_Callisto","Bp_Sys_ShipData_ship_M01_C144_USR_Callisto","","","","StatusEffectWarheadC4FB9F26483D7EDE1253AFB3B13F0B4B","","Content/Blueprints/Systems/ShipData/Bp_Sys_ShipData_ship_M01_C144_USR_Callisto.uasset"},
{0,"Bp_Sys_ShipData_ship_M01_C14_Destroyer","Bp_Sys_ShipData_ship_M01_C14_Destroyer","","","","StatusEffectWarhead2716B4E44C0EB90D09B3DD9F5739A446","","Content/Blueprints/Systems/ShipData/Bp_Sys_ShipData_ship_M01_C14_Destroyer.uasset"},
{0,"Bp_Sys_ShipData_ship_M01_C14_Destroyer_A","Bp_Sys_ShipData_ship_M01_C14_Destroyer_A","","","","StatusEffectWarheadC4FB9F26483D7EDE1253AFB3B13F0B4B","","Content/Blueprints/Systems/ShipData/Bp_Sys_ShipData_ship_M01_C14_Destroyer_A.uasset"},
{0,"Bp_Sys_ShipData_ship_M01_C21_Repulsor","Bp_Sys_ShipData_ship_M01_C21_Repulsor","","","","StatusEffectWarheadF95117B54068437D4FA42FB86C3E9A99","","Content/Blueprints/Systems/ShipData/Bp_Sys_ShipData_ship_M01_C21_Repulsor.uasset"},
{0,"Bp_Sys_ShipData_ship_M01_C22_BlackWidow","Bp_Sys_ShipData_ship_M01_C22_BlackWidow","","","","StatusEffectWarheadD056E07243B5AF8C02A32C8DA7902E70","","Content/Blueprints/Systems/ShipData/Bp_Sys_ShipData_ship_M01_C22_BlackWidow.uasset"},
{0,"Bp_Sys_ShipData_ship_M01_C26_Guardian","Bp_Sys_ShipData_ship_M01_C26_Guardian","","","","StatusEffectWarheadDB5519644B5FA04EE636F0BA095D20A0","","Content/Blueprints/Systems/ShipData/Bp_Sys_ShipData_ship_M01_C26_Guardian.uasset"},
{0,"Bp_Sys_ShipData_ship_M01_C31_Punisher","Bp_Sys_ShipData_ship_M01_C31_Punisher","","","","StatusEffectWarheadBB58A71E484F5A2B584B1BAF7DDA1522","","Content/Blueprints/Systems/ShipData/Bp_Sys_ShipData_ship_M01_C31_Punisher.uasset"},
{0,"Bp_Sys_ShipData_ship_M01_C37_Endeavor","Bp_Sys_ShipData_ship_M01_C37_Endeavor","","","","StatusEffectWarhead146748274D9AB2761FCB0DBC8B14E369","","Content/Blueprints/Systems/ShipData/Bp_Sys_ShipData_ship_M01_C37_Endeavor.uasset"},
{0,"Bp_Sys_ShipData_ship_M01_Ranger","Bp_Sys_ShipData_ship_M01_Ranger","","","","StatusEffectWarhead146748274D9AB2761FCB0DBC8B14E369","","Content/Blueprints/Systems/ShipData/Bp_Sys_ShipData_ship_M01_Ranger.uasset"},
{0,"Bp_Sys_ShipData_ship_M02_C07_Corvette","Bp_Sys_ShipData_ship_M02_C07_Corvette","","","","StatusEffectWarheadDF50EF9B4628F6EA61BC91A302A242F6","","Content/Blueprints/Systems/ShipData/Bp_Sys_ShipData_ship_M02_C07_Corvette.uasset"},
{0,"Bp_Sys_ShipData_ship_M02_C07_Equalizer","Bp_Sys_ShipData_ship_M02_C07_Equalizer","","","","StatusEffectWarhead61D3489C4F49FA64E1F403A09BB44D98","","Content/Blueprints/Systems/ShipData/Bp_Sys_ShipData_ship_M02_C07_Equalizer.uasset"},
{0,"Bp_Sys_ShipData_ship_M02_C13_Raven","Bp_Sys_ShipData_ship_M02_C13_Raven","","","","StatusEffectWarhead6D7CBDEB408A566B5A66ACA4B96334ED","","Content/Blueprints/Systems/ShipData/Bp_Sys_ShipData_ship_M02_C13_Raven.uasset"},
{0,"Bp_Sys_ShipData_ship_M02_C16_Reaper","Bp_Sys_ShipData_ship_M02_C16_Reaper","","","","StatusEffectWarheadABCB549D428EA93099780B87956D6013","","Content/Blueprints/Systems/ShipData/Bp_Sys_ShipData_ship_M02_C16_Reaper.uasset"},
{0,"Bp_Sys_ShipData_ship_M02_C17_Titan","Bp_Sys_ShipData_ship_M02_C17_Titan","","","","StatusEffectWarheadB09D1EE94A1351893E0AA6AB59BC9F84","","Content/Blueprints/Systems/ShipData/Bp_Sys_ShipData_ship_M02_C17_Titan.uasset"},
{0,"Bp_Sys_ShipData_ship_M02_C25_PERSECUTOR","Bp_Sys_ShipData_ship_M02_C25_PERSECUTOR","","","","StatusEffectWarhead730EA5CF4B0BAFE5D646E89ED5ED3F6E","","Content/Blueprints/Systems/ShipData/Bp_Sys_ShipData_ship_M02_C25_PERSECUTOR.uasset"},
{0,"Bp_Sys_ShipData_ship_M02_C27_Spy","Bp_Sys_ShipData_ship_M02_C27_Spy","","","","StatusEffectWarhead1539DD064A103448D54840B6F4F0ECA7","","Content/Blueprints/Systems/ShipData/Bp_Sys_ShipData_ship_M02_C27_Spy.uasset"},
{0,"Bp_Sys_ShipData_ship_M02_C28_Interceptor","Bp_Sys_ShipData_ship_M02_C28_Interceptor","","","","StatusEffectWarhead90EC6E474DDCB4810B22CAA86844FA12","","Content/Blueprints/Systems/ShipData/Bp_Sys_ShipData_ship_M02_C28_Interceptor.uasset"},
{0,"Bp_Sys_ShipData_ship_M02_C29_Basilisk","Bp_Sys_ShipData_ship_M02_C29_Basilisk","","","","StatusEffectWarheadC5C2DA3C47886C99470163B8605CFF6B","","Content/Blueprints/Systems/ShipData/Bp_Sys_ShipData_ship_M02_C29_Basilisk.uasset"},
{0,"Bp_Sys_ShipData_ship_M02_C32_Paladin","Bp_Sys_ShipData_ship_M02_C32_Paladin","","","","StatusEffectWarheadC5C2DA3C47886C99470163B8605CFF6B","","Content/Blueprints/Systems/ShipData/Bp_Sys_ShipData_ship_M02_C32_Paladin.uasset"},
{0,"Bp_Sys_ShipData_ship_M02_C33_Executioner","Bp_Sys_ShipData_ship_M02_C33_Executioner","","","","StatusEffectWarheadC5C2DA3C47886C99470163B8605CFF6B","","Content/Blueprints/Systems/ShipData/Bp_Sys_ShipData_ship_M02_C33_Executioner.uasset"},
{0,"Bp_Sys_ShipData_ship_M02_C36_Aegis","Bp_Sys_ShipData_ship_M02_C36_Aegis","","","","StatusEffectWarheadB09D1EE94A1351893E0AA6AB59BC9F84","","Content/Blueprints/Systems/ShipData/Bp_Sys_ShipData_ship_M02_C36_Aegis.uasset"},
{0,"Bp_Sys_ShipData_ship_M02_C40_Shift_A","Bp_Sys_ShipData_ship_M02_C40_Shift_A","","","","StatusEffectWarheadC4FB9F26483D7EDE1253AFB3B13F0B4B","","Content/Blueprints/Systems/ShipData/Bp_Sys_ShipData_ship_M02_C40_Shift_A.uasset"},
{0,"BP_SYS_SHIPDATA_SML","BP_SYS_SHIPDATA_SML","","","","StatusEffectWarhead0CBEEF204A9049321E5874B973380744","","Content/Blueprints/Systems/ShipData/BP_SYS_SHIPDATA_SML.uasset"},
{0,"BP_SYS_WEAP_HITS_Radome_Group_Beam","BP_SYS_WEAP_HITS_Radome_Group_Beam","","","0.4s","StatusEffectWarhead222E8DD3477012A28589AA97495ABC65","","Content/Blueprints/Systems/Subsystems/BP_SYS_WEAP_HITS_Radome_Group_Beam.uasset"},
{0,"BP_SYS_WEAP_HITS_SR_MP_04_Utility","BP_SYS_WEAP_HITS_SR_MP_04_Utility","","","2s","StatusEffectWarhead_1","EStatusEffectCategory::DisableAbility","Content/Blueprints/Systems/Subsystems/BP_SYS_WEAP_HITS_SR_MP_04_Utility.uasset"},
{0,"BP_SYS_WEAP_HITS_SR_MP_04_Utility_Taser_Arc_Beam","BP_SYS_WEAP_HITS_SR_MP_04_Utility_Taser_Arc_Beam","","","3.5s","StatusEffectWarhead_1","EStatusEffectCategory::DisableAbility, EStatusEffectCategory::DebuffAssist","Content/Blueprints/Systems/Subsystems/BP_SYS_WEAP_HITS_SR_MP_04_Utility_Taser_Arc_Beam.uasset"},
{0,"BP_SYS_WEAP_HITS_Transference_Projector_Aegis","BP_SYS_WEAP_HITS_Transference_Projector_Aegis","","","5s","StatusEffectWarhead2_GEN_VARIABLE","","Content/Blueprints/Systems/Subsystems/BP_SYS_WEAP_HITS_Transference_Projector_Aegis.uasset"},
{0,"BP_SYS_WEAP_HITS_Transference_Projector_Aegis_Ult01","BP_SYS_WEAP_HITS_Transference_Projector_Aegis_Ult01","","","","StatusEffectWarhead_GEN_VARIABLE","","Content/Blueprints/Systems/Subsystems/BP_SYS_WEAP_HITS_Transference_Projector_Aegis_Ult01.uasset"},
{0,"BP_SYS_WEAP_PRJ_LR_Basilisk_Graviton_Anchor","BP_SYS_WEAP_PRJ_LR_Basilisk_Graviton_Anchor","Damage Increase","","4.7s","StatusEffectWarhead138F3DDC4AB28602E9A91997FB7FB0EF","EStatusEffectCategory::DebuffAssist, EStatusEffectCategory::DisableAbility","Content/Blueprints/Systems/Subsystems/BP_SYS_WEAP_PRJ_LR_Basilisk_Graviton_Anchor.uasset"},
{0,"BP_SYS_WEAP_PRJ_LR_Basilisk_Graviton_Anchor","BP_SYS_WEAP_PRJ_LR_Basilisk_Graviton_Anchor","Slows target ship","Electricity","4.7s","StatusEffectWarhead1D2E4D5844478B9CB7AFE8DB0C65A0638","EStatusEffectCategory::Slow, EStatusEffectCategory::DebuffAssist","Content/Blueprints/Systems/Subsystems/BP_SYS_WEAP_PRJ_LR_Basilisk_Graviton_Anchor.uasset"},
{0,"BP_SYS_WEAP_PRJ_LR_HD_01_Ion_Collider","BP_SYS_WEAP_PRJ_LR_HD_01_Ion_Collider","","","1s","StatusEffectWarhead_4","","Content/Blueprints/Systems/Subsystems/BP_SYS_WEAP_PRJ_LR_HD_01_Ion_Collider.uasset"},
{0,"BP_SYS_WEAP_PRJ_LR_Interceptor_Gauss_Plasma_Driver","BP_SYS_WEAP_PRJ_LR_Interceptor_Gauss_Plasma_Driver","","","3s","StatusEffectWarheadF82BA1DC445D0E7513662FB6F1C5401A","","Content/Blueprints/Systems/Subsystems/BP_SYS_WEAP_PRJ_LR_Interceptor_Gauss_Plasma_Driver.uasset"},
{0,"BP_SYS_WEAP_PRJ_LR_Interceptor_Gauss_Tac_Driver","BP_SYS_WEAP_PRJ_LR_Interceptor_Gauss_Tac_Driver","","","2s","StatusEffectWarheadF82BA1DC445D0E7513662FB6F1C5401A","","Content/Blueprints/Systems/Subsystems/BP_SYS_WEAP_PRJ_LR_Interceptor_Gauss_Tac_Driver.uasset"},
{0,"BP_SYS_WEAP_PRJ_LR_Interceptor_Railgun_test","BP_SYS_WEAP_PRJ_LR_Interceptor_Railgun_test","","","4s","StatusEffectWarheadF82BA1DC445D0E7513662FB6F1C5401A","","Content/Blueprints/Systems/Subsystems/BP_SYS_WEAP_PRJ_LR_Interceptor_Railgun_test.uasset"},
{0,"BP_SYS_WEAP_PRJ_SR_SD_HRoF_07_Furion_Cannon","BP_SYS_WEAP_PRJ_SR_SD_HRoF_07_Furion_Cannon","Status to apply VFX Cooldown","","10s","StatusEffectWarhead0E6310C24E37AF1AED3EF4B724AA3B55","","Content/Blueprints/Systems/Subsystems/BP_SYS_WEAP_PRJ_SR_SD_HRoF_07_Furion_Cannon.uasset"},
{0,"BP_SYS_WEAP_PRJ_SR_SD_HRoF_07_Rotary_Cannon","BP_SYS_WEAP_PRJ_SR_SD_HRoF_07_Rotary_Cannon","Status to apply VFX Cooldown","","10s","StatusEffectWarhead0E6310C24E37AF1AED3EF4B724AA3B55","","Content/Blueprints/Systems/Subsystems/BP_SYS_WEAP_PRJ_SR_SD_HRoF_07_Rotary_Cannon.uasset"},
{0,"BP_SYS_WEAP_PRJ_SR_SD_HRoF_07_Rotary_Cryo_Cannon","BP_SYS_WEAP_PRJ_SR_SD_HRoF_07_Rotary_Cryo_Cannon","Status to apply VFX Cooldown","","10s","StatusEffectWarhead0E6310C24E37AF1AED3EF4B724AA3B55","","Content/Blueprints/Systems/Subsystems/BP_SYS_WEAP_PRJ_SR_SD_HRoF_07_Rotary_Cryo_Cannon.uasset"},
{0,"BP_SYS_WEAP_PRJ_SR_SD_HRoF_07_Rotary_Heavy_Cannon","BP_SYS_WEAP_PRJ_SR_SD_HRoF_07_Rotary_Heavy_Cannon","Status to apply VFX Cooldown","","10s","StatusEffectWarhead0E6310C24E37AF1AED3EF4B724AA3B55","","Content/Blueprints/Systems/Subsystems/BP_SYS_WEAP_PRJ_SR_SD_HRoF_07_Rotary_Heavy_Cannon.uasset"},
{0,"Buoy Detected","BP_SYS_AOE_DetectField_Carrier","","","5s","StatusEffectWarhead700B71944DFFEA21234677A4770747FC","EStatusEffectCategory::Debuff","Content/Blueprints/Systems/AoE/BP_SYS_AOE_DetectField_Carrier.uasset"},
{0,"Buoy Detected","BP_SYS_AOE_DetectField_Equalizer","","","5s","StatusEffectWarhead700B71944DFFEA21234677A4770747FC","EStatusEffectCategory::Debuff","Content/Blueprints/Systems/AoE/BP_SYS_AOE_DetectField_Equalizer.uasset"},
{0,"Buoy Detected","BP_SYS_AOE_DetectField_Pioneer","","","5s","StatusEffectWarhead700B71944DFFEA21234677A4770747FC","EStatusEffectCategory::Debuff","Content/Blueprints/Systems/AoE/BP_SYS_AOE_DetectField_Pioneer.uasset"},
{0,"Buoy Detected","BP_SYS_AOE_DetectField_Pioneer_Long_Range","","","7.5s","StatusEffectWarhead700B71944DFFEA21234677A4770747FC","EStatusEffectCategory::Debuff","Content/Blueprints/Systems/AoE/BP_SYS_AOE_DetectField_Pioneer_Long_Range.uasset"},
{0,"Buoy Detected","BP_SYS_AOE_DetectField_Pioneer_Short_Range","","","5s","StatusEffectWarhead700B71944DFFEA21234677A4770747FC","EStatusEffectCategory::Debuff","Content/Blueprints/Systems/AoE/BP_SYS_AOE_DetectField_Pioneer_Short_Range.uasset"},
{0,"Buoy Detected","BP_SYS_AOE_DetectField_Raider","","","5s","StatusEffectWarhead700B71944DFFEA21234677A4770747FC","EStatusEffectCategory::Debuff","Content/Blueprints/Systems/AoE/BP_SYS_AOE_DetectField_Raider.uasset"},
{0,"Capture Drones","BP_SYS_LNCHBAY_CAPTURE_DRONES_Paragon","","","3s","StatusEffectWarhead_0","EStatusEffectCategory::MovementBuff, EStatusEffectCategory::BuffAssist","Content/Blueprints/Systems/Subsystems/BP_SYS_LNCHBAY_CAPTURE_DRONES_Paragon.uasset"},
{0,"ChargeCooldownVisual","BP_SYS_WEAP_PRJ_LR_Particle_Accelerator","","","20s","COOLDOWN - Visual purpose, DON'T DELETE_GEN_VARIABLE","","Content/Blueprints/Systems/Subsystems/BP_SYS_WEAP_PRJ_LR_Particle_Accelerator.uasset"},
{0,"ChargeVFX","BP_SYS_WEAP_PRJ_LR_Executioner_Gauss_Cannon","","","","StatusEffectWarhead_GEN_VARIABLE","","Content/Blueprints/Systems/Subsystems/BP_SYS_WEAP_PRJ_LR_Executioner_Gauss_Cannon.uasset"},
{0,"ChargeVFX","BP_SYS_WEAP_PRJ_LR_Gladiator_FrontLoadedCannon","","","","StatusEffectWarhead_GEN_VARIABLE","","Content/Blueprints/Systems/Subsystems/BP_SYS_WEAP_PRJ_LR_Gladiator_FrontLoadedCannon.uasset"},
{0,"Charging","BP_SYS_WEAP_PRJ_LR_Particle_Accelerator","","","","CHARGING - StatusEffectWarhead_GEN_VARIABLE","","Content/Blueprints/Systems/Subsystems/BP_SYS_WEAP_PRJ_LR_Particle_Accelerator.uasset"},
{0,"Cloak","BP_ABLTY_CLOAK_P01","Cloak speed boost","","","StatusEffectWarhead_0","","Content/Blueprints/Systems/Subsystems/BP_ABLTY_CLOAK_P01.uasset"},
{0,"Cloak","BP_SYS_ABLTY_CLOAK_Basilisk_01","Cloak speed boost","","","StatusEffectWarhead_0","","Content/Blueprints/Systems/Subsystems/BP_SYS_ABLTY_CLOAK_Basilisk_01.uasset"},
{0,"Cloak","BP_SYS_ABLTY_CLOAK_BlackWidow_01","Cloak speed boost","","","StatusEffectWarhead_0","","Content/Blueprints/Systems/Subsystems/BP_SYS_ABLTY_CLOAK_BlackWidow_01.uasset"},
{0,"Cloak","BP_SYS_ABLTY_CLOAK_INFILTRATOR_01","Cloak speed boost","","","StatusEffectWarhead_0","","Content/Blueprints/Systems/Subsystems/BP_SYS_ABLTY_CLOAK_INFILTRATOR_01.uasset"},
{0,"Cloak","BP_SYS_ABLTY_CLOAK_Quick_BlackWidow_02","Cloak speed boost","","","StatusEffectWarhead_0","","Content/Blueprints/Systems/Subsystems/BP_SYS_ABLTY_CLOAK_Quick_BlackWidow_02.uasset"},
{0,"Cloak","TestCloakAbility","Cloak speed boost","","","StatusEffectWarhead_0","","Content/Blueprints/Systems/Subsystems/TestCloakAbility.uasset"},
{0,"Concealment Modifier","SoftCoverAreaEffectZone","Hide me","","","StatusEffectWarhead_0","","Content/Blueprints/SoftCoverAreaEffectZone.uasset"},
{0,"Concussed","BP_SYS_ABLTY_AOE_DisableAbilities+Slow_01","Slow and abilities disabled","Electricity","6.5s","StatusEffectWarhead_2","EStatusEffectCategory::DisableAbility, EStatusEffectCategory::MovementImpairing, EStatusEffectCategory::DebuffAssist","Content/Blueprints/Systems/Subsystems/BP_SYS_ABLTY_AOE_DisableAbilities+Slow_01.uasset"},
{0,"Concussed","BP_SYS_ABLTY_AoE_Repulse_Shockwave","Slow and abilities disabled","Electricity","2s","StatusEffectWarhead_GEN_VARIABLE","EStatusEffectCategory::DisableAbility, EStatusEffectCategory::MovementImpairing, EStatusEffectCategory::DebuffAssist","Content/Blueprints/Systems/Subsystems/BP_SYS_ABLTY_AoE_Repulse_Shockwave.uasset"},
{0,"Concussed","BP_SYS_AOE_Proxmine_Concuss_Endeavor","Slow and abilities disabled","Electricity","2s","StatusEffectWarhead_GEN_VARIABLE","EStatusEffectCategory::DisableAbility, EStatusEffectCategory::MovementImpairing, EStatusEffectCategory::DebuffAssist","Content/Blueprints/Systems/AoE/BP_SYS_AOE_Proxmine_Concuss_Endeavor.uasset"},
{0,"Concussed","BP_SYS_WEAP_MSSLE_14_Concussion_BlackWidow","Slow and abilities disabled","Electricity","3s","StatusEffectWarhead13937703A4C6F68B2AFFBFC9DD206A896","EStatusEffectCategory::DisableAbility, EStatusEffectCategory::MovementImpairing, EStatusEffectCategory::DebuffAssist","Content/Blueprints/Systems/Subsystems/BP_SYS_WEAP_MSSLE_14_Concussion_BlackWidow.uasset"},
{0,"Concussed","BP_SYS_WEAP_MSSLE_19_Interceptor","Slow and abilities disabled","Electricity","2s","StatusEffectWarhead78E6E39448D85F2543357E851495F686","EStatusEffectCategory::DisableAbility, EStatusEffectCategory::MovementImpairing, EStatusEffectCategory::DebuffAssist","Content/Blueprints/Systems/Subsystems/BP_SYS_WEAP_MSSLE_19_Interceptor.uasset"},
{0,"Concussed","BP_SYS_WEAP_MSSLE_19_Interceptor_Armoured","Slow and abilities disabled","Electricity","3s","StatusEffectWarheadA5F43FC649CA220EB40C1E80E32F7C17","EStatusEffectCategory::DisableAbility, EStatusEffectCategory::MovementImpairing, EStatusEffectCategory::DebuffAssist","Content/Blueprints/Systems/Subsystems/BP_SYS_WEAP_MSSLE_19_Interceptor_Armoured.uasset"},
{0,"Concussed","BP_SYS_WEAP_MSSLE_19_Interceptor_Plasma","Slow and abilities disabled","Electricity","2s","StatusEffectWarhead2ED207188440D34754719EC9DED6E0606","EStatusEffectCategory::DisableAbility, EStatusEffectCategory::MovementImpairing, EStatusEffectCategory::DebuffAssist","Content/Blueprints/Systems/Subsystems/BP_SYS_WEAP_MSSLE_19_Interceptor_Plasma.uasset"},
{0,"Cooldowns Boosted","BP_SYS_LNCHBAY_COOLDOWNDRONE","Decreases Cooldowns","","20s","StatusEffectWarhead_400","EStatusEffectCategory::Buff","Content/Blueprints/Systems/Subsystems/BP_SYS_LNCHBAY_COOLDOWNDRONE.uasset"},
{0,"Cooldowns Decreased","BP_SYS_LNCHBAY_DISRUPTIONDRONES_Guardian_01","Reduces length of cooldowns","Shielded","3s","StatusEffectWarhead37B8A3D1411D39B69580F3A4792F4065","EStatusEffectCategory::BuffAssist","Content/Blueprints/Systems/Subsystems/BP_SYS_LNCHBAY_DISRUPTIONDRONES_Guardian_01.uasset"},
{0,"Cooldowns Impaired","BP_SYS_LNCHBAY_COOLDOWNDRONE","Increases Cooldowns","","4s","StatusEffectWarhead_225","EStatusEffectCategory::Debuff","Content/Blueprints/Systems/Subsystems/BP_SYS_LNCHBAY_COOLDOWNDRONE.uasset"},
{0,"Cracked","BP_SYS_WEAP_PRJ_Venturer_Light_Stone_Cracker","","","1.5s","StatusEffectWarheadBA35871947C4CEF2AC71D78EC5005977","","Content/Blueprints/Systems/Subsystems/BP_SYS_WEAP_PRJ_Venturer_Light_Stone_Cracker.uasset"},
{0,"Cracked","BP_SYS_WEAP_PRJ_Venturer_Stone_Cracker_Spray","","","1.5s","StatusEffectWarhead7E4F215C4B191E88D126B6801D9CAFCB","","Content/Blueprints/Systems/Subsystems/BP_SYS_WEAP_PRJ_Venturer_Stone_Cracker_Spray.uasset"},
{0,"Damage Boosted","BP_SYS_AOE_DamageBoostField","","","1s","StatusEffectWarhead_83","","Content/Blueprints/Systems/AoE/BP_SYS_AOE_DamageBoostField.uasset"},
{0,"DamageReceived + 10%","BP_AOE_FinalStand_TakeDamage5","","","10000s","SecretStatusEffectWarhead_GEN_VARIABLE","","Content/Blueprints/Sectors/BP_AOE_FinalStand_TakeDamage5.uasset"},
{0,"DamageReceived + 20%","BP_AOE_FinalStand_TakeDamage4","","","10000s","SecretStatusEffectWarhead_GEN_VARIABLE","","Content/Blueprints/Sectors/BP_AOE_FinalStand_TakeDamage4.uasset"},
{0,"DamageReceived + 40%","BP_AOE_FinalStand_TakeDamage2","","","10000s","SecretStatusEffectWarhead_GEN_VARIABLE","","Content/Blueprints/Sectors/BP_AOE_FinalStand_TakeDamage2.uasset"},
{0,"DamageReceived +30%","BP_AOE_FinalStand_TakeDamage3","","","10000s","SecretStatusEffectWarhead_GEN_VARIABLE","","Content/Blueprints/Sectors/BP_AOE_FinalStand_TakeDamage3.uasset"},
{0,"DamageReceived +5%","BP_AOE_FinalStand_TakeDamage6","","","10000s","SecretStatusEffectWarhead_GEN_VARIABLE","","Content/Blueprints/Sectors/BP_AOE_FinalStand_TakeDamage6.uasset"},
{0,"DamageReceived +50%","BP_AOE_FinalStand_TakeDamage1","","","10000s","SecretStatusEffectWarhead_GEN_VARIABLE","","Content/Blueprints/Sectors/BP_AOE_FinalStand_TakeDamage1.uasset"},
{0,"Defense Increased","BP_SYS_LNCHBAY_DEFENCEDRONE_CARRIER_01","Mitigate Damage","Shielded","3s","StatusEffectWarhead37B8A3D1411D39B69580F3A4792F4065","EStatusEffectCategory::BuffAssist, EStatusEffectCategory::Buff","Content/Blueprints/Systems/Subsystems/BP_SYS_LNCHBAY_DEFENCEDRONE_CARRIER_01.uasset"},
{0,"Defense Increased","BP_SYS_LNCHBAY_DEFENCEDRONE_Paladin_01","Mitigate Damage","Shielded","3s","StatusEffectWarhead37B8A3D1411D39B69580F3A4792F4065","EStatusEffectCategory::BuffAssist","Content/Blueprints/Systems/Subsystems/BP_SYS_LNCHBAY_DEFENCEDRONE_Paladin_01.uasset"},
{0,"Detect","BP_SYS_ABLTY_AOE_FrequencyDetect","Ships become visible and uncloaked","","5s","StatusEffectWarhead_2","","Content/Blueprints/Systems/Subsystems/BP_SYS_ABLTY_AOE_FrequencyDetect.uasset"},
{0,"Detect","BP_SYS_ABLTY_Aoe_Detect_Punisher","Ships become visible and uncloaked","","6s","StatusEffectWarhead_2","EStatusEffectCategory::Stun, EStatusEffectCategory::DebuffAssist","Content/Blueprints/Systems/Subsystems/BP_SYS_ABLTY_Aoe_Detect_Punisher.uasset"},
{0,"Detect","BP_SYS_ABLTY_DESTROYER_02_DETECT","Ships become visible and uncloaked","","5s","StatusEffectWarhead_2","EStatusEffectCategory::Stun","Content/Blueprints/Systems/Subsystems/BP_SYS_ABLTY_DESTROYER_02_DETECT.uasset"},
{0,"Detect","BP_SYS_ABLTY_DETECTAOE_EarlyWarning","Ships become visible and uncloaked","","5s","StatusEffectWarhead_4","EStatusEffectCategory::Stun","Content/Blueprints/Systems/Subsystems/BP_SYS_ABLTY_DETECTAOE_EarlyWarning.uasset"},
{0,"Detect","BP_SYS_ABLTY_DETECT_02","Ships become visible and uncloaked","","1s","StatusEffectWarhead_2","EStatusEffectCategory::Stun, EStatusEffectCategory::DebuffAssist","Content/Blueprints/Systems/Subsystems/BP_SYS_ABLTY_DETECT_02.uasset"},
{0,"Detect","BP_SYS_AOE_UpgradeBuoy_01","Ships become visible and uncloaked","","5s","StatusEffectWarheadD8C239ED4A16DAF840B212B894505BFF","EStatusEffectCategory::Stun, EStatusEffectCategory::DebuffAssist","Content/Blueprints/Systems/AoE/BP_SYS_AOE_UpgradeBuoy_01.uasset"},
{0,"Detect","TestDetectAbility","Ships become visible and uncloaked","","5s","StatusEffectWarhead_2","EStatusEffectCategory::Stun, EStatusEffectCategory::DebuffAssist","Content/Blueprints/Systems/Subsystems/TestDetectAbility.uasset"},
{0,"Detect AOE","DetectAreaEffectZone","","","","StatusEffectWarhead_0","","Content/Blueprints/DetectAreaEffectZone.uasset"},
{0,"Detect Slow","BP_SYS_ABLTY_AOE_DetectStun","Ships become visible and uncloaked and slowed","","5s","StatusEffectWarhead_2","EStatusEffectCategory::MovementImpairing","Content/Blueprints/Systems/Subsystems/BP_SYS_ABLTY_AOE_DetectStun.uasset"},
{0,"Detect Slow","DetectSlowAbility_Ranger","Ships become visible and uncloaked and slowed","Electricity","10s","StatusEffectWarhead_2","EStatusEffectCategory::MovementImpairing, EStatusEffectCategory::DebuffAssist","Content/Blueprints/Systems/Subsystems/DetectSlowAbility_Ranger.uasset"},
{0,"Detect Slow","TestDetectStunAbility","Ships become visible and uncloaked and slowed","Electricity","10s","StatusEffectWarhead_2","EStatusEffectCategory::MovementImpairing, EStatusEffectCategory::DebuffAssist","Content/Blueprints/Systems/Subsystems/TestDetectStunAbility.uasset"},
{0,"Detect Slow Shock","TestDetectStunAbility_Ranger_Detect_Shock","Ships become visible and uncloaked and slowed","","7s","StatusEffectWarhead_2","EStatusEffectCategory::MovementImpairing, EStatusEffectCategory::DebuffAssist","Content/Blueprints/Systems/Subsystems/TestDetectStunAbility_Ranger_Detect_Shock.uasset"},
{0,"Detect Slow Surge","TestDetectStunAbility_Ranger_Detect_Surge","Ships become visible and uncloaked and slowed","","9s","StatusEffectWarhead_2","EStatusEffectCategory::MovementImpairing, EStatusEffectCategory::DebuffAssist","Content/Blueprints/Systems/Subsystems/TestDetectStunAbility_Ranger_Detect_Surge.uasset"},
{0,"Detect/Slow","BP_SYS_AOE_DetectCharge_Endeavor","","Electricity","5s","StatusEffectWarheadB147C80F4334D54C7C302E989843F044","EStatusEffectCategory::DebuffAssist, EStatusEffectCategory::MovementImpairing","Content/Blueprints/Systems/AoE/BP_SYS_AOE_DetectCharge_Endeavor.uasset"},
{0,"Detect/Slow","BP_SYS_WEAP_PRJ_DetectCharge","","Electricity","5s","StatusEffectWarhead_GEN_VARIABLE","EStatusEffectCategory::DebuffAssist, EStatusEffectCategory::MovementImpairing","Content/Blueprints/Systems/Subsystems/BP_SYS_WEAP_PRJ_DetectCharge.uasset"},
{0,"Detected","BP_SYS_LNCHBAY_DETECTDRONE_01","Ships become detected and decloaked","","","StatusEffectWarhead_0","","Content/Blueprints/Systems/Subsystems/BP_SYS_LNCHBAY_DETECTDRONE_01.uasset"},
{0,"Detected","BP_SYS_LNCHBAY_DETECTDRONE_02","Ships become detected and decloaked","","","StatusEffectWarhead_0","EStatusEffectCategory::DebuffAssist","Content/Blueprints/Systems/Subsystems/BP_SYS_LNCHBAY_DETECTDRONE_02.uasset"},
{0,"Detected","BP_SYS_LNCHBAY_DETECTPULSE_01","Ships become detected and decloaked","","","StatusEffectWarhead_0","","Content/Blueprints/Systems/Subsystems/BP_SYS_LNCHBAY_DETECTPULSE_01.uasset"},
{0,"Detonation","BP_SYS_WEAP_MSSLE_21_PULSEMISSILES_CENTURION","Detonation","Electricity","3s","StatusEffectWarhead1AE3FD9E34863317DA58FA3B19C8DF75E","","Content/Blueprints/Systems/Subsystems/BP_SYS_WEAP_MSSLE_21_PULSEMISSILES_CENTURION.uasset"},
{0,"Disable","TestHitscanWeaponStunDebuff","All Movement AND Rotation disabled","Electricity","5s","StatusEffectWarhead_0","EStatusEffectCategory::Stun, EStatusEffectCategory::DebuffAssist","Content/Blueprints/Systems/Subsystems/TestHitscanWeaponStunDebuff.uasset"},
{0,"Disable Primary","BP_SYS_ABLTY_OVERDRIVE_Executioner","","","0.1s","SELF - StatusEffectWarhead (reset charge)_GEN_VARIABLE","","Content/Blueprints/Systems/Subsystems/BP_SYS_ABLTY_OVERDRIVE_Executioner.uasset"},
{0,"DisableJumpOnly","BP_AOE_FTUE_DisableJumpOnly","","","","EnablePrimaryWarhead_GEN_VARIABLE","","Content/Blueprints/Sectors/BP_AOE_FTUE_DisableJumpOnly.uasset"},
{0,"Disarm","BP_SYS_ABLTY_PRJ_DISARM_FLAGSHIP","Deactivates the target weapons during a specific amount of time","","6s","StatusEffectWarhead_0","EStatusEffectCategory::Stun","Content/Blueprints/Systems/Subsystems/BP_SYS_ABLTY_PRJ_DISARM_FLAGSHIP.uasset"},
{0,"Disarm","BP_SYS_ABLTY_PRJ_STUNDISABLEWEAPONS","Deactivates the target weapons during a specific amount of time","","6s","StatusEffectWarhead_0","EStatusEffectCategory::Stun, EStatusEffectCategory::DebuffAssist, EStatusEffectCategory::Debuff","Content/Blueprints/Systems/Subsystems/BP_SYS_ABLTY_PRJ_STUNDISABLEWEAPONS.uasset"},
{0,"Disarm","TestHitscanWeaponDisableDebuff","Deactivates the target weapons during a specific amount of time","","10s","StatusEffectWarhead_0","","Content/Blueprints/Systems/Subsystems/TestHitscanWeaponDisableDebuff.uasset"},
{0,"Displaced","BP_SYS_WEAP_ROCKET_Unguided_DisplaceHarpoon","","","15s","StatusEffectWarhead - ALLY_GEN_VARIABLE","EStatusEffectCategory::Buff","Content/Blueprints/Systems/Subsystems/BP_SYS_WEAP_ROCKET_Unguided_DisplaceHarpoon.uasset"},
{0,"Displaced","BP_SYS_WEAP_ROCKET_Unguided_DisplaceHarpoon","","","10s","StatusEffectWarhead - ENEMY_GEN_VARIABLE","EStatusEffectCategory::CrowdControl, EStatusEffectCategory::DebuffAssist, EStatusEffectCategory::Debuff","Content/Blueprints/Systems/Subsystems/BP_SYS_WEAP_ROCKET_Unguided_DisplaceHarpoon.uasset"},
{0,"Displaced","BP_SYS_WEAP_TORP_13_AA_DisplaceMarker","","","15s","StatusEffectWarhead - ALLY_GEN_VARIABLE","","Content/Blueprints/Systems/Subsystems/BP_SYS_WEAP_TORP_13_AA_DisplaceMarker.uasset"},
{0,"Displaced","BP_SYS_WEAP_TORP_13_AA_DisplaceMarker","","","15s","StatusEffectWarhead1 - ENEMY_GEN_VARIABLE","EStatusEffectCategory::CrowdControl, EStatusEffectCategory::DebuffAssist","Content/Blueprints/Systems/Subsystems/BP_SYS_WEAP_TORP_13_AA_DisplaceMarker.uasset"},
{0,"Displaced","BP_SYS_WEAP_TORP_13_Agile_DisplaceMarker","","","15s","StatusEffectWarhead - ALLY_GEN_VARIABLE","","Content/Blueprints/Systems/Subsystems/BP_SYS_WEAP_TORP_13_Agile_DisplaceMarker.uasset"},
{0,"Displaced","BP_SYS_WEAP_TORP_13_Agile_DisplaceMarker","","","15s","StatusEffectWarhead1 - ENEMY_GEN_VARIABLE","EStatusEffectCategory::CrowdControl, EStatusEffectCategory::DebuffAssist","Content/Blueprints/Systems/Subsystems/BP_SYS_WEAP_TORP_13_Agile_DisplaceMarker.uasset"},
{0,"Displaced","BP_SYS_WEAP_TORP_13_Dragoon","","","15s","StatusEffectWarhead - ALLY_GEN_VARIABLE","","Content/Blueprints/Systems/Subsystems/BP_SYS_WEAP_TORP_13_Dragoon.uasset"},
{0,"Displaced","BP_SYS_WEAP_TORP_13_Dragoon","","","15s","StatusEffectWarhead - ENEMY_GEN_VARIABLE","EStatusEffectCategory::CrowdControl, EStatusEffectCategory::DebuffAssist","Content/Blueprints/Systems/Subsystems/BP_SYS_WEAP_TORP_13_Dragoon.uasset"},
{0,"Disruptor Armour Heal","BP_SYS_LNCHBAY_HEALDRONE_03","Disruptor Armour Heal","","2.5s","StatusEffectWarhead37B8A3D1411D39B69580F3A4792F4065","","Content/Blueprints/Systems/Subsystems/BP_SYS_LNCHBAY_HEALDRONE_03.uasset"},
{0,"Drain","BP_SYS_ABLTY_AoE_Pulse_DrainCharge+RechargeBoost","","","5s","StatusEffectWarhead_0","EStatusEffectCategory::EnergyDebuff, EStatusEffectCategory::DebuffAssist","Content/Blueprints/Systems/Subsystems/BP_SYS_ABLTY_AoE_Pulse_DrainCharge+RechargeBoost.uasset"},
{0,"Drain","BP_SYS_WEAP_PRJ_ENERGYDRAIN","","","3s","StatusEffectWarhead_489","EStatusEffectCategory::EnergyDebuff, EStatusEffectCategory::DebuffAssist","Content/Blueprints/Systems/Subsystems/BP_SYS_WEAP_PRJ_ENERGYDRAIN.uasset"},
{0,"Drain","BP_SYS_WEAP_TORP_06_Horus_BlackWidow","Drain Energy from ship","Electricity","5s","StatusEffectWarhead1AE3FD9E34863317DA58FA3B19C8DF75E","EStatusEffectCategory::DebuffAssist, EStatusEffectCategory::EnergyDebuff","Content/Blueprints/Systems/Subsystems/BP_SYS_WEAP_TORP_06_Horus_BlackWidow.uasset"},
{0,"Emplaced","BP_SYS_ABLTY_EMPLACEAOE_GLADIATOR_03","Damage to ships is reduced.","","","StatusEffectWarhead7A4548034F69D25943E3C9BF7E5AAB4A","","Content/Blueprints/Systems/Subsystems/BP_SYS_ABLTY_EMPLACEAOE_GLADIATOR_03.uasset"},
{0,"Emplaced","BP_SYS_ABLTY_EMPLACEAOE_GLADIATOR_ChargeMod","Damage to ships is reduced.","","","StatusEffectWarhead7A4548034F69D25943E3C9BF7E5AAB4A","","Content/Blueprints/Systems/Subsystems/BP_SYS_ABLTY_EMPLACEAOE_GLADIATOR_ChargeMod.uasset"},
{0,"Emplaced","BP_SYS_ABLTY_EMPLACEAOE_GLADIATOR_Duration","Damage to ships is reduced.","","","StatusEffectWarhead7A4548034F69D25943E3C9BF7E5AAB4A","","Content/Blueprints/Systems/Subsystems/BP_SYS_ABLTY_EMPLACEAOE_GLADIATOR_Duration.uasset"},
{0,"Emplaced","BP_SYS_ABLTY_PHALANX_FIRE_GLADIATOR","Damage to ships is reduced.","","","StatusEffectWarhead7A4548034F69D25943E3C9BF7E5AAB4A","","Content/Blueprints/Systems/Subsystems/BP_SYS_ABLTY_PHALANX_FIRE_GLADIATOR.uasset"},
{0,"Emplaced","BP_SYS_ABLTY_PHALANX_YAW_GLADIATOR","Damage to ships is reduced.","","","StatusEffectWarhead7A4548034F69D25943E3C9BF7E5AAB4A","","Content/Blueprints/Systems/Subsystems/BP_SYS_ABLTY_PHALANX_YAW_GLADIATOR.uasset"},
{0,"Empower Cannon","BP_SYS_AOE_EMPOWER_EXCANNON_WATCHMAN","","","","StatusEffectWarhead_0","EStatusEffectCategory::Buff","Content/Blueprints/Systems/Subsystems/BP_SYS_AOE_EMPOWER_EXCANNON_WATCHMAN.uasset"},
{0,"Energy Cost Decreased","BP_SYS_WEAP_HITS_Teather_Overseer","","","15s","StatusEffectWarhead2_GEN_VARIABLE","","Content/Blueprints/Systems/Subsystems/BP_SYS_WEAP_HITS_Teather_Overseer.uasset"},
{0,"Energy Cost Decreased","BP_SYS_WEAP_HITS_Teather_Overseer","Decreases energy cost","Shielded","15s","StatusEffectWarhead_GEN_VARIABLE","EStatusEffectCategory::Buff, EStatusEffectCategory::BuffAssist","Content/Blueprints/Systems/Subsystems/BP_SYS_WEAP_HITS_Teather_Overseer.uasset"},
{0,"Energy Drain","BP_SYS_LNCHBAY_ENERGYLEECHDRONE_01","","","5s","StatusEffectWarhead_2","","Content/Blueprints/Systems/Subsystems/BP_SYS_LNCHBAY_ENERGYLEECHDRONE_01.uasset"},
{0,"Energy Drain","BP_SYS_LNCHBAY_POWER_ENERGYLEECHDRONE","","","5s","StatusEffectWarhead_2","","Content/Blueprints/Systems/Subsystems/BP_SYS_LNCHBAY_POWER_ENERGYLEECHDRONE.uasset"},
{0,"Energy Drones","BP_SYS_LNCHBAY_ABSORB_DRONES_CENTURION","","","3s","StatusEffectWarhead_GEN_VARIABLE","EStatusEffectCategory::EnergyDebuff","Content/Blueprints/Systems/Subsystems/BP_SYS_LNCHBAY_ABSORB_DRONES_CENTURION.uasset"},
{0,"Energy Leeched","BP_SYS_ABLTY_AoE_EnergyLeechField","","","1s","StatusEffectWarhead_0","","Content/Blueprints/Systems/Subsystems/BP_SYS_ABLTY_AoE_EnergyLeechField.uasset"},
{0,"Energy Recharge","BP_SYS_AOE_RechargeField_Sentinel","Increases Energy Regen Rate","","1s","StatusEffectWarhead_83","EStatusEffectCategory::EnergyBuff, EStatusEffectCategory::BuffAssist","Content/Blueprints/Systems/AoE/BP_SYS_AOE_RechargeField_Sentinel.uasset"},
{0,"Energy Regen Disabled","BP_SYS_AOE_StaticField","","","1s","StatusEffectWarheadB147C80F4334D54C7C302E989843F044","EStatusEffectCategory::Debuff, EStatusEffectCategory::BuffAssist, EStatusEffectCategory::EnergyDebuff, EStatusEffectCategory::Buff","Content/Blueprints/Systems/AoE/BP_SYS_AOE_StaticField.uasset"},
{0,"Engine Boost","TestHitscanWeaponFlightBuff","All Movement AND Rotation Improved","","5s","StatusEffectWarhead_0","","Content/Blueprints/Systems/Subsystems/TestHitscanWeaponFlightBuff.uasset"},
{0,"Engine Disable","BP_SYS_WEAP_HITS_SR_MP_06_Utility_Disable_Shot_Colossus","All Movement AND Rotation disabled","Electricity","3s","StatusEffectWarhead0ED26EF3437CEA640C33359729595713","EStatusEffectCategory::Stun, EStatusEffectCategory::DebuffAssist, EStatusEffectCategory::Debuff","Content/Blueprints/Systems/Subsystems/BP_SYS_WEAP_HITS_SR_MP_06_Utility_Disable_Shot_Colossus.uasset"},
{0,"Engine Disabled","BP_SYS_ABLTY_AOE_DisableEngines_Superlifter","Engines Disabled","Electricity","8s","StatusEffectWarhead_2","EStatusEffectCategory::DisableAbility, EStatusEffectCategory::MovementImpairing, EStatusEffectCategory::DebuffAssist","Content/Blueprints/Systems/Subsystems/BP_SYS_ABLTY_AOE_DisableEngines_Superlifter.uasset"},
{0,"Engine Shutdown","BP_SYS_ABLTY_PRJ_DISABLE_DISRUPTOR","All Movement AND Rotation disabled","","3s","StatusEffectWarhead19A25C414C274B68571EB6AC97C119D9","EStatusEffectCategory::Stun, EStatusEffectCategory::DebuffAssist","Content/Blueprints/Systems/Subsystems/BP_SYS_ABLTY_PRJ_DISABLE_DISRUPTOR.uasset"},
{0,"Engine Shutdown","BP_SYS_WEAP_PRJ_LR_HD_Guardian","Ship slowed","Electricity","1.75s","StatusEffectWarhead_GEN_VARIABLE","EStatusEffectCategory::MovementImpairing, EStatusEffectCategory::DebuffAssist","Content/Blueprints/Systems/Subsystems/BP_SYS_WEAP_PRJ_LR_HD_Guardian.uasset"},
{0,"Enhance Heal","TestHitscanEnhanceHeal","Target will increase heal effectiveness by 35%","","4s","StatusEffectWarhead_0","","Content/Blueprints/Systems/Subsystems/TestHitscanEnhanceHeal.uasset"},
{0,"Environ Shielded","BP_SYS_ABLTY_SHIELDBARRICADE_Punisher","","","","StatusEffectWarhead_GEN_VARIABLE","","Content/Blueprints/Systems/Subsystems/BP_SYS_ABLTY_SHIELDBARRICADE_Punisher.uasset"},
{0,"Escalate","BP_SYS_WEAP_HITS_SR_MP_Ion_Scalpel","","","6s","StatusEffectWarhead_0","","Content/Blueprints/Systems/Subsystems/BP_SYS_WEAP_HITS_SR_MP_Ion_Scalpel.uasset"},
{0,"Escalate","BP_SYS_WEAP_HITS_Sunray_Beam","","","6s","StatusEffectWarhead_0","","Content/Blueprints/Systems/Subsystems/BP_SYS_WEAP_HITS_Sunray_Beam.uasset"},
{0,"Escalate","BP_SYS_WEAP_PRJ_MR_MD_01_ESCALATE_01","","","1.5s","StatusEffectWarhead_0","","Content/Blueprints/Systems/Subsystems/BP_SYS_WEAP_PRJ_MR_MD_01_ESCALATE_01.uasset"},
{0,"Flux","BP_SYS_WEAP_HITS_FluxBeam_Overseer","","","","StatusEffectWarhead54B2ACFB4B7BF669604D9B840C69DCD8","","Content/Blueprints/Systems/Subsystems/BP_SYS_WEAP_HITS_FluxBeam_Overseer.uasset"},
{0,"Flux","BP_SYS_WEAP_HITS_FluxBeam_Overseer_Rapid","","","1s","StatusEffectWarhead54B2ACFB4B7BF669604D9B840C69DCD8","","Content/Blueprints/Systems/Subsystems/BP_SYS_WEAP_HITS_FluxBeam_Overseer_Rapid.uasset"},
{0,"FTUEdisableall","BP_AOE_FTUE_DisableEverything","","","1s","EnablePrimaryWarhead_GEN_VARIABLE","","Content/Blueprints/Sectors/BP_AOE_FTUE_DisableEverything.uasset"},
{0,"FWDSTN_HealUpgrade_T1","BP_AOE_ForwardStation_CapZone_Upgrade","","","","StatusEffectWarhead_0","","Content/Blueprints/Maps/Conquest/Stations/ForwardStation/BP_AOE_ForwardStation_CapZone_Upgrade.uasset"},
{0,"FWDSTN_HealUpgrade_T1","BP_AOE_HomeBase_CapZoneHealUpgrade","","","","StatusEffectWarhead_0","","Content/Blueprints/Maps/Conquest/Stations/HomeBase/CapZone/BP_AOE_HomeBase_CapZoneHealUpgrade.uasset"},
{0,"FWDSTN_HealUpgrade_T1","BP_AOE_ThreeForAll_Upgrade","","","","StatusEffectWarhead_0","","Content/Blueprints/Maps/Conquest/Warp/BP_AOE_ThreeForAll_Upgrade.uasset"},
{0,"FWDSTN_HealUpgrade_T1","BP_AOE_Warp_Upgrade","","","","StatusEffectWarhead_0","","Content/Blueprints/Maps/Conquest/Warp/BP_AOE_Warp_Upgrade.uasset"},
{0,"FWDSTN_HealUpgrade_T1","BP_AOE_ZarekBase_Upgrade","","","","StatusEffectWarhead_0","","Content/Blueprints/Maps/FinalStand/ZarekBase/BP_AOE_ZarekBase_Upgrade.uasset"},
{0,"FWDSTN_HealUpgrade_T1","BP_FWD_STN_AOE_HEAL_UPGRADE_T1","","","","StatusEffectWarhead_0","","Content/Blueprints/Maps/ResourceMode/Stations/JumpStation/Cores/BP_FWD_STN_AOE_HEAL_UPGRADE_T1.uasset"},
{0,"FWDSTN_HealUpgrade_T2","BP_FWD_STN_AOE_HEAL_UPGRADE_T2","","","","StatusEffectWarhead_0","","Content/Blueprints/Maps/ResourceMode/Stations/JumpStation/Cores/BP_FWD_STN_AOE_HEAL_UPGRADE_T2.uasset"},
{0,"FWDSTN_StealthDetect_T1","BP_FWD_STN_AOE_DETECT_T1","","","","StatusEffectWarhead_0","","Content/Blueprints/Maps/ResourceMode/Stations/JumpStation/Cores/BP_FWD_STN_AOE_DETECT_T1.uasset"},
{0,"FWDSTN_StealthDetect_T2","BP_FWD_STN_AOE_DETECT_T2","","","","StatusEffectWarhead_0","","Content/Blueprints/Maps/ResourceMode/Stations/JumpStation/Cores/BP_FWD_STN_AOE_DETECT_T2.uasset"},
{0,"Gamma Spotted","BP_AOE_Detect_Gamma","","","","StatusEffectWarhead_0","","Content/Blueprints/Maps/ResourceMode/AOEs/BP_AOE_Detect_Gamma.uasset"},
{0,"Hangfired","BP_SYS_WEAP_TORP_06_HangFireMissiles_BlackWidow","Target will have all damage received increased by 20%","","12s","StatusEffectWarhead2_GEN_VARIABLE","EStatusEffectCategory::Stun, EStatusEffectCategory::DebuffAssist","Content/Blueprints/Systems/Subsystems/BP_SYS_WEAP_TORP_06_HangFireMissiles_BlackWidow.uasset"},
{0,"Harpooned","BP_SYS_WEAP_ROCKET_Unguided_Harpoon","","","15s","StatusEffectWarhead - ALLY_GEN_VARIABLE","EStatusEffectCategory::Buff","Content/Blueprints/Systems/Subsystems/BP_SYS_WEAP_ROCKET_Unguided_Harpoon.uasset"},
{0,"Harpooned","BP_SYS_WEAP_ROCKET_Unguided_Harpoon","","","15s","StatusEffectWarhead - ENEMY_GEN_VARIABLE","EStatusEffectCategory::CrowdControl, EStatusEffectCategory::DebuffAssist, EStatusEffectCategory::Debuff","Content/Blueprints/Systems/Subsystems/BP_SYS_WEAP_ROCKET_Unguided_Harpoon.uasset"},
{0,"Harpooned","BP_SYS_WEAP_TORP_10_AP_Harpoon","","","15s","StatusEffectWarhead_0","EStatusEffectCategory::CrowdControl, EStatusEffectCategory::DebuffAssist","Content/Blueprints/Systems/Subsystems/BP_SYS_WEAP_TORP_10_AP_Harpoon.uasset"},
{0,"Harpooned","BP_SYS_WEAP_TORP_10_Harpoon","","","15s","StatusEffectWarhead_0","EStatusEffectCategory::CrowdControl, EStatusEffectCategory::DebuffAssist","Content/Blueprints/Systems/Subsystems/BP_SYS_WEAP_TORP_10_Harpoon.uasset"},
{0,"Harpooned","BP_SYS_WEAP_TORP_10_Plasma_Harpoon","","","15s","StatusEffectWarhead_0","EStatusEffectCategory::CrowdControl, EStatusEffectCategory::DebuffAssist","Content/Blueprints/Systems/Subsystems/BP_SYS_WEAP_TORP_10_Plasma_Harpoon.uasset"},
{0,"Harpooned","BP_SYS_WEAP_TORP_10_Reinforced_Harpoon","","","7.5s","StatusEffectWarhead_0","EStatusEffectCategory::CrowdControl, EStatusEffectCategory::DebuffAssist","Content/Blueprints/Systems/Subsystems/BP_SYS_WEAP_TORP_10_Reinforced_Harpoon.uasset"},
{0,"Haste","BP_SYS_ABLTY_AOE_PulseField","Speed up allied ships","","15s","StatusEffectWarhead_0","EStatusEffectCategory::MovementBuff, EStatusEffectCategory::BuffAssist","Content/Blueprints/Systems/Subsystems/BP_SYS_ABLTY_AOE_PulseField.uasset"},
{0,"Heal Ballista","BP_SYS_WEAP_PRJ_MR_MD_08_Repair_Ballista_01","","","1.25s","StatusEffectWarhead0035DFA745250A9B1DE1B089E328E2E7","EStatusEffectCategory::BuffAssist","Content/Blueprints/Systems/Subsystems/BP_SYS_WEAP_PRJ_MR_MD_08_Repair_Ballista_01.uasset"},
{0,"Heal Impaired","BP_SYS_LNCHBAY_HEALBUBBLE","","","","StatusEffectWarhead_167","","Content/Blueprints/Systems/Subsystems/BP_SYS_LNCHBAY_HEALBUBBLE.uasset"},
{0,"Heal Supressed","BP_SYS_LNCHBAY_HEALSUPRESSDRONE_CARRIER_01","","","3s","StatusEffectWarhead_GEN_VARIABLE","EStatusEffectCategory::Debuff, EStatusEffectCategory::DebuffAssist","Content/Blueprints/Systems/Subsystems/BP_SYS_LNCHBAY_HEALSUPRESSDRONE_CARRIER_01.uasset"},
{0,"HealSuppress","BP_SYS_ABLTY_HITSCAN_BEAM_HealSuppress_Superlifter","","","10s","StatusEffectWarhead23FF741B4C1EE96B0E1F1D8D6AB535C0","EStatusEffectCategory::Debuff","Content/Blueprints/Systems/Subsystems/BP_SYS_ABLTY_HITSCAN_BEAM_HealSuppress_Superlifter.uasset"},
{0,"Heavy Detect Slow","HeavyDetectStunAbility_Disruptor","Ships become visible and uncloaked and slowed","","12s","StatusEffectWarhead_2","EStatusEffectCategory::MovementImpairing","Content/Blueprints/Systems/Subsystems/HeavyDetectStunAbility_Disruptor.uasset"},
{0,"HomeBase Bubble Detect","BP_AOE_BaseBubbleDetect","","","","StatusEffectWarhead_0","","Content/Blueprints/Maps/ResourceMode/AOEs/BP_AOE_BaseBubbleDetect.uasset"},
{0,"HomeBase HealUpgrade","BP_AOE_Heal_HomeBase","","","","StatusEffectWarhead_0","","Content/Blueprints/Maps/ResourceMode/AOEs/BP_AOE_Heal_HomeBase.uasset"},
{0,"HomeBaseAreaDetect","BP_HomeBaseAreaEffectDetect","","","1s","StatusEffectWarhead_3","","Content/Blueprints/BP_HomeBaseAreaEffectDetect.uasset"},
{0,"Impact Slow","BP_SYS_WEAP_TORP_16_SlowTorpedo01","","Electricity","4s","SlowEffect - Direct Hit_GEN_VARIABLE","EStatusEffectCategory::Slow, EStatusEffectCategory::Debuff, EStatusEffectCategory::DebuffAssist, EStatusEffectCategory::MovementImpairing, EStatusEffectCategory::CrowdControl","Content/Blueprints/Systems/Subsystems/BP_SYS_WEAP_TORP_16_SlowTorpedo01.uasset"},
{0,"Increased CD","BP_SYS_ABLTY_HITSCAN_COOLDOWNBEAM_01","Increases the cooldown of enemy loadout","","10s","StatusEffectWarhead_1","EStatusEffectCategory::Debuff","Content/Blueprints/Systems/Subsystems/BP_SYS_ABLTY_HITSCAN_COOLDOWNBEAM_01.uasset"},
{0,"Increasing Energy Usage","BP_SYS_LNCHBAY_IMPEDANCE_DRONES","","","5s","StatusEffectWarhead_2","","Content/Blueprints/Systems/Subsystems/BP_SYS_LNCHBAY_IMPEDANCE_DRONES.uasset"},
{0,"Ion Charge","BP_SYS_LNCHBAY_IONDRONE_01","","Electricity","23s","StatusEffectWarhead_217","EStatusEffectCategory::Debuff","Content/Blueprints/Systems/Subsystems/BP_SYS_LNCHBAY_IONDRONE_01.uasset"},
{0,"Ion Charge","BP_SYS_LNCHBAY_ION_ESCALATE_DRONE","","Electricity","20s","StatusEffectWarhead_217","EStatusEffectCategory::Debuff","Content/Blueprints/Systems/Subsystems/BP_SYS_LNCHBAY_ION_ESCALATE_DRONE.uasset"},
{0,"Ionized","BP_SYS_ABLTY_HITSCAN_INFILTRATOR_DEBUFF","","","15s","StatusEffectWarhead_0","EStatusEffectCategory::Stun","Content/Blueprints/Systems/Subsystems/BP_SYS_ABLTY_HITSCAN_INFILTRATOR_DEBUFF.uasset"},
{0,"Jamming","BP_SYS_ABLTY_EMP_JAMMING_01","Blocks map information for period","","6s","StatusEffectWarhead_2","EStatusEffectCategory::Debuff","Content/Blueprints/Systems/Subsystems/BP_SYS_ABLTY_EMP_JAMMING_01.uasset"},
{0,"Jamming","BP_SYS_ABLTY_ENCRYPTED_JAMMING_01","Blocks map information for period","","15s","StatusEffectWarhead_2","EStatusEffectCategory::Debuff","Content/Blueprints/Systems/Subsystems/BP_SYS_ABLTY_ENCRYPTED_JAMMING_01.uasset"},
{0,"Jamming","BP_SYS_ABLTY_JAMMING_01","Blocks map information for period","","10s","StatusEffectWarhead_2","EStatusEffectCategory::Debuff","Content/Blueprints/Systems/Subsystems/BP_SYS_ABLTY_JAMMING_01.uasset"},
{0,"Jamming","BP_SYS_ABLTY_JAMMING_PvETutorial","Blocks map information for period","","10s","StatusEffectWarhead_2","EStatusEffectCategory::Debuff","Content/Blueprints/Systems/Subsystems/BP_SYS_ABLTY_JAMMING_PvETutorial.uasset"},
{0,"Jump Home","BP_SYS_ENGINE_JUMPHOMEABILITY_01","Jump Home Penalty","","","StatusEffectWarhead_332","","Content/Blueprints/Systems/Subsystems/BP_SYS_ENGINE_JUMPHOMEABILITY_01.uasset"},
{0,"Jump Home","BP_SYS_ENGINE_JUMPHOMEABILITY_01_Aegis","Jump Home Penalty","","","StatusEffectWarhead_332","","Content/Blueprints/Systems/Subsystems/BP_SYS_ENGINE_JUMPHOMEABILITY_01_Aegis.uasset"},
{0,"Jump Home","BP_SYS_ENGINE_JUMPHOMEABILITY_01_AresDestroyer_01","Jump Home Penalty","","","StatusEffectWarhead_332","","Content/Blueprints/Systems/Subsystems/BP_SYS_ENGINE_JUMPHOMEABILITY_01_AresDestroyer_01.uasset"},
{0,"Jump Home","BP_SYS_ENGINE_JUMPHOMEABILITY_01_Centurion","Jump Home Penalty","","","StatusEffectWarhead_332","","Content/Blueprints/Systems/Subsystems/BP_SYS_ENGINE_JUMPHOMEABILITY_01_Centurion.uasset"},
{0,"Jump Home","BP_SYS_ENGINE_JUMPHOMEABILITY_01_CharonColossus_01","Jump Home Penalty","","","StatusEffectWarhead_332","","Content/Blueprints/Systems/Subsystems/BP_SYS_ENGINE_JUMPHOMEABILITY_01_CharonColossus_01.uasset"},
{0,"Jump Home","BP_SYS_ENGINE_JUMPHOMEABILITY_01_HEAVY","Jump Home Penalty","","","StatusEffectWarhead_332","","Content/Blueprints/Systems/Subsystems/BP_SYS_ENGINE_JUMPHOMEABILITY_01_HEAVY.uasset"},
{0,"Jump Home","BP_SYS_ENGINE_JUMPHOMEABILITY_01_HEAVY_PvETutorial","Jump Home Penalty","","","StatusEffectWarhead_332","","Content/Blueprints/Systems/Subsystems/BP_SYS_ENGINE_JUMPHOMEABILITY_01_HEAVY_PvETutorial.uasset"},
{0,"Jump Home","BP_SYS_ENGINE_JUMPHOMEABILITY_01_LEGENDARY","Jump Home Penalty","","","StatusEffectWarhead_332","","Content/Blueprints/Systems/Subsystems/BP_SYS_ENGINE_JUMPHOMEABILITY_01_LEGENDARY.uasset"},
{0,"Jump Home","BP_SYS_ENGINE_JUMPHOMEABILITY_01_LEGENDARY_HEAVY","Jump Home Penalty","","","StatusEffectWarhead_332","","Content/Blueprints/Systems/Subsystems/BP_SYS_ENGINE_JUMPHOMEABILITY_01_LEGENDARY_HEAVY.uasset"},
{0,"Jump Home","BP_SYS_ENGINE_JUMPHOMEABILITY_01_LEGENDARY_LIGHT","Jump Home Penalty","","","StatusEffectWarhead_332","","Content/Blueprints/Systems/Subsystems/BP_SYS_ENGINE_JUMPHOMEABILITY_01_LEGENDARY_LIGHT.uasset"},
{0,"Jump Home","BP_SYS_ENGINE_JUMPHOMEABILITY_01_LIGHT","Jump Home Penalty","","","StatusEffectWarhead_332","","Content/Blueprints/Systems/Subsystems/BP_SYS_ENGINE_JUMPHOMEABILITY_01_LIGHT.uasset"},
{0,"Jump Home","BP_SYS_ENGINE_JUMPHOMEABILITY_01_Punisher","Jump Home Penalty","","","StatusEffectWarhead_332","","Content/Blueprints/Systems/Subsystems/BP_SYS_ENGINE_JUMPHOMEABILITY_01_Punisher.uasset"},
{0,"Jump Home","BP_SYS_ENGINE_JUMPHOMEABILITY_01_Watchman_ToggleShield","Jump Home Penalty","","","StatusEffectWarhead_332","","Content/Blueprints/Systems/Subsystems/BP_SYS_ENGINE_JUMPHOMEABILITY_01_Watchman_ToggleShield.uasset"},
{0,"Jump Home","BP_SYS_ENGINE_JUMPHOMEABILITY_MID_SHP_ENFORCER_01","Jump Home Penalty","","","StatusEffectWarhead_332","","Content/Blueprints/Systems/Subsystems/BP_SYS_ENGINE_JUMPHOMEABILITY_MID_SHP_ENFORCER_01.uasset"},
{0,"Jump Home","BP_SYS_ENGINE_JUMPHOMEABILITY_SML_SHP_CORVETTE_01","Jump Home Penalty","","","StatusEffectWarhead_332","","Content/Blueprints/Systems/Subsystems/BP_SYS_ENGINE_JUMPHOMEABILITY_SML_SHP_CORVETTE_01.uasset"},
{0,"Jump Home","TestWarpHomeAbility","Jump Home Penalty","","","StatusEffectWarhead_332","","Content/Blueprints/Systems/Subsystems/TestWarpHomeAbility.uasset"},
{0,"Jump Point Generator","BP_SYS_ABLTY_PRJ_SPAWNBUOY_JUMPPOINT","","","10s","StatusEffectWarhead_0","","Content/Blueprints/Systems/Subsystems/BP_SYS_ABLTY_PRJ_SPAWNBUOY_JUMPPOINT.uasset"},
{0,"Jump Point Generator","BP_SYS_ABLTY_PRJ_SPAWNBUOY_RAPID_JUMPPOINT","","","6s","StatusEffectWarhead_0","","Content/Blueprints/Systems/Subsystems/BP_SYS_ABLTY_PRJ_SPAWNBUOY_RAPID_JUMPPOINT.uasset"},
{0,"Jumping","BP_SYS_ENGINE_JUMPABILITY_01","Jump penalty","","","StatusEffectWarhead_0","","Content/Blueprints/Systems/Subsystems/BP_SYS_ENGINE_JUMPABILITY_01.uasset"},
{0,"Jumping","BP_SYS_ENGINE_JUMPABILITY_MID_SHP_ENFORCER_01","Jump penalty","","","StatusEffectWarhead_0","","Content/Blueprints/Systems/Subsystems/BP_SYS_ENGINE_JUMPABILITY_MID_SHP_ENFORCER_01.uasset"},
{0,"Jumping","BP_SYS_ENGINE_MAGJUMPABILITY","Jump penalty","","","StatusEffectWarhead_0","","Content/Blueprints/Systems/Subsystems/BP_SYS_ENGINE_MAGJUMPABILITY.uasset"},
{0,"Jumping","TestJumpAbility","Jump penalty","","","StatusEffectWarhead_0","","Content/Blueprints/Systems/Subsystems/TestJumpAbility.uasset"},
{0,"JumpingDisabled","BP_AOE_FTUE_DisableJumpsAlly","","","2s","EnablePrimaryWarhead_GEN_VARIABLE","","Content/Blueprints/Sectors/BP_AOE_FTUE_DisableJumpsAlly.uasset"},
{0,"JumpSuppress","BP_AOE_JumpSupress_FTUE","","","","StatusEffectWarhead_0","","Content/Blueprints/Sectors/BP_AOE_JumpSupress_FTUE.uasset"},
{0,"JumpSuppress","BP_AOE_ReduceCooldowns_FTUE","","","","StatusEffectWarhead_0","","Content/Blueprints/Sectors/BP_AOE_ReduceCooldowns_FTUE.uasset"},
{0,"JumpSuppress","BP_AOE_ReduceJumpCooldowns_FTUE","","","","StatusEffectWarhead_0","","Content/Blueprints/Sectors/BP_AOE_ReduceJumpCooldowns_FTUE.uasset"},
{0,"JumpSuppress","BP_AOE_ReduceJumpCooldowns_FinalStand","","","","StatusEffectWarhead_0","","Content/Blueprints/Sectors/BP_AOE_ReduceJumpCooldowns_FinalStand.uasset"},
{0,"JumpSuppress","BP_AOE_RemoveEnergy_FTUE","","","","StatusEffectWarhead_0","","Content/Blueprints/Sectors/BP_AOE_RemoveEnergy_FTUE.uasset"},
{0,"Launching Nuke","BP_SYS_ABLTY_PRJ_SPAWNBUOY_DETECT_CHARGE","","","3s","StatusEffectWarhead_0","","Content/Blueprints/Systems/Subsystems/BP_SYS_ABLTY_PRJ_SPAWNBUOY_DETECT_CHARGE.uasset"},
{0,"Launching Nuke","BP_SYS_ABLTY_PRJ_SPAWNBUOY_FISSION_CHARGE","","","3s","StatusEffectWarhead_0","","Content/Blueprints/Systems/Subsystems/BP_SYS_ABLTY_PRJ_SPAWNBUOY_FISSION_CHARGE.uasset"},
{0,"Launching Nuke","BP_SYS_ABLTY_PRJ_SPAWNBUOY_GRAVITY_CHARGE","","","3s","StatusEffectWarhead_0","","Content/Blueprints/Systems/Subsystems/BP_SYS_ABLTY_PRJ_SPAWNBUOY_GRAVITY_CHARGE.uasset"},
{0,"Launching Nuke","BP_SYS_ABLTY_PRJ_SPAWNBUOY_NEUTRON_CHARGE","","","3s","StatusEffectWarhead18A95AFDB410C9AA8B982889E89993B57","","Content/Blueprints/Systems/Subsystems/BP_SYS_ABLTY_PRJ_SPAWNBUOY_NEUTRON_CHARGE.uasset"},
{0,"Launching Nuke","BP_SYS_ABLTY_PRJ_SPAWNBUOY_NUKE_BOMB","","","3s","StatusEffectWarhead_0","","Content/Blueprints/Systems/Subsystems/BP_SYS_ABLTY_PRJ_SPAWNBUOY_NUKE_BOMB.uasset"},
{0,"Launching Nuke","BP_SYS_ABLTY_PRJ_SPAWNBUOY_PULSAR_CHARGE_Basilisk","","","0.02s","StatusEffectWarhead_0","","Content/Blueprints/Systems/Subsystems/BP_SYS_ABLTY_PRJ_SPAWNBUOY_PULSAR_CHARGE_Basilisk.uasset"},
{0,"Leech","BP_SYS_ABLTY_HITSCAN_LEECHBEAMBURST_Persecutor","","","8s","StatusEffectWarhead4C0C13CD4E01BDE0D39C47A152F4CDA9","EStatusEffectCategory::Debuff, EStatusEffectCategory::DamageOverTime","Content/Blueprints/Systems/Subsystems/BP_SYS_ABLTY_HITSCAN_LEECHBEAMBURST_Persecutor.uasset"},
{0,"Leech","BP_SYS_ABLTY_HITSCAN_LEECHDRAIN_Persecutor","","","10s","StatusEffectWarhead4C0C13CD4E01BDE0D39C47A152F4CDA9","EStatusEffectCategory::Debuff, EStatusEffectCategory::DamageOverTime","Content/Blueprints/Systems/Subsystems/BP_SYS_ABLTY_HITSCAN_LEECHDRAIN_Persecutor.uasset"},
{0,"Leech","BP_SYS_WEAP_HITS_RadialLeechBeam","","","5s","StatusEffectWarhead_0","EStatusEffectCategory::Debuff, EStatusEffectCategory::DamageOverTime","Content/Blueprints/Systems/Subsystems/BP_SYS_WEAP_HITS_RadialLeechBeam.uasset"},
{0,"Leeched","BP_SYS_ABLTY_AoE_HealthLeechField","","","1s","StatusEffectWarhead_0","","Content/Blueprints/Systems/Subsystems/BP_SYS_ABLTY_AoE_HealthLeechField.uasset"},
{0,"Light Detect Slow","LightDetectStunAbility_Disruptor","Ships become visible and uncloaked and slowed","Electricity","10s","StatusEffectWarhead_2","EStatusEffectCategory::MovementImpairing, EStatusEffectCategory::DebuffAssist","Content/Blueprints/Systems/Subsystems/LightDetectStunAbility_Disruptor.uasset"},
{0,"Mark Target","BP_SYS_ABLTY_AOE_MarkTarget_01","10% damage increase","","10s","StatusEffectWarhead_2","EStatusEffectCategory::Stun, EStatusEffectCategory::DebuffAssist","Content/Blueprints/Systems/Subsystems/BP_SYS_ABLTY_AOE_MarkTarget_01.uasset"},
{0,"Mark Target","BP_SYS_WEAP_PRJ_MR_MD_10_Test_Cannon_Test","Target will have all damage received increased by 20%","","8s","StatusEffectWarhead1_GEN_VARIABLE","EStatusEffectCategory::Stun","Content/Blueprints/Systems/Subsystems/BP_SYS_WEAP_PRJ_MR_MD_10_Test_Cannon_Test.uasset"},
{0,"Mark Target","BP_SYS_WEAP_PRJ_MR_MD_11_AntiMaterialCannon_Centurion","Target will have all damage received increased by 20%","","15s","StatusEffectWarhead_GEN_VARIABLE","EStatusEffectCategory::DebuffAssist, EStatusEffectCategory::Debuff","Content/Blueprints/Systems/Subsystems/BP_SYS_WEAP_PRJ_MR_MD_11_AntiMaterialCannon_Centurion.uasset"},
{0,"Mark Target","TestHitscanMarkTarget","Target will have all damage received increased by 20%","","5s","StatusEffectWarhead_0","EStatusEffectCategory::DebuffAssist, EStatusEffectCategory::Debuff","Content/Blueprints/Systems/Subsystems/TestHitscanMarkTarget.uasset"},
{0,"Marked","BP_SYS_AOE_CombatField","Target will have damage received increased","","","StatusEffectWarhead_GEN_VARIABLE","","Content/Blueprints/Systems/AoE/BP_SYS_AOE_CombatField.uasset"},
{0,"Missile Disable","BP_SYS_WEAP_MSSLE_14_Concussion_BlackWidow","","","5s","StatusEffectWarhead141E01D0497DCE51B006E5910A6F49DC","","Content/Blueprints/Systems/Subsystems/BP_SYS_WEAP_MSSLE_14_Concussion_BlackWidow.uasset"},
{0,"Missile Disable","BP_SYS_WEAP_MSSLE_14_Merlin_BlackWidow","","","5s","StatusEffectWarhead141E01D0497DCE51B006E5910A6F49DC","","Content/Blueprints/Systems/Subsystems/BP_SYS_WEAP_MSSLE_14_Merlin_BlackWidow.uasset"},
{0,"Missile Disable","BP_SYS_WEAP_TORP_06_HangFireMissiles_BlackWidow","","","5s","StatusEffectWarhead9FC4CA874EC4BA28872D17B4CC7E5309","","Content/Blueprints/Systems/Subsystems/BP_SYS_WEAP_TORP_06_HangFireMissiles_BlackWidow.uasset"},
{0,"Missile Disable","BP_SYS_WEAP_TORP_06_Horus_BlackWidow","","","5s","StatusEffectWarhead9FC4CA874EC4BA28872D17B4CC7E5309","","Content/Blueprints/Systems/Subsystems/BP_SYS_WEAP_TORP_06_Horus_BlackWidow.uasset"},
{0,"Missile Disable","BP_SYS_WEAP_TORP_06_Plasma_BlackWidow","","","5s","StatusEffectWarhead9FC4CA874EC4BA28872D17B4CC7E5309","","Content/Blueprints/Systems/Subsystems/BP_SYS_WEAP_TORP_06_Plasma_BlackWidow.uasset"},
{0,"Missile Disable","BP_SYS_WEAP_TORP_06_SlowMissiles_BlackWidow","","","5s","StatusEffectWarhead9FC4CA874EC4BA28872D17B4CC7E5309","","Content/Blueprints/Systems/Subsystems/BP_SYS_WEAP_TORP_06_SlowMissiles_BlackWidow.uasset"},
{0,"Mobility Suppressed","BP_SYS_ABLTY_AOE_BlinkSuppression","Suppresses movement buff functionality","Electricity","10s","StatusEffectWarhead_2","EStatusEffectCategory::DisableAbility, EStatusEffectCategory::MovementImpairing","Content/Blueprints/Systems/Subsystems/BP_SYS_ABLTY_AOE_BlinkSuppression.uasset"},
{0,"Mobility Suppressed","BP_SYS_ABLTY_AOE_BlinkSuppression_Guardian","Suppresses movement buff functionality","","10s","StatusEffectWarhead_2","EStatusEffectCategory::DisableAbility, EStatusEffectCategory::MovementImpairing","Content/Blueprints/Systems/Subsystems/BP_SYS_ABLTY_AOE_BlinkSuppression_Guardian.uasset"},
{0,"Mobility Suppressed","BP_SYS_ABLTY_AOE_LightBlinkSuppression","Suppresses movement buff functionality","Electricity","7.5s","StatusEffectWarhead_2","EStatusEffectCategory::DisableAbility, EStatusEffectCategory::MovementImpairing","Content/Blueprints/Systems/Subsystems/BP_SYS_ABLTY_AOE_LightBlinkSuppression.uasset"},
{0,"Mobility Suppressed","BP_SYS_LNCHBAY_MOVESUPRESSDRONE_CARRIER","Suppresses movement buff functionality","Electricity","3s","StatusEffectWarhead_GEN_VARIABLE","EStatusEffectCategory::DisableAbility, EStatusEffectCategory::MovementImpairing, EStatusEffectCategory::DebuffAssist, EStatusEffectCategory::Debuff","Content/Blueprints/Systems/Subsystems/BP_SYS_LNCHBAY_MOVESUPRESSDRONE_CARRIER.uasset"},
{0,"Negative Persistence","BP_SYS_WEAP_TORP_14_DurationTorpedo","","Plasma","5s","INCREASE ENEMY DEBUFFS - StatusEffectWarhead_GEN_VARIABLE","","Content/Blueprints/Systems/Subsystems/BP_SYS_WEAP_TORP_14_DurationTorpedo.uasset"},
{0,"NO JUMP!","BP_AOE_XmasBotNoJumpSpotted","","","2s","SecretStatusEffectWarhead_GEN_VARIABLE","","Content/Blueprints/Sectors/BP_AOE_XmasBotNoJumpSpotted.uasset"},
{0,"NoCloakMan","BP_AOE_Detect_BeaconXmasBot","","","","StatusEffectWarhead_0","","Content/Blueprints/Stations/Satellites/Beacon/BP_AOE_Detect_BeaconXmasBot.uasset"},
{0,"OFFLINE TESTS","TestAreaEffectZone","","","","StatusEffectWarheadA34993BC47E4989B9A23899D7AADA130","","Content/Blueprints/TestAreaEffectZone.uasset"},
{0,"Oppressed","BP_SYS_ABLTY_AOE_EnergyBlast","Leeches Energy and Health","","10s","StatusEffectWarhead10E4C5A546B6D774F03D30809147445C","EStatusEffectCategory::DisableAbility, EStatusEffectCategory::MovementImpairing, EStatusEffectCategory::DebuffAssist","Content/Blueprints/Systems/Subsystems/BP_SYS_ABLTY_AOE_EnergyBlast.uasset"},
{0,"Oppressed","BP_SYS_ABLTY_AOE_EnergyBlast","Leeches Energy and Health","","10s","StatusEffectWarhead_2","EStatusEffectCategory::DisableAbility, EStatusEffectCategory::MovementImpairing, EStatusEffectCategory::DebuffAssist","Content/Blueprints/Systems/Subsystems/BP_SYS_ABLTY_AOE_EnergyBlast.uasset"},
{0,"Overdrive Engaged","BP_SYS_ABLTY_BOOST_Centurion","","","","StatusEffectWarhead_1139","EStatusEffectCategory::MovementBuff, EStatusEffectCategory::Buff, EStatusEffectCategory::Boost","Content/Blueprints/Systems/Subsystems/BP_SYS_ABLTY_BOOST_Centurion.uasset"},
{0,"Overdrive Engaged","BP_SYS_ABLTY_OVERDRIVE_Executioner","","","","StatusEffectWarhead_1139","EStatusEffectCategory::MovementBuff, EStatusEffectCategory::Buff, EStatusEffectCategory::Boost","Content/Blueprints/Systems/Subsystems/BP_SYS_ABLTY_OVERDRIVE_Executioner.uasset"},
{0,"Overloading Core","BP_SYS_ABLTY_ENERGY_OVERLOAD_CENTURION_01","Deactivates the target abilities during a specific amount of time","","10s","StatusEffectWarhead1_GEN_VARIABLE","","Content/Blueprints/Systems/Subsystems/BP_SYS_ABLTY_ENERGY_OVERLOAD_CENTURION_01.uasset"},
{0,"Plasma","BP_SYS_ABLTY_PRJ_SPAWNBUOY_FISSION_CHARGE","","Plasma","6s","StatusEffectWarhead1_GEN_VARIABLE","EStatusEffectCategory::DamageOverTime, EStatusEffectCategory::Debuff","Content/Blueprints/Systems/Subsystems/BP_SYS_ABLTY_PRJ_SPAWNBUOY_FISSION_CHARGE.uasset"},
{0,"Plasma","BP_SYS_AOE_Gladiator_Fusionmine","","","5s","StatusEffectWarheadCD2AE8C44309AE685C458B8BD38B711A","EStatusEffectCategory::Debuff, EStatusEffectCategory::DamageOverTime","Content/Blueprints/Systems/AoE/BP_SYS_AOE_Gladiator_Fusionmine.uasset"},
{0,"Plasma","BP_SYS_AOE_PlasmaField","","Plasma","0.25s","StatusEffectWarhead_GEN_VARIABLE","EStatusEffectCategory::DamageOverTime, EStatusEffectCategory::Debuff","Content/Blueprints/Systems/AoE/BP_SYS_AOE_PlasmaField.uasset"},
{0,"Plasma","BP_SYS_AOE_PlasmaOrbBuoy1_Punisher","","Plasma","8s","StatusEffectWarhead_GEN_VARIABLE","EStatusEffectCategory::DamageOverTime, EStatusEffectCategory::Debuff","Content/Blueprints/Systems/AoE/BP_SYS_AOE_PlasmaOrbBuoy1_Punisher.uasset"},
{0,"Plasma","BP_SYS_LNCHBAY_BOMBERS_Plasma_Carrier","","Plasma","2.5s","StatusEffectWarhead_GEN_VARIABLE","EStatusEffectCategory::DamageOverTime","Content/Blueprints/Systems/Subsystems/BP_SYS_LNCHBAY_BOMBERS_Plasma_Carrier.uasset"},
{0,"Plasma","BP_SYS_LNCHBAY_BOMBERS_Torpedo_Carrier","","Plasma","10s","StatusEffectWarhead_GEN_VARIABLE","EStatusEffectCategory::DamageOverTime","Content/Blueprints/Systems/Subsystems/BP_SYS_LNCHBAY_BOMBERS_Torpedo_Carrier.uasset"},
{0,"Plasma","BP_SYS_LNCHBAY_PLASMA_FIGHTERS_04_Carrier","","","30s","StatusEffectWarhead_0","","Content/Blueprints/Systems/Subsystems/BP_SYS_LNCHBAY_PLASMA_FIGHTERS_04_Carrier.uasset"},
{0,"Plasma","BP_SYS_LNCHBAY_SWARMDRONE_PLASMA_Reaper","Damage over Time","","5s","StatusEffectWarhead_0","","Content/Blueprints/Systems/Subsystems/BP_SYS_LNCHBAY_SWARMDRONE_PLASMA_Reaper.uasset"},
{0,"Plasma","BP_SYS_WEAP_HITS_Ionized_Fusion_Beam","","Plasma","10s","StatusEffectWarheadD1FA6C1246C4987E4CE05BB6B4488144","EStatusEffectCategory::Debuff, EStatusEffectCategory::DamageOverTime","Content/Blueprints/Systems/Subsystems/BP_SYS_WEAP_HITS_Ionized_Fusion_Beam.uasset"},
{0,"Plasma","BP_SYS_WEAP_HITS_MD_MR_Venturer_Light_Mining","","Plasma","2s","StatusEffectWarhead_GEN_VARIABLE","EStatusEffectCategory::DamageOverTime, EStatusEffectCategory::Debuff","Content/Blueprints/Systems/Subsystems/BP_SYS_WEAP_HITS_MD_MR_Venturer_Light_Mining.uasset"},
{0,"Plasma","BP_SYS_WEAP_HITS_Plasma_Beam_Raider_04","","Plasma","2s","StatusEffectWarhead_GEN_VARIABLE","EStatusEffectCategory::DamageOverTime, EStatusEffectCategory::Debuff","Content/Blueprints/Systems/Subsystems/BP_SYS_WEAP_HITS_Plasma_Beam_Raider_04.uasset"},
{0,"Plasma","BP_SYS_WEAP_IonFlamer","","Plasma","3s","StatusEffectWarhead_0","EStatusEffectCategory::DamageOverTime, EStatusEffectCategory::Debuff","Content/Blueprints/Systems/Subsystems/BP_SYS_WEAP_IonFlamer.uasset"},
{0,"Plasma","BP_SYS_WEAP_MSSLE_13_Falcon","","Plasma","3s","StatusEffectWarhead_2","EStatusEffectCategory::DamageOverTime, EStatusEffectCategory::Debuff","Content/Blueprints/Systems/Subsystems/BP_SYS_WEAP_MSSLE_13_Falcon.uasset"},
{0,"Plasma","BP_SYS_WEAP_MSSLE_13_Falcon_Ion","","Plasma","4s","StatusEffectWarhead_2","EStatusEffectCategory::DamageOverTime, EStatusEffectCategory::Debuff","Content/Blueprints/Systems/Subsystems/BP_SYS_WEAP_MSSLE_13_Falcon_Ion.uasset"},
{0,"Plasma","BP_SYS_WEAP_MSSLE_13_Falcon_Kinetic","","Plasma","2s","StatusEffectWarhead_2","EStatusEffectCategory::DamageOverTime, EStatusEffectCategory::Debuff","Content/Blueprints/Systems/Subsystems/BP_SYS_WEAP_MSSLE_13_Falcon_Kinetic.uasset"},
{0,"Plasma","BP_SYS_WEAP_MSSLE_19_Interceptor_Plasma","","Plasma","5s","StatusEffectWarhead7DEA704C4938EC93FA2C3EA367AA2054","EStatusEffectCategory::DamageOverTime","Content/Blueprints/Systems/Subsystems/BP_SYS_WEAP_MSSLE_19_Interceptor_Plasma.uasset"},
{0,"Plasma","BP_SYS_WEAP_PRJ_AREA_GravityNuke_Plasma_Pioneer","","Plasma","5s","StatusEffectWarhead72F8B8B14C42F4E0BB6DAB97318C4522","EStatusEffectCategory::Debuff, EStatusEffectCategory::DamageOverTime","Content/Blueprints/Systems/Subsystems/BP_SYS_WEAP_PRJ_AREA_GravityNuke_Plasma_Pioneer.uasset"},
{0,"Plasma","BP_SYS_WEAP_PRJ_LR_HD_01_Particle_Accelerator","","","10s","StatusEffectWarhead_3","","Content/Blueprints/Systems/Subsystems/BP_SYS_WEAP_PRJ_LR_HD_01_Particle_Accelerator.uasset"},
{0,"Plasma","BP_SYS_WEAP_PRJ_LR_Interceptor_Gauss_Plasma_Driver","","Plasma","10s","StatusEffectWarheadCFBB14964338DB8B771FFDA03D8001BD","EStatusEffectCategory::Debuff, EStatusEffectCategory::DamageOverTime","Content/Blueprints/Systems/Subsystems/BP_SYS_WEAP_PRJ_LR_Interceptor_Gauss_Plasma_Driver.uasset"},
{0,"Plasma","BP_SYS_WEAP_PRJ_LR_Interceptor_Gauss_Tac_Driver","","Plasma","3s","StatusEffectWarheadCFBB14964338DB8B771FFDA03D8001BD","EStatusEffectCategory::Debuff, EStatusEffectCategory::DamageOverTime","Content/Blueprints/Systems/Subsystems/BP_SYS_WEAP_PRJ_LR_Interceptor_Gauss_Tac_Driver.uasset"},
{0,"Plasma","BP_SYS_WEAP_PRJ_LR_Interceptor_Railgun_test","","Plasma","5s","StatusEffectWarheadCFBB14964338DB8B771FFDA03D8001BD","EStatusEffectCategory::Debuff, EStatusEffectCategory::DamageOverTime","Content/Blueprints/Systems/Subsystems/BP_SYS_WEAP_PRJ_LR_Interceptor_Railgun_test.uasset"},
{0,"Plasma","BP_SYS_WEAP_PRJ_MR_MD_01_Punisher","","Plasma","3s","StatusEffectWarhead_GEN_VARIABLE","EStatusEffectCategory::Debuff, EStatusEffectCategory::DamageOverTime","Content/Blueprints/Systems/Subsystems/BP_SYS_WEAP_PRJ_MR_MD_01_Punisher.uasset"},
{0,"Plasma","BP_SYS_WEAP_PRJ_MR_MD_06_Plasma_Rail_Repeater_Persecutor1","","Plasma","1.5s","StatusEffectWarhead_GEN_VARIABLE","EStatusEffectCategory::DamageOverTime, EStatusEffectCategory::Debuff","Content/Blueprints/Systems/Subsystems/BP_SYS_WEAP_PRJ_MR_MD_06_Plasma_Rail_Repeater_Persecutor1.uasset"},
{0,"Plasma","BP_SYS_WEAP_PRJ_MR_MD_07_Plasma_Cannon_Basilisk","","Plasma","2.5s","StatusEffectWarhead338AD268467223B1742B1E8B1C9D08E2","EStatusEffectCategory::DamageOverTime, EStatusEffectCategory::Debuff","Content/Blueprints/Systems/Subsystems/BP_SYS_WEAP_PRJ_MR_MD_07_Plasma_Cannon_Basilisk.uasset"},
{0,"Plasma","BP_SYS_WEAP_PRJ_MR_MD_07_Plasma_Sabot_Cannon_Basilisk","","Plasma","1.6s","StatusEffectWarhead338AD268467223B1742B1E8B1C9D08E2","EStatusEffectCategory::DamageOverTime, EStatusEffectCategory::Debuff","Content/Blueprints/Systems/Subsystems/BP_SYS_WEAP_PRJ_MR_MD_07_Plasma_Sabot_Cannon_Basilisk.uasset"},
{0,"Plasma","BP_SYS_WEAP_PRJ_MR_MD_08_Repair_Ballista_01","","Plasma","1s","StatusEffectWarhead1B3F95BCF468A3943493884BA9B1ED588","EStatusEffectCategory::DamageOverTime, EStatusEffectCategory::DebuffAssist","Content/Blueprints/Systems/Subsystems/BP_SYS_WEAP_PRJ_MR_MD_08_Repair_Ballista_01.uasset"},
{0,"Plasma","BP_SYS_WEAP_RCKT_QUAD2","","","5s","StatusEffectWarhead_0","EStatusEffectCategory::DamageOverTime, EStatusEffectCategory::Debuff","Content/Blueprints/Systems/Subsystems/BP_SYS_WEAP_RCKT_QUAD2.uasset"},
{0,"Plasma","BP_SYS_WEAP_TORP_06_Plasma_BlackWidow","","Plasma","3s","StatusEffectWarhead2AE325A304D3B6C6850945AB8F08FBA14","EStatusEffectCategory::DamageOverTime, EStatusEffectCategory::Debuff, EStatusEffectCategory::DebuffAssist","Content/Blueprints/Systems/Subsystems/BP_SYS_WEAP_TORP_06_Plasma_BlackWidow.uasset"},
{0,"Plasma","BP_SYS_WEAP_TORP_09_Osprey","","Plasma","10s","StatusEffectWarhead_0","EStatusEffectCategory::DamageOverTime, EStatusEffectCategory::Debuff","Content/Blueprints/Systems/Subsystems/BP_SYS_WEAP_TORP_09_Osprey.uasset"},
{0,"Plasma","BP_SYS_WEAP_TORP_09_Osprey_Kinetic","","Plasma","12s","StatusEffectWarhead_0","EStatusEffectCategory::DamageOverTime, EStatusEffectCategory::Debuff","Content/Blueprints/Systems/Subsystems/BP_SYS_WEAP_TORP_09_Osprey_Kinetic.uasset"},
{0,"Plasma","BP_SYS_WEAP_TORP_09_Osprey_Plasma","","Plasma","11s","StatusEffectWarhead_0","EStatusEffectCategory::DamageOverTime, EStatusEffectCategory::Debuff","Content/Blueprints/Systems/Subsystems/BP_SYS_WEAP_TORP_09_Osprey_Plasma.uasset"},
{0,"Plasma","BP_SYS_WEAP_TORP_10_Plasma_Harpoon","","","15s","StatusEffectWarhead_1","","Content/Blueprints/Systems/Subsystems/BP_SYS_WEAP_TORP_10_Plasma_Harpoon.uasset"},
{0,"Plasma","BP_SYS_WEAP_WatchmanFlamer","","Plasma","3s","StatusEffectWarhead_0","EStatusEffectCategory::DamageOverTime, EStatusEffectCategory::Debuff","Content/Blueprints/Systems/Subsystems/BP_SYS_WEAP_WatchmanFlamer.uasset"},
{0,"Plasma Drones","BP_SYS_LNCHBAY_SWARMDRONE_PLASMA","Damage over Time","Plasma","5s","StatusEffectWarhead_0","EStatusEffectCategory::DamageOverTime, EStatusEffectCategory::Debuff","Content/Blueprints/Systems/Subsystems/BP_SYS_LNCHBAY_SWARMDRONE_PLASMA.uasset"},
{0,"Plasma Field","BP_SYS_ABLTY_PlasmaShield","Damage to ships while within","Shielded","","StatusEffectWarhead_691","","Content/Blueprints/Systems/Subsystems/BP_SYS_ABLTY_PlasmaShield.uasset"},
{0,"Point Defense Disable","BP_SYS_ABLTY_HITSCAN_PD-DISABLE_Furion","","","0.2s","StatusEffectWarhead4C0C13CD4E01BDE0D39C47A152F4CDA9","EStatusEffectCategory::Debuff, EStatusEffectCategory::DisableAbility","Content/Blueprints/Systems/Subsystems/BP_SYS_ABLTY_HITSCAN_PD-DISABLE_Furion.uasset"},
{0,"Positive Persistence","BP_SYS_WEAP_TORP_14_DurationTorpedo","","","5s","INCREASE ALLY BUFFS - StatusEffectWarhead_GEN_VARIABLE","","Content/Blueprints/Systems/Subsystems/BP_SYS_WEAP_TORP_14_DurationTorpedo.uasset"},
{0,"PostJump","BP_SYS_ENGINE_JUMPABILITY_01","","","6s","Post Jump Status Effect_GEN_VARIABLE","EStatusEffectCategory::MovementBuff, EStatusEffectCategory::Buff, EStatusEffectCategory::Boost","Content/Blueprints/Systems/Subsystems/BP_SYS_ENGINE_JUMPABILITY_01.uasset"},
{0,"PostJump","BP_SYS_ENGINE_JUMPABILITY_MID_SHP_ENFORCER_01","","","6s","Post Jump Effect_GEN_VARIABLE","EStatusEffectCategory::MovementBuff, EStatusEffectCategory::Buff, EStatusEffectCategory::Boost","Content/Blueprints/Systems/Subsystems/BP_SYS_ENGINE_JUMPABILITY_MID_SHP_ENFORCER_01.uasset"},
{0,"PostJump","BP_SYS_ENGINE_MAGJUMPABILITY","","","6s","Post Jump Status Effect_GEN_VARIABLE","EStatusEffectCategory::MovementBuff, EStatusEffectCategory::Buff, EStatusEffectCategory::Boost","Content/Blueprints/Systems/Subsystems/BP_SYS_ENGINE_MAGJUMPABILITY.uasset"},
{0,"PostJumpHome","BP_SYS_ENGINE_JUMPHOMEABILITY_01","","","6s","Post Jump Status Effect_GEN_VARIABLE","EStatusEffectCategory::MovementBuff, EStatusEffectCategory::Buff, EStatusEffectCategory::Boost","Content/Blueprints/Systems/Subsystems/BP_SYS_ENGINE_JUMPHOMEABILITY_01.uasset"},
{0,"PostJumpHome","BP_SYS_ENGINE_JUMPHOMEABILITY_01_Aegis","","","6s","Post Jump Status Effect_GEN_VARIABLE","EStatusEffectCategory::MovementBuff, EStatusEffectCategory::Buff, EStatusEffectCategory::Boost","Content/Blueprints/Systems/Subsystems/BP_SYS_ENGINE_JUMPHOMEABILITY_01_Aegis.uasset"},
{0,"PostJumpHome","BP_SYS_ENGINE_JUMPHOMEABILITY_01_AresDestroyer_01","","","6s","Post Jump Effect_GEN_VARIABLE","EStatusEffectCategory::MovementBuff, EStatusEffectCategory::Buff, EStatusEffectCategory::Boost","Content/Blueprints/Systems/Subsystems/BP_SYS_ENGINE_JUMPHOMEABILITY_01_AresDestroyer_01.uasset"},
{0,"PostJumpHome","BP_SYS_ENGINE_JUMPHOMEABILITY_01_Centurion","","","6s","Post Jump Status Effect_GEN_VARIABLE","EStatusEffectCategory::MovementBuff, EStatusEffectCategory::Buff, EStatusEffectCategory::Boost","Content/Blueprints/Systems/Subsystems/BP_SYS_ENGINE_JUMPHOMEABILITY_01_Centurion.uasset"},
{0,"PostJumpHome","BP_SYS_ENGINE_JUMPHOMEABILITY_01_CharonColossus_01","","","6s","Post Jump Effect_GEN_VARIABLE","EStatusEffectCategory::MovementBuff, EStatusEffectCategory::Buff, EStatusEffectCategory::Boost","Content/Blueprints/Systems/Subsystems/BP_SYS_ENGINE_JUMPHOMEABILITY_01_CharonColossus_01.uasset"},
{0,"PostJumpHome","BP_SYS_ENGINE_JUMPHOMEABILITY_01_HEAVY","","","6s","Post Jump Status Effect_GEN_VARIABLE","EStatusEffectCategory::MovementBuff, EStatusEffectCategory::Buff, EStatusEffectCategory::Boost","Content/Blueprints/Systems/Subsystems/BP_SYS_ENGINE_JUMPHOMEABILITY_01_HEAVY.uasset"},
{0,"PostJumpHome","BP_SYS_ENGINE_JUMPHOMEABILITY_01_HEAVY_PvETutorial","","","6s","Post Jump Status Effect_GEN_VARIABLE","EStatusEffectCategory::MovementBuff, EStatusEffectCategory::Buff, EStatusEffectCategory::Boost","Content/Blueprints/Systems/Subsystems/BP_SYS_ENGINE_JUMPHOMEABILITY_01_HEAVY_PvETutorial.uasset"},
{0,"PostJumpHome","BP_SYS_ENGINE_JUMPHOMEABILITY_01_LEGENDARY","","","6s","Post Jump Effect_GEN_VARIABLE","EStatusEffectCategory::MovementBuff, EStatusEffectCategory::Buff, EStatusEffectCategory::Boost","Content/Blueprints/Systems/Subsystems/BP_SYS_ENGINE_JUMPHOMEABILITY_01_LEGENDARY.uasset"},
{0,"PostJumpHome","BP_SYS_ENGINE_JUMPHOMEABILITY_01_LEGENDARY_HEAVY","","","6s","Post Jump Effect_GEN_VARIABLE","EStatusEffectCategory::MovementBuff, EStatusEffectCategory::Buff, EStatusEffectCategory::Boost","Content/Blueprints/Systems/Subsystems/BP_SYS_ENGINE_JUMPHOMEABILITY_01_LEGENDARY_HEAVY.uasset"},
{0,"PostJumpHome","BP_SYS_ENGINE_JUMPHOMEABILITY_01_LEGENDARY_LIGHT","","","6s","Post Jump Effect_GEN_VARIABLE","EStatusEffectCategory::MovementBuff, EStatusEffectCategory::Buff, EStatusEffectCategory::Boost","Content/Blueprints/Systems/Subsystems/BP_SYS_ENGINE_JUMPHOMEABILITY_01_LEGENDARY_LIGHT.uasset"},
{0,"PostJumpHome","BP_SYS_ENGINE_JUMPHOMEABILITY_01_LIGHT","","","6s","Post Jump Status Effect_GEN_VARIABLE","EStatusEffectCategory::MovementBuff, EStatusEffectCategory::Buff, EStatusEffectCategory::Boost","Content/Blueprints/Systems/Subsystems/BP_SYS_ENGINE_JUMPHOMEABILITY_01_LIGHT.uasset"},
{0,"PostJumpHome","BP_SYS_ENGINE_JUMPHOMEABILITY_01_Punisher","","","6s","Post Jump Status Effect_GEN_VARIABLE","EStatusEffectCategory::MovementBuff, EStatusEffectCategory::Buff, EStatusEffectCategory::Boost","Content/Blueprints/Systems/Subsystems/BP_SYS_ENGINE_JUMPHOMEABILITY_01_Punisher.uasset"},
{0,"PostJumpHome","BP_SYS_ENGINE_JUMPHOMEABILITY_01_Watchman_ToggleShield","","","6s","Post Jump Status Effect_GEN_VARIABLE","EStatusEffectCategory::MovementBuff, EStatusEffectCategory::Buff, EStatusEffectCategory::Boost","Content/Blueprints/Systems/Subsystems/BP_SYS_ENGINE_JUMPHOMEABILITY_01_Watchman_ToggleShield.uasset"},
{0,"PostJumpHome","BP_SYS_ENGINE_JUMPHOMEABILITY_MID_SHP_ENFORCER_01","","","6s","Post Jump Effect_GEN_VARIABLE","EStatusEffectCategory::MovementBuff, EStatusEffectCategory::Buff, EStatusEffectCategory::Boost","Content/Blueprints/Systems/Subsystems/BP_SYS_ENGINE_JUMPHOMEABILITY_MID_SHP_ENFORCER_01.uasset"},
{0,"PostJumpHome","BP_SYS_ENGINE_JUMPHOMEABILITY_SML_SHP_CORVETTE_01","","","6s","Post Jump Effect_GEN_VARIABLE","EStatusEffectCategory::MovementBuff, EStatusEffectCategory::Buff, EStatusEffectCategory::Boost","Content/Blueprints/Systems/Subsystems/BP_SYS_ENGINE_JUMPHOMEABILITY_SML_SHP_CORVETTE_01.uasset"},
{0,"Propulsion Boost","BP_SYS_AOE_PropulsionArena_Sentinel","","","1s","StatusEffectWarheadB147C80F4334D54C7C302E989843F044","EStatusEffectCategory::MovementBuff, EStatusEffectCategory::Buff, EStatusEffectCategory::Boost, EStatusEffectCategory::BuffAssist","Content/Blueprints/Systems/AoE/BP_SYS_AOE_PropulsionArena_Sentinel.uasset"},
{0,"Propulsion Boost","BP_SYS_AOE_PropulsionField_Sentinel","","","1s","StatusEffectWarheadB147C80F4334D54C7C302E989843F044","EStatusEffectCategory::MovementBuff, EStatusEffectCategory::Buff, EStatusEffectCategory::Boost, EStatusEffectCategory::BuffAssist","Content/Blueprints/Systems/AoE/BP_SYS_AOE_PropulsionField_Sentinel.uasset"},
{0,"Pulled","BP_SYS_AOE_EnsnareBuoy_Basilisk","","Electricity","-1s","StatusEffectWarheadB147C80F4334D54C7C302E989843F044","EStatusEffectCategory::DebuffAssist, EStatusEffectCategory::MovementImpairing","Content/Blueprints/Systems/AoE/BP_SYS_AOE_EnsnareBuoy_Basilisk.uasset"},
{0,"Pulled","BP_SYS_AOE_GravityCharge_Endeavor","","Electricity","-1s","StatusEffectWarheadB147C80F4334D54C7C302E989843F044","EStatusEffectCategory::DebuffAssist, EStatusEffectCategory::MovementImpairing","Content/Blueprints/Systems/AoE/BP_SYS_AOE_GravityCharge_Endeavor.uasset"},
{0,"Purged","BP_SYS_ABLTY_DEBUFFSHIELD_01","","","1s","StatusEffectWarhead_0","EStatusEffectCategory::BuffAssist","Content/Blueprints/Systems/Subsystems/BP_SYS_ABLTY_DEBUFFSHIELD_01.uasset"},
{0,"Purged","BP_SYS_AOE_PurgeField","","","1s","StatusEffectWarhead7F686C4C41C97FE72AFCFD9494AA7722","EStatusEffectCategory::BuffAssist","Content/Blueprints/Systems/AoE/BP_SYS_AOE_PurgeField.uasset"},
{0,"Purged","BP_SYS_AOE_PurgeField_Infection","","","1s","StatusEffectWarhead7F686C4C41C97FE72AFCFD9494AA7722","EStatusEffectCategory::BuffAssist","Content/Blueprints/Systems/AoE/BP_SYS_AOE_PurgeField_Infection.uasset"},
{0,"Purged","BP_SYS_WEAP_TORP_14_MAG_PurgeTorpedo","","","5s","StatusEffectWarhead45F8F4EE4F952AB27F87FAB0326BA446","","Content/Blueprints/Systems/Subsystems/BP_SYS_WEAP_TORP_14_MAG_PurgeTorpedo.uasset"},
{0,"Purged","BP_SYS_WEAP_TORP_14_MAG_PurgeTorpedo","","Plasma","5s","StatusEffectWarhead4CF4253B4E72879AF7C7E2A43739DA86","","Content/Blueprints/Systems/Subsystems/BP_SYS_WEAP_TORP_14_MAG_PurgeTorpedo.uasset"},
{0,"Purged","BP_SYS_WEAP_TORP_14_PurgeTorpedo","","","5s","StatusEffectWarhead45F8F4EE4F952AB27F87FAB0326BA446","","Content/Blueprints/Systems/Subsystems/BP_SYS_WEAP_TORP_14_PurgeTorpedo.uasset"},
{0,"Purged","BP_SYS_WEAP_TORP_14_PurgeTorpedo","","Plasma","5s","StatusEffectWarhead4CF4253B4E72879AF7C7E2A43739DA86","","Content/Blueprints/Systems/Subsystems/BP_SYS_WEAP_TORP_14_PurgeTorpedo.uasset"},
{0,"PUSHERBUFF","BP_AOE_XmasPusherBot","","","2s","SecretStatusEffectWarhead_GEN_VARIABLE","","Content/Blueprints/Sectors/BP_AOE_XmasPusherBot.uasset"},
{0,"Radiation","BP_AOE_Push_InfectionKill","","","1s","StatusEffectWarhead_GEN_VARIABLE","EStatusEffectCategory::DamageOverTime, EStatusEffectCategory::Debuff","Content/Blueprints/Sectors/BP_AOE_Push_InfectionKill.uasset"},
{0,"Radiation","BP_AOE_VIP_Radiation","","Plasma","999s","StatusEffectWarhead_GEN_VARIABLE","EStatusEffectCategory::DamageOverTime, EStatusEffectCategory::Debuff","Content/Blueprints/Sectors/BP_AOE_VIP_Radiation.uasset"},
{0,"Recharge Boost","BP_SYS_ABLTY_AoE_Pulse_DrainCharge+RechargeBoost","","","15s","StatusEffectWarhead_1","EStatusEffectCategory::EnergyBuff, EStatusEffectCategory::BuffAssist","Content/Blueprints/Systems/Subsystems/BP_SYS_ABLTY_AoE_Pulse_DrainCharge+RechargeBoost.uasset"},
{0,"Recharge Boost","BP_SYS_WEAP_PRJ_ENERGYDRAIN","","","15s","StatusEffectWarhead_488","EStatusEffectCategory::EnergyBuff, EStatusEffectCategory::BuffAssist","Content/Blueprints/Systems/Subsystems/BP_SYS_WEAP_PRJ_ENERGYDRAIN.uasset"},
{0,"Reduced CD","BP_SYS_ABLTY_HITSCAN_COOLDOWNBEAM_01","","","10s","StatusEffectWarhead_0","EStatusEffectCategory::Buff","Content/Blueprints/Systems/Subsystems/BP_SYS_ABLTY_HITSCAN_COOLDOWNBEAM_01.uasset"},
{0,"RefireRate","BP_AOE_ReduceMissileCooldownEnemy_FTUE","","","","StatusEffectWarhead_0","","Content/Blueprints/Sectors/BP_AOE_ReduceMissileCooldownEnemy_FTUE.uasset"},
{0,"Repairing","BP_SYS_AOE_RepairBuoyImpact_Superlifter","","","18s","StatusEffectWarheadB7B5BDD34A988DA2D4967EB7E28958E3","EStatusEffectCategory::HealOverTime, EStatusEffectCategory::BuffAssist","Content/Blueprints/Systems/AoE/BP_SYS_AOE_RepairBuoyImpact_Superlifter.uasset"},
{0,"Repairing","BP_SYS_AOE_RepairBuoy_Superlifter","","","15s","StatusEffectWarheadB7B5BDD34A988DA2D4967EB7E28958E3","EStatusEffectCategory::HealOverTime, EStatusEffectCategory::BuffAssist","Content/Blueprints/Systems/AoE/BP_SYS_AOE_RepairBuoy_Superlifter.uasset"},
{0,"Repairing","BP_SYS_LNCHBAY_HEALBUBBLE","","","","StatusEffectWarhead_166","","Content/Blueprints/Systems/Subsystems/BP_SYS_LNCHBAY_HEALBUBBLE.uasset"},
{0,"Revealed","BP_SYS_ABLTY_AoE_Pulse_RevealSector_Overseer","","","15s","StatusEffectWarhead_0","","Content/Blueprints/Systems/Subsystems/BP_SYS_ABLTY_AoE_Pulse_RevealSector_Overseer.uasset"},
{0,"Revealed","BP_SYS_ABLTY_AoE_Pulse_RevealSector_Overseer","","","15s","StatusEffectWarhead_1","","Content/Blueprints/Systems/Subsystems/BP_SYS_ABLTY_AoE_Pulse_RevealSector_Overseer.uasset"},
{0,"Revealed","BP_SYS_ABLTY_AoE_Pulse_RevealSector_Pioneer","","","15s","StatusEffectWarhead_0","","Content/Blueprints/Systems/Subsystems/BP_SYS_ABLTY_AoE_Pulse_RevealSector_Pioneer.uasset"},
{0,"Revealed","BP_SYS_ABLTY_AoE_Pulse_RevealSector_Pioneer","","","15s","StatusEffectWarhead_1","","Content/Blueprints/Systems/Subsystems/BP_SYS_ABLTY_AoE_Pulse_RevealSector_Pioneer.uasset"},
{0,"Revealed","BP_SYS_WEAP_PRJ_LR_Particle_Accelerator","","","","StatusEffectWarhead2_GEN_VARIABLE","","Content/Blueprints/Systems/Subsystems/BP_SYS_WEAP_PRJ_LR_Particle_Accelerator.uasset"},
{0,"Scythed","BP_SYS_WEAP_HITS_KillFrill","","","5s","StatusEffectWarhead_0","EStatusEffectCategory::Debuff, EStatusEffectCategory::DamageOverTime","Content/Blueprints/Systems/Subsystems/BP_SYS_WEAP_HITS_KillFrill.uasset"},
{0,"Scythed","BP_SYS_WEAP_HITS_Rapid_Scythe","","Plasma","3.2s","StatusEffectWarhead_0","EStatusEffectCategory::Debuff, EStatusEffectCategory::DamageOverTime","Content/Blueprints/Systems/Subsystems/BP_SYS_WEAP_HITS_Rapid_Scythe.uasset"},
{0,"Scythed","BP_SYS_WEAP_HITS_Scourge_Beam","","Plasma","5s","StatusEffectWarhead_0","EStatusEffectCategory::Debuff, EStatusEffectCategory::DamageOverTime, EStatusEffectCategory::DebuffAssist","Content/Blueprints/Systems/Subsystems/BP_SYS_WEAP_HITS_Scourge_Beam.uasset"},
{0,"Scythed","BP_SYS_WEAP_HITS_Scourge_Beam_Green","","Plasma","5s","StatusEffectWarhead_0","EStatusEffectCategory::Debuff, EStatusEffectCategory::DamageOverTime","Content/Blueprints/Systems/Subsystems/BP_SYS_WEAP_HITS_Scourge_Beam_Green.uasset"},
{0,"Scythed","BP_SYS_WEAP_HITS_Scourge_Beam_Orange","","Plasma","5s","StatusEffectWarhead_0","EStatusEffectCategory::Debuff, EStatusEffectCategory::DamageOverTime","Content/Blueprints/Systems/Subsystems/BP_SYS_WEAP_HITS_Scourge_Beam_Orange.uasset"},
{0,"Scythed","BP_SYS_WEAP_HITS_Scythe_Beam","","Plasma","5s","StatusEffectWarhead_0","EStatusEffectCategory::Debuff, EStatusEffectCategory::DamageOverTime, EStatusEffectCategory::DebuffAssist","Content/Blueprints/Systems/Subsystems/BP_SYS_WEAP_HITS_Scythe_Beam.uasset"},
{0,"Scythed","BP_SYS_WEAP_HITS_Scythe_Beam_Green","","Plasma","5s","StatusEffectWarhead_0","EStatusEffectCategory::Debuff, EStatusEffectCategory::DamageOverTime","Content/Blueprints/Systems/Subsystems/BP_SYS_WEAP_HITS_Scythe_Beam_Green.uasset"},
{0,"Scythed","BP_SYS_WEAP_HITS_Scythe_Beam_Orange","","Plasma","5s","StatusEffectWarhead_0","EStatusEffectCategory::Debuff, EStatusEffectCategory::DamageOverTime","Content/Blueprints/Systems/Subsystems/BP_SYS_WEAP_HITS_Scythe_Beam_Orange.uasset"},
{0,"Sector-Wide HomeBase Detect","BP_AOE_BaseDetect","","","","StatusEffectWarhead_0","","Content/Blueprints/Maps/ResourceMode/AOEs/BP_AOE_BaseDetect.uasset"},
{0,"Sector-Wide HomeBase Spotted","BP_AOE_Detect_Beacon_HomeSector","","","","StatusEffectWarhead_0","","Content/Blueprints/Maps/ResourceMode/AOEs/BP_AOE_Detect_Beacon_HomeSector.uasset"},
{0,"Sector-Wide HomeBase Spotted","BP_AOE_SpottingRangeModifier","","","","StatusEffectWarhead_0","","Content/Blueprints/Maps/Conquest/SpaceWeather/BP_AOE_SpottingRangeModifier.uasset"},
{0,"Self Boost","BP_SYS_ABLTY_AGILITY_BOOST_PULSE_Guardian","","","6s","StatusEffectWarhead_1139","EStatusEffectCategory::MovementBuff, EStatusEffectCategory::Buff, EStatusEffectCategory::Boost","Content/Blueprints/Systems/Subsystems/BP_SYS_ABLTY_AGILITY_BOOST_PULSE_Guardian.uasset"},
{0,"Self Boost","BP_SYS_ABLTY_AGILITY_BOOST_PULSE_Sentinel","","","6s","StatusEffectWarhead_1139","EStatusEffectCategory::MovementBuff, EStatusEffectCategory::Buff, EStatusEffectCategory::Boost","Content/Blueprints/Systems/Subsystems/BP_SYS_ABLTY_AGILITY_BOOST_PULSE_Sentinel.uasset"},
{0,"Self Boost","BP_SYS_ABLTY_AGILITY_BOOST_PULSE_THREAT_Sentinel","","","6s","StatusEffectWarhead_1139","EStatusEffectCategory::MovementBuff, EStatusEffectCategory::Buff, EStatusEffectCategory::Boost","Content/Blueprints/Systems/Subsystems/BP_SYS_ABLTY_AGILITY_BOOST_PULSE_THREAT_Sentinel.uasset"},
{0,"Self Tugboated","BP_SYS_LNCHBAY_TUGBOAT_DRONES_Superlifter","","","3s","StatusEffectWarhead - SELF_GEN_VARIABLE","EStatusEffectCategory::MovementBuff","Content/Blueprints/Systems/Subsystems/BP_SYS_LNCHBAY_TUGBOAT_DRONES_Superlifter.uasset"},
{0,"Shield Self","BP_SYS_ABLTY_SHIELDAOE_01","Damage to ships is reduced.","Shielded","","StatusEffectWarhead_691","EStatusEffectCategory::BuffAssist","Content/Blueprints/Systems/Subsystems/BP_SYS_ABLTY_SHIELDAOE_01.uasset"},
{0,"Shielded","BP_SYS_ABLTY_AOE_SplitterShiled_Watchman","Damage to ships is reduced.","","5s","StatusEffectWarhead_GEN_VARIABLE","","Content/Blueprints/Systems/Subsystems/BP_SYS_ABLTY_AOE_SplitterShiled_Watchman.uasset"},
{0,"Shielded","BP_SYS_ABLTY_EMPLACEAOE_GLADIATOR_03","Damage to ships is reduced.","Shielded","","StatusEffectWarhead_691","","Content/Blueprints/Systems/Subsystems/BP_SYS_ABLTY_EMPLACEAOE_GLADIATOR_03.uasset"},
{0,"Shielded","BP_SYS_ABLTY_EMPLACEAOE_GLADIATOR_ChargeMod","Damage to ships is reduced.","Shielded","","StatusEffectWarhead_691","","Content/Blueprints/Systems/Subsystems/BP_SYS_ABLTY_EMPLACEAOE_GLADIATOR_ChargeMod.uasset"},
{0,"Shielded","BP_SYS_ABLTY_EMPLACEAOE_GLADIATOR_Duration","Damage to ships is reduced.","Shielded","","StatusEffectWarhead_691","","Content/Blueprints/Systems/Subsystems/BP_SYS_ABLTY_EMPLACEAOE_GLADIATOR_Duration.uasset"},
{0,"Shielded","BP_SYS_ABLTY_EON_SHIELDAOE_SNIPER_01","Damage to ships is reduced.","","","StatusEffectWarhead_691","","Content/Blueprints/Systems/Subsystems/BP_SYS_ABLTY_EON_SHIELDAOE_SNIPER_01.uasset"},
{0,"Shielded","BP_SYS_ABLTY_PHALANX_FIRE_GLADIATOR","Damage to ships is reduced.","Shielded","","StatusEffectWarhead_691","","Content/Blueprints/Systems/Subsystems/BP_SYS_ABLTY_PHALANX_FIRE_GLADIATOR.uasset"},
{0,"Shielded","BP_SYS_ABLTY_PHALANX_YAW_GLADIATOR","Damage to ships is reduced.","Shielded","","StatusEffectWarhead_691","","Content/Blueprints/Systems/Subsystems/BP_SYS_ABLTY_PHALANX_YAW_GLADIATOR.uasset"},
{0,"Shielded","BP_SYS_ABLTY_PRJ_AoE_BUBBLE_01_DefensiveShield","Damage to ships is reduced.","","10s","StatusEffectWarhead2B665E5D4D9F8670254A84A4C26ECF2B","EStatusEffectCategory::BuffAssist","Content/Blueprints/Systems/Subsystems/BP_SYS_ABLTY_PRJ_AoE_BUBBLE_01_DefensiveShield.uasset"},
{0,"Shielded","BP_SYS_ABLTY_PRJ_AoE_BUBBLE_01_DefensiveShield","Damage to ships is reduced.","","10s","StatusEffectWarhead_0","EStatusEffectCategory::BuffAssist","Content/Blueprints/Systems/Subsystems/BP_SYS_ABLTY_PRJ_AoE_BUBBLE_01_DefensiveShield.uasset"},
{0,"Shielded","BP_SYS_ABLTY_SHIELDAOE_01","Damage to ships is reduced.","","","StatusEffectWarhead91771D534623FD8B6462BEBD27BC8A54","EStatusEffectCategory::BuffAssist","Content/Blueprints/Systems/Subsystems/BP_SYS_ABLTY_SHIELDAOE_01.uasset"},
{0,"Shielded","BP_SYS_ABLTY_SHIELDAOE_02_REAPER","Damage to ships is reduced.","","","StatusEffectWarhead_691","","Content/Blueprints/Systems/Subsystems/BP_SYS_ABLTY_SHIELDAOE_02_REAPER.uasset"},
{0,"Shielded","BP_SYS_ABLTY_SHIELDAOE_03_VENTURER","Damage to ships is reduced.","","","StatusEffectWarhead_691","","Content/Blueprints/Systems/Subsystems/BP_SYS_ABLTY_SHIELDAOE_03_VENTURER.uasset"},
{0,"Shielded","BP_SYS_ABLTY_SHIELDAOE_GUARDIAN_01","Damage to ships is reduced.","","","StatusEffectWarhead_691","","Content/Blueprints/Systems/Subsystems/BP_SYS_ABLTY_SHIELDAOE_GUARDIAN_01.uasset"},
{0,"Shielded","BP_SYS_ABLTY_SHIELDAOE_INFILTRATOR_01","Damage to ships is reduced.","","","StatusEffectWarhead_691","","Content/Blueprints/Systems/Subsystems/BP_SYS_ABLTY_SHIELDAOE_INFILTRATOR_01.uasset"},
{0,"Shielded","BP_SYS_ABLTY_SHIELDAOE_SNIPER_01","Damage to ships is reduced.","","","StatusEffectWarhead_691","","Content/Blueprints/Systems/Subsystems/BP_SYS_ABLTY_SHIELDAOE_SNIPER_01.uasset"},
{0,"Shielded","BP_SYS_AOE_DefensiveField","","Shielded","-1s","StatusEffectWarhead_83","EStatusEffectCategory::BuffAssist","Content/Blueprints/Systems/AoE/BP_SYS_AOE_DefensiveField.uasset"},
{0,"Shielded","BP_SYS_AOE_DefensiveField_Duration","","","5s","StatusEffectWarhead_83","EStatusEffectCategory::BuffAssist","Content/Blueprints/Systems/AoE/BP_SYS_AOE_DefensiveField_Duration.uasset"},
{0,"Shielded","BP_SYS_AOE_DefensiveField_Reinforced","","","-1s","StatusEffectWarhead_83","EStatusEffectCategory::BuffAssist","Content/Blueprints/Systems/AoE/BP_SYS_AOE_DefensiveField_Reinforced.uasset"},
{0,"Shielded","BP_SYS_AOE_ShieldBuoy","","Shielded","1s","StatusEffectWarhead_83","","Content/Blueprints/Systems/AoE/BP_SYS_AOE_ShieldBuoy.uasset"},
{0,"Shielded","BP_SYS_LNCHBAY_SHIELDDRONE_01","Damage to ships is reduced.","","","StatusEffectWarhead_0","","Content/Blueprints/Systems/Subsystems/BP_SYS_LNCHBAY_SHIELDDRONE_01.uasset"},
{0,"Shielded","SmallShieldingShip","Damage to ships is reduced.","","","StatusEffectWarhead_GEN_VARIABLE","EStatusEffectCategory::BuffAssist","Content/Blueprints/SimpleAIShips/SmallShieldingShip.uasset"},
{0,"Shocked","BP_SYS_WEAP_HITS_SR_MP_04_Utility","","Electricity","5s","StatusEffectWarhead_0","EStatusEffectCategory::MovementImpairing, EStatusEffectCategory::DebuffAssist","Content/Blueprints/Systems/Subsystems/BP_SYS_WEAP_HITS_SR_MP_04_Utility.uasset"},
{0,"Shocked","BP_SYS_WEAP_HITS_SR_MP_04_Utility_Taser_Arc_Beam","","Electricity","5s","StatusEffectWarhead_0","EStatusEffectCategory::MovementImpairing, EStatusEffectCategory::DebuffAssist","Content/Blueprints/Systems/Subsystems/BP_SYS_WEAP_HITS_SR_MP_04_Utility_Taser_Arc_Beam.uasset"},
{0,"Shocked","BP_SYS_WEAP_HITS_SR_MP_04_Utility_Taser_Coil_Beam","","","5s","StatusEffectWarhead_0","EStatusEffectCategory::MovementImpairing, EStatusEffectCategory::DebuffAssist","Content/Blueprints/Systems/Subsystems/BP_SYS_WEAP_HITS_SR_MP_04_Utility_Taser_Coil_Beam.uasset"},
{0,"Shutdown","BP_SYS_ABLTY_PRJ_STUNDISABLEABILITIES_02_Spray","Deactivates the target abilities during a specific amount of time","","5s","StatusEffectWarhead_0","EStatusEffectCategory::DisableAbility, EStatusEffectCategory::DebuffAssist","Content/Blueprints/Systems/Subsystems/BP_SYS_ABLTY_PRJ_STUNDISABLEABILITIES_02_Spray.uasset"},
{0,"Shutdown","BP_SYS_ABLTY_PRJ_STUNDISABLEABILITIES_03_Homing","Deactivates the target abilities during a specific amount of time","","10s","StatusEffectWarhead_0","EStatusEffectCategory::DisableAbility, EStatusEffectCategory::DebuffAssist","Content/Blueprints/Systems/Subsystems/BP_SYS_ABLTY_PRJ_STUNDISABLEABILITIES_03_Homing.uasset"},
{0,"Shutdown","BP_SYS_WEAP_TORP_15_AbilityTorpedo_Protector","Deactivates the target abilities during a specific amount of time","","14s","StatusEffectWarhead7AB8BB454ABD5F92E91048A4CE74D1C4","EStatusEffectCategory::DisableAbility, EStatusEffectCategory::DebuffAssist","Content/Blueprints/Systems/Subsystems/BP_SYS_WEAP_TORP_15_AbilityTorpedo_Protector.uasset"},
{0,"SHUTDOWN & REPAIR","BP_SYS_ABLTY_MOVEMENT_SHUTDOWN_AND_REPAIR","","","14s","StatusEffectWarhead_0","","Content/Blueprints/Systems/Subsystems/BP_SYS_ABLTY_MOVEMENT_SHUTDOWN_AND_REPAIR.uasset"},
{0,"SHUTDOWN & REPAIR","BP_SYS_ABLTY_SHUTDOWN_AND_REPAIR","","","10s","StatusEffectWarhead_0","","Content/Blueprints/Systems/Subsystems/BP_SYS_ABLTY_SHUTDOWN_AND_REPAIR.uasset"},
{0,"SLOW","BP_SYS_ABLTY_AGILITY_BOOST_PULSE_ALLIED_Sentinel","Slow down enemy movement","","5s","StatusEffectWarhead_476","EStatusEffectCategory::MovementImpairing, EStatusEffectCategory::Debuff","Content/Blueprints/Systems/Subsystems/BP_SYS_ABLTY_AGILITY_BOOST_PULSE_ALLIED_Sentinel.uasset"},
{0,"Slow","BP_SYS_ABLTY_AGILITY_BOOST_PULSE_Sentinel","Slow down enemy movement","","5s","StatusEffectWarhead_476","EStatusEffectCategory::MovementImpairing, EStatusEffectCategory::Debuff","Content/Blueprints/Systems/Subsystems/BP_SYS_ABLTY_AGILITY_BOOST_PULSE_Sentinel.uasset"},
{0,"Slow","BP_SYS_ABLTY_AGILITY_BOOST_PULSE_THREAT_Sentinel","Slow down enemy movement","","5s","StatusEffectWarhead_476","EStatusEffectCategory::MovementImpairing, EStatusEffectCategory::Debuff","Content/Blueprints/Systems/Subsystems/BP_SYS_ABLTY_AGILITY_BOOST_PULSE_THREAT_Sentinel.uasset"},
{0,"Slow","BP_SYS_ABLTY_AOE_PulseField","Slow down enemy movement","","15s","StatusEffectWarhead_2","EStatusEffectCategory::MovementImpairing, EStatusEffectCategory::Debuff, EStatusEffectCategory::DebuffAssist","Content/Blueprints/Systems/Subsystems/BP_SYS_ABLTY_AOE_PulseField.uasset"},
{0,"Slow","BP_SYS_ABLTY_AOE_SlowPulse","Slow Movement","","7s","StatusEffectWarhead_2","EStatusEffectCategory::Debuff, EStatusEffectCategory::MovementImpairing","Content/Blueprints/Systems/Subsystems/BP_SYS_ABLTY_AOE_SlowPulse.uasset"},
{0,"Slow","BP_SYS_ABLTY_AOE_SplitterShiled_Watchman","Slows and disables abilities","","5s","StatusEffectWarhead_2","EStatusEffectCategory::Stun, EStatusEffectCategory::DebuffAssist","Content/Blueprints/Systems/Subsystems/BP_SYS_ABLTY_AOE_SplitterShiled_Watchman.uasset"},
{0,"Slow","BP_SYS_ABLTY_Aoe_Detect_Punisher","Ships become slower","","6s","StatusEffectWarhead_GEN_VARIABLE","EStatusEffectCategory::Slow, EStatusEffectCategory::MovementImpairing, EStatusEffectCategory::Debuff","Content/Blueprints/Systems/Subsystems/BP_SYS_ABLTY_Aoe_Detect_Punisher.uasset"},
{0,"SLOW","BP_SYS_ABLTY_PRJ_BOOST_GATE_AFTERBURNER","Slow down enemy movement","","5s","StatusEffectWarheadA7E7C77B44E9ABB61B82B19E1FD82490","EStatusEffectCategory::MovementImpairing, EStatusEffectCategory::Debuff","Content/Blueprints/Systems/Subsystems/BP_SYS_ABLTY_PRJ_BOOST_GATE_AFTERBURNER.uasset"},
{0,"Slow","BP_SYS_WEAP_PRJ_AREA_GravityNuke_Pioneer","","","5s","StatusEffectWarheadC6DCF12F4725259FBA6BCB9C124A145C","EStatusEffectCategory::Slow","Content/Blueprints/Systems/Subsystems/BP_SYS_WEAP_PRJ_AREA_GravityNuke_Pioneer.uasset"},
{0,"Slow","BP_SYS_WEAP_PRJ_AREA_GravityNuke_Plasma_Pioneer","","","5s","StatusEffectWarhead1024DB4C343D79DDDD7B9E2960F38F12D","EStatusEffectCategory::Slow","Content/Blueprints/Systems/Subsystems/BP_SYS_WEAP_PRJ_AREA_GravityNuke_Plasma_Pioneer.uasset"},
{0,"Slow","BP_SYS_WEAP_TORP_16_SlowTorpedo01","","Electricity","4s","SlowEffect - AOE_GEN_VARIABLE","EStatusEffectCategory::Slow, EStatusEffectCategory::Debuff, EStatusEffectCategory::DebuffAssist, EStatusEffectCategory::MovementImpairing, EStatusEffectCategory::CrowdControl","Content/Blueprints/Systems/Subsystems/BP_SYS_WEAP_TORP_16_SlowTorpedo01.uasset"},
{0,"Slow","SlowAbility_Brawler","Ship flight model slowed","Electricity","10s","StatusEffectWarhead_2","EStatusEffectCategory::MovementImpairing, EStatusEffectCategory::DebuffAssist","Content/Blueprints/Systems/Subsystems/SlowAbility_Brawler.uasset"},
{0,"Slow","SlowAbility_Persecutor","Ship flight model slowed","Electricity","10s","StatusEffectWarhead_2","EStatusEffectCategory::MovementImpairing, EStatusEffectCategory::DebuffAssist","Content/Blueprints/Systems/Subsystems/SlowAbility_Persecutor.uasset"},
{0,"Slow","SlowAbility_Ranger","Ship flight model slowed","Electricity","10s","StatusEffectWarhead_2","EStatusEffectCategory::MovementImpairing, EStatusEffectCategory::DebuffAssist","Content/Blueprints/Systems/Subsystems/SlowAbility_Ranger.uasset"},
{0,"Slow","TestHitscanWeaponSlowDebuff","Movement reduced by 60% in all directions","","10s","StatusEffectWarhead_0","EStatusEffectCategory::MovementImpairing","Content/Blueprints/Systems/Subsystems/TestHitscanWeaponSlowDebuff.uasset"},
{0,"Slow Capture","BP_SYS_AOE_CapModBuoy_01","","","","StatusEffectWarhead_266","","Content/Blueprints/Systems/AoE/BP_SYS_AOE_CapModBuoy_01.uasset"},
{0,"Slow Capture","BP_SYS_AOE_CapModBuoy_Guard_01","","","","StatusEffectWarhead_266","","Content/Blueprints/Systems/AoE/BP_SYS_AOE_CapModBuoy_Guard_01.uasset"},
{0,"Slow Capture","BP_SYS_AOE_CapModBuoy_Paragon","","","","StatusEffectWarhead_266","","Content/Blueprints/Systems/AoE/BP_SYS_AOE_CapModBuoy_Paragon.uasset"},
{0,"Slow Capture","BP_SYS_AOE_NegCapModBuoy","","","","StatusEffectWarhead_266","","Content/Blueprints/Systems/AoE/BP_SYS_AOE_NegCapModBuoy.uasset"},
{0,"Slow Capture","BP_SYS_AOE_Neg_CapModBuoy_01","","","","StatusEffectWarhead_266","","Content/Blueprints/Systems/AoE/BP_SYS_AOE_Neg_CapModBuoy_01.uasset"},
{0,"Slow Capture","BP_SYS_LNCHBAY_CAPMODDRONE_01","","","","StatusEffectWarhead_167","","Content/Blueprints/Systems/Subsystems/BP_SYS_LNCHBAY_CAPMODDRONE_01.uasset"},
{0,"Slow Fog","TestAreaEffectZoneSlow","","","1s","StatusEffectWarhead_1","","Content/Blueprints/TestAreaEffectZoneSlow.uasset"},
{0,"Slow Target","TestHitscanSlowTarget","Target will have be slowed by 33%","","5s","StatusEffectWarhead_0","EStatusEffectCategory::MovementImpairing","Content/Blueprints/Systems/Subsystems/TestHitscanSlowTarget.uasset"},
{0,"Slowed","BP_SYS_AOE_Gladiator_Shockmine","Slow and abilities disabled","Electricity","5s","StatusEffectWarheadACBF729F443D2026D877038684D8A57A","EStatusEffectCategory::MovementImpairing, EStatusEffectCategory::DebuffAssist","Content/Blueprints/Systems/AoE/BP_SYS_AOE_Gladiator_Shockmine.uasset"},
{0,"Slowed","BP_SYS_LNCHBAY_SLOWDRONES_CARRIER_01","Slows target ship","Electricity","2s","StatusEffectWarhead_0","EStatusEffectCategory::MovementImpairing, EStatusEffectCategory::DebuffAssist","Content/Blueprints/Systems/Subsystems/BP_SYS_LNCHBAY_SLOWDRONES_CARRIER_01.uasset"},
{0,"Slowed","BP_SYS_LNCHBAY_SLOWDRONES_Gladiator","Slows target ship","Electricity","2s","StatusEffectWarhead_0","EStatusEffectCategory::MovementImpairing, EStatusEffectCategory::DebuffAssist","Content/Blueprints/Systems/Subsystems/BP_SYS_LNCHBAY_SLOWDRONES_Gladiator.uasset"},
{0,"Slowed","BP_SYS_LNCHBAY_SWARMDRONE_01","Slows target ship","","5s","StatusEffectWarhead_0","EStatusEffectCategory::Slow","Content/Blueprints/Systems/Subsystems/BP_SYS_LNCHBAY_SWARMDRONE_01.uasset"},
{0,"Slowed","BP_SYS_LNCHBAY_SWARMDRONE_SLOWBEAMS","Slows target ship","Electricity","2s","StatusEffectWarhead_0","EStatusEffectCategory::MovementImpairing, EStatusEffectCategory::DebuffAssist","Content/Blueprints/Systems/Subsystems/BP_SYS_LNCHBAY_SWARMDRONE_SLOWBEAMS.uasset"},
{0,"Slowed","BP_SYS_LNCHBAY_SWARMDRONE_SLOWDRONE_BRAWLER","Slows target ship","","2s","StatusEffectWarhead_0","EStatusEffectCategory::MovementImpairing","Content/Blueprints/Systems/Subsystems/BP_SYS_LNCHBAY_SWARMDRONE_SLOWDRONE_BRAWLER.uasset"},
{0,"Slowed","BP_SYS_LNCHBAY_SWARMDRONE_SLOWDRONE_REAPER","Slows target ship","","2s","StatusEffectWarhead_0","EStatusEffectCategory::MovementImpairing","Content/Blueprints/Systems/Subsystems/BP_SYS_LNCHBAY_SWARMDRONE_SLOWDRONE_REAPER.uasset"},
{0,"Slowed","BP_SYS_LNCHBAY_SWARMDRONE_SLOWDRONE_SENTINEL","Slows target ship","","2s","StatusEffectWarhead_0","EStatusEffectCategory::MovementImpairing","Content/Blueprints/Systems/Subsystems/BP_SYS_LNCHBAY_SWARMDRONE_SLOWDRONE_SENTINEL.uasset"},
{0,"Slowed","BP_SYS_LNCHBAY_SWARMDRONE_SLOWDRONE_SNIPER","Slows target ship","","2s","StatusEffectWarhead_0","EStatusEffectCategory::MovementImpairing","Content/Blueprints/Systems/Subsystems/BP_SYS_LNCHBAY_SWARMDRONE_SLOWDRONE_SNIPER.uasset"},
{0,"Slowed","BP_SYS_LNCHBAY_WATCHMAN_SWARMDRONE_SLOWBEAMS1","Slows target ship","Electricity","2s","StatusEffectWarhead_0","EStatusEffectCategory::MovementImpairing, EStatusEffectCategory::DebuffAssist","Content/Blueprints/Systems/Subsystems/BP_SYS_LNCHBAY_WATCHMAN_SWARMDRONE_SLOWBEAMS1.uasset"},
{0,"Slowed","BP_SYS_WEAP_HITS_SR_MP_03","","","1s","StatusEffectWarhead_0","","Content/Blueprints/Systems/Subsystems/BP_SYS_WEAP_HITS_SR_MP_03.uasset"},
{0,"Slowed","BP_SYS_WEAP_HITS_SR_MP_04_Utility_Taser_Shot_BlackWidow","","Electricity","5s","StatusEffectWarhead_0","EStatusEffectCategory::MovementImpairing, EStatusEffectCategory::DebuffAssist","Content/Blueprints/Systems/Subsystems/BP_SYS_WEAP_HITS_SR_MP_04_Utility_Taser_Shot_BlackWidow.uasset"},
{0,"Slowed","BP_SYS_WEAP_MSSLE_15_Harrier","Slows target ship","Electricity","5s","StatusEffectWarhead_2","EStatusEffectCategory::Slow, EStatusEffectCategory::DebuffAssist, EStatusEffectCategory::Debuff, EStatusEffectCategory::CrowdControl, EStatusEffectCategory::MovementImpairing","Content/Blueprints/Systems/Subsystems/BP_SYS_WEAP_MSSLE_15_Harrier.uasset"},
{0,"Slowed","BP_SYS_WEAP_MSSLE_15_Harrier_Heavy","Slows target ship","Electricity","3s","StatusEffectWarhead_2","EStatusEffectCategory::Slow, EStatusEffectCategory::Debuff, EStatusEffectCategory::CrowdControl, EStatusEffectCategory::MovementImpairing, EStatusEffectCategory::DebuffAssist","Content/Blueprints/Systems/Subsystems/BP_SYS_WEAP_MSSLE_15_Harrier_Heavy.uasset"},
{0,"Slowed","BP_SYS_WEAP_MSSLE_15_Harrier_Light","Slows target ship","Electricity","7s","StatusEffectWarhead_2","EStatusEffectCategory::Slow, EStatusEffectCategory::Debuff, EStatusEffectCategory::CrowdControl, EStatusEffectCategory::MovementImpairing, EStatusEffectCategory::DebuffAssist","Content/Blueprints/Systems/Subsystems/BP_SYS_WEAP_MSSLE_15_Harrier_Light.uasset"},
{0,"Slowed","BP_SYS_WEAP_MSSLE_15_Harrier_Sniper","Slows target ship","","5s","StatusEffectWarhead_2","EStatusEffectCategory::Slow","Content/Blueprints/Systems/Subsystems/BP_SYS_WEAP_MSSLE_15_Harrier_Sniper.uasset"},
{0,"Slowed","BP_SYS_WEAP_PRJ_AREA_Disruptive_Charges","Slows target ship","","5s","StatusEffectWarhead304C767F497266F96549F0887C1C0FCF","EStatusEffectCategory::Slow","Content/Blueprints/Systems/Subsystems/BP_SYS_WEAP_PRJ_AREA_Disruptive_Charges.uasset"},
{0,"Slowed","BP_SYS_WEAP_TORP_06_SlowMissiles_BlackWidow","Slows target ship","Electricity","6s","StatusEffectWarhead191F928614A9136B0289E79A38BB71741","EStatusEffectCategory::Slow, EStatusEffectCategory::MovementImpairing, EStatusEffectCategory::DebuffAssist","Content/Blueprints/Systems/Subsystems/BP_SYS_WEAP_TORP_06_SlowMissiles_BlackWidow.uasset"},
{0,"Spotted","BP_AOE_Detect_Beacon","","","","StatusEffectWarhead_0","","Content/Blueprints/Stations/Satellites/Beacon/BP_AOE_Detect_Beacon.uasset"},
{0,"Spotted","BP_Endeavor_TurretPlatform1","","","5s","StatusEffectWarhead_GEN_VARIABLE","EStatusEffectCategory::HudDebuff, EStatusEffectCategory::DebuffAssist","Content/Blueprints/TurretPlatforms/BP_Endeavor_TurretPlatform1.uasset"},
{0,"Spotted","BP_SYS_AOE_DetectBuoy_01","","","1s","StatusEffectWarhead_83","","Content/Blueprints/Systems/AoE/BP_SYS_AOE_DetectBuoy_01.uasset"},
{0,"Spotted","BP_SYS_LNCHBAY_SPOTDRONE_01","Spots target","","30s","StatusEffectWarhead_0","EStatusEffectCategory::MovementImpairing","Content/Blueprints/Systems/Subsystems/BP_SYS_LNCHBAY_SPOTDRONE_01.uasset"},
{0,"Spotted","BP_SYS_LNCHBAY_SPOTDRONE_GUARDIAN_01","Spots target","","30s","StatusEffectWarhead_0","EStatusEffectCategory::MovementImpairing","Content/Blueprints/Systems/Subsystems/BP_SYS_LNCHBAY_SPOTDRONE_GUARDIAN_01.uasset"},
{0,"SPOTTED","BP_Satellite_Beacon_System","","","2s","StatusEffectWarhead_0","EStatusEffectCategory::CrowdControl","Content/Blueprints/Stations/Satellites/Beacon/BP_Satellite_Beacon_System.uasset"},
{0,"Spotting Range Buff","BP_AOE_FinalStand_SpottingBuff","","","10000s","SecretStatusEffectWarhead_GEN_VARIABLE","","Content/Blueprints/Sectors/BP_AOE_FinalStand_SpottingBuff.uasset"},
{0,"SpottingRange","BP_AOE_Halloween_SpottingRange_forFog","","","2s","SecretStatusEffectWarhead_GEN_VARIABLE","","Content/Blueprints/Sectors/BP_AOE_Halloween_SpottingRange_forFog.uasset"},
{0,"Stasis","BP_SYS_ABLTY_AOE_StasisField","Slow Cooldowns and Movement","","15s","StatusEffectWarhead_2","EStatusEffectCategory::Debuff, EStatusEffectCategory::MovementImpairing","Content/Blueprints/Systems/Subsystems/BP_SYS_ABLTY_AOE_StasisField.uasset"},
{0,"Stasis","BP_SYS_AOE_StasisField_Executioner","","Electricity","","StatusEffectWarheadB147C80F4334D54C7C302E989843F044","EStatusEffectCategory::DebuffAssist, EStatusEffectCategory::MovementImpairing, EStatusEffectCategory::Slow, EStatusEffectCategory::CrowdControl","Content/Blueprints/Systems/AoE/BP_SYS_AOE_StasisField_Executioner.uasset"},
{0,"StationUpgrade","BP_AOE_FrontLineBase_Upgrade","","","","StatusEffectWarhead_5","","Content/Blueprints/Maps/FrontLine/Stations/HomeBase/Hull/BP_AOE_FrontLineBase_Upgrade.uasset"},
{0,"Strengthen","BP_SYS_ABLTY_AoE_Pulse_Strengthen+Weaken_Pioneer","","","15s","StatusEffectWarhead_0","","Content/Blueprints/Systems/Subsystems/BP_SYS_ABLTY_AoE_Pulse_Strengthen+Weaken_Pioneer.uasset"},
{0,"Stun","BP_SYS_WEAP_SPY_BOMB_TEST","","","10s","StatusEffectWarhead_0","EStatusEffectCategory::Stun","Content/Blueprints/Systems/Subsystems/BP_SYS_WEAP_SPY_BOMB_TEST.uasset"},
{0,"T1VIP_UPGRADE","BP_AOE_VIP_Upgrade_T1","","","","SecretStatusEffectWarhead_GEN_VARIABLE","","Content/Blueprints/Sectors/BP_AOE_VIP_Upgrade_T1.uasset"},
{0,"T2VIP_UPGRADE","BP_AOE_VIP_Upgrade_T2","","","2s","SecretStatusEffectWarhead_GEN_VARIABLE","","Content/Blueprints/Sectors/BP_AOE_VIP_Upgrade_T2.uasset"},
{0,"Targeted","BP_SYS_WEAP_HITS_Weaken_Beam","","","15s","StatusEffectWarhead_0","EStatusEffectCategory::DisableWeapon","Content/Blueprints/Systems/Subsystems/BP_SYS_WEAP_HITS_Weaken_Beam.uasset"},
{0,"Targeting Impaired","BP_SYS_WEAP_HITS_Radome_Beam","Limits targeting","","15s","StatusEffectWarhead14ED93D0847BFD06ECD86C49D5E9EBAEA","EStatusEffectCategory::Debuff","Content/Blueprints/Systems/Subsystems/BP_SYS_WEAP_HITS_Radome_Beam.uasset"},
{0,"Targeting Impaired","BP_SYS_WEAP_HITS_Radome_Group_Beam","Limits targeting","","15s","StatusEffectWarhead14ED93D0847BFD06ECD86C49D5E9EBAEA","EStatusEffectCategory::Debuff","Content/Blueprints/Systems/Subsystems/BP_SYS_WEAP_HITS_Radome_Group_Beam.uasset"},
{0,"Targeting Impaired","BP_SYS_WEAP_HITS_Radome_Sustained_Beam","Limits targeting","","20s","StatusEffectWarhead14ED93D0847BFD06ECD86C49D5E9EBAEA","EStatusEffectCategory::Debuff","Content/Blueprints/Systems/Subsystems/BP_SYS_WEAP_HITS_Radome_Sustained_Beam.uasset"},
{0,"Transference Shield","BP_SYS_ABLTY_TRANSFERENCE_BARRIER_Aegis","Converts incoming damage into energy","Shielded","7s","StatusEffectWarhead_691","EStatusEffectCategory::BuffAssist","Content/Blueprints/Systems/Subsystems/BP_SYS_ABLTY_TRANSFERENCE_BARRIER_Aegis.uasset"},
{0,"Transference Shield","BP_SYS_WEAP_HITS_Transference_Projector_Aegis","Incoming damage converted to energy.","Shielded","5s","StatusEffectWarhead_GEN_VARIABLE","EStatusEffectCategory::Buff, EStatusEffectCategory::BuffAssist","Content/Blueprints/Systems/Subsystems/BP_SYS_WEAP_HITS_Transference_Projector_Aegis.uasset"},
{0,"Uncloak - Self","BP_SYS_WEAP_PRJ_LR_Basilisk_Graviton_Anchor","Slow and weapons disabled","Electricity","4.7s","StatusEffectWarhead1CEFFAFC443F15AD10EB134B6FC966FBA","EStatusEffectCategory::MovementImpairing, EStatusEffectCategory::DisableAbility","Content/Blueprints/Systems/Subsystems/BP_SYS_WEAP_PRJ_LR_Basilisk_Graviton_Anchor.uasset"},
{0,"Venturer Armour Heal","BP_SYS_ABLTY_AoE_Pulse_Healteam+KillMissiles_Venturer_Heavy","Venturer Armour Heal","","2s","StatusEffectWarheadD35AD3E44AFA5EC1EE74248A8566D9D2","","Content/Blueprints/Systems/Subsystems/BP_SYS_ABLTY_AoE_Pulse_Healteam+KillMissiles_Venturer_Heavy.uasset"},
{0,"Venturer Armour Heal","BP_SYS_ABLTY_AoE_Pulse_Healteam+KillMissiles_Venturer_Light","Venturer Armour Heal","","2.5s","StatusEffectWarheadD35AD3E44AFA5EC1EE74248A8566D9D2","","Content/Blueprints/Systems/Subsystems/BP_SYS_ABLTY_AoE_Pulse_Healteam+KillMissiles_Venturer_Light.uasset"},
{0,"Venturer Armour Heal","BP_SYS_ABLTY_AoE_Pulse_Healteam_Venturer","Venturer Armour Heal","","2.1s","StatusEffectWarheadD35AD3E44AFA5EC1EE74248A8566D9D2","","Content/Blueprints/Systems/Subsystems/BP_SYS_ABLTY_AoE_Pulse_Healteam_Venturer.uasset"},
{0,"Warp Spawn","BP_AOE_SpawnArea_FTUE","","","","StatusEffectWarhead_0","","Content/Blueprints/Sectors/BP_AOE_SpawnArea_FTUE.uasset"},
{0,"Warp Spawn","BP_AOE_SupressAbilities_FTUE","","","","StatusEffectWarhead_GEN_VARIABLE","","Content/Blueprints/Sectors/BP_AOE_SupressAbilities_FTUE.uasset"},
{0,"Warp Spawn","BP_AOE_WarpSpawnArea","","","","StatusEffectWarhead_0","","Content/Blueprints/Sectors/BP_AOE_WarpSpawnArea.uasset"},
{0,"Weak","BP_WeakenEffect_BotScript","","","","StatusEffectWarhead_0","","Content/Blueprints/Maps/BotScript/BP_WeakenEffect_BotScript.uasset"},
{0,"Weaken","BP_SYS_ABLTY_AoE_Pulse_Strengthen+Weaken_Pioneer","","","15s","StatusEffectWarhead_1","","Content/Blueprints/Systems/Subsystems/BP_SYS_ABLTY_AoE_Pulse_Strengthen+Weaken_Pioneer.uasset"},
{0,"Weaken","BP_SYS_LNCHBAY_MARKTARGETDRONE_01","Target will have all damage received increased","","","StatusEffectWarhead_91","EStatusEffectCategory::Stun","Content/Blueprints/Systems/Subsystems/BP_SYS_LNCHBAY_MARKTARGETDRONE_01.uasset"},
{0,"Weapon/Ship Slow","BP_SYS_ABLTY_AOE_DisableWeapons+Slow_01","Slow and weapons disabled","","5s","StatusEffectWarhead_2","EStatusEffectCategory::DisableAbility, EStatusEffectCategory::MovementImpairing","Content/Blueprints/Systems/Subsystems/BP_SYS_ABLTY_AOE_DisableWeapons+Slow_01.uasset"},
{0,"Weapons Disabled","BP_SYS_ABLTY_SHIELDBARRICADE_CENTURION","","","","StatusEffectWarhead_GEN_VARIABLE","","Content/Blueprints/Systems/Subsystems/BP_SYS_ABLTY_SHIELDBARRICADE_CENTURION.uasset"},
{0,"Weapons Interrupted","BP_SYS_WEAP_HITS_SR_MP_04_Drain_Taser_Shot_BlackWidow","","","1s","StatusEffectWarheadE96B7A1D42DE706152CB21A76979ABD2","EStatusEffectCategory::DisableAbility","Content/Blueprints/Systems/Subsystems/BP_SYS_WEAP_HITS_SR_MP_04_Drain_Taser_Shot_BlackWidow.uasset"},
{0,"Weapons Interrupted","BP_SYS_WEAP_HITS_SR_MP_04_Utility_Taser_Shot_BlackWidow","","","1s","StatusEffectWarheadE96B7A1D42DE706152CB21A76979ABD2","EStatusEffectCategory::DisableAbility, EStatusEffectCategory::DebuffAssist","Content/Blueprints/Systems/Subsystems/BP_SYS_WEAP_HITS_SR_MP_04_Utility_Taser_Shot_BlackWidow.uasset"}
}
local function searchEffects(x)
 local q=ui.query
 if not ui.matches or q~=ui.lastQuery then
  ui.matches={};ui.lastQuery=q;ui.result=1
  for _,v in ipairs(definitions) do
   if q=='' or table.concat(v,' ',2):upper():find(q,1,true) then table.insert(ui.matches,v) end
  end
 end
 local count=#ui.matches
 local row=ui.matches[ui.result]
 text(x+16,528,'FIND  /  '..q:sub(-18)..'_',white,.46)
 btn(x+325,517,102,'BACK',function() ui.query=q:sub(1,-2) end)
 btn(x+435,517,111,'CLEAR',function() ui.query='' end)
 local keys='ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789-_ '
 for i=1,#keys do
  local letter=keys:sub(i,i)
  btn(x+16+(i-1)%13*41,564+math.floor((i-1)/13)*44,39,letter==' ' and 'SP' or letter,function()
   if #q<96 then ui.query=q..letter end
  end)
 end
 if not row then text(x+16,713,'0 matching definitions',muted,.55);return end
 local function step(i) ui.result=(ui.result-1+i)%count+1 end
 btn(x+16,704,51,'<',function() step(-1) end)
 btn(x+73,704,51,'>',function() step(1) end)
 text(x+138,711,ui.result..' / '..count,muted,.56)
 if row[1]>0 then
  btn(x+309,704,238,'USE '..effectNames[row[1]],function() ui.effect=row[1];ui.repeating=nil;ui.search=false end)
 else text(x+345,711,'CATALOG ONLY',amber,.47) end
 if ui.detailRow~=row then
  ui.detailRow=row;ui.detailPage=1;ui.detailLines={}
  local function line(label,value)
   if not value or value=='' then return end
   local rest=label..value
   while #rest>0 do
    local part=short(rest,45)
    ui.detailLines[#ui.detailLines+1]=part
    rest=rest:sub(#part+1)
   end
  end
  line('',row[4]);line('Name  ',row[2]);line('Duration  ',row[6])
  line('Visual  ',row[5]);line('Categories  ',row[8])
  line('Source  ',row[9] and row[9]~='' and row[9] or row[3]);line('Warhead  ',row[7])
 end
 local pages=math.max(1,math.ceil(#ui.detailLines/3))
 text(x+16,751,short(row[2],30),gold,.49)
 btn(x+381,748,166,'DETAIL '..ui.detailPage..'/'..pages,function() ui.detailPage=ui.detailPage%pages+1 end)
 for i=1,3 do text(x+16,764+i*27,ui.detailLines[(ui.detailPage-1)*3+i] or '',white,.46) end
end
local function effects(x,a)
 for i,k in ipairs(effectNames) do
  btn(x+16+(i-1)*134,310,128,k,function() ui.effect=i;ui.repeating=nil;ui.search=false end,i==ui.effect and not ui.search)
 end
 btn(x+347,360,198,ui.search and 'ROSTER' or 'FIND EFFECT',function() ui.search=not ui.search;ui.repeating=nil end,ui.search)
 if ui.search then
  text(x+18,367,'GAME EFFECTS',gold,.51)
  text(x+18,417,'USE selects an effect. APPLY starts it.',white,.52)
  text(x+18,467,'Catalog-only entries have no action.',muted,.52)
  return
 end
 text(x+18,367,({'Movement penalty for 10s','Speed bonus for 7s','9 damage per pulse','100 damage per pulse'})[ui.effect],muted,.51)
 stepper(x+16,410,530,'INTERVAL  (s)  ','effectTenths',5,36000,10)
 btn(x+16,460,256,'APPLY',function()
  if ui.wait or ui.repeating then return end
  ui.interval=ui.effectTenths/5 -- capture the committed interval in half-seconds
  send(effectKeys[ui.effect],a.id)
  if ui.wait and ui.repeatArmed then ui.repeating=tonumber(ui.s.seq)+ui.interval*2 end
 end)
 btn(x+280,460,266,ui.repeating and 'STOP REPEAT' or (ui.repeatArmed and 'REPEAT ARMED' or 'REPEAT'),function()
  ui.repeatArmed=not ui.repeatArmed;ui.repeating=nil
 end,ui.repeatArmed)
end
local function battle(x,a)
 local function nextView() ui.waves=not ui.waves;ui.confirm=nil end
 local function options() ui.battleOptions=not ui.battleOptions;ui.confirm=nil end
 local shipKey=ui.waves and 'waveRandomShip' or 'randomShip'
 local levelKey=ui.waves and 'waveRandomLevel' or 'randomLevel'
 local difficulty=ui.waves and 'waveLevel' or 'battleLevel'
 local function launch()
  local hull=ui.spawnHull
  if ui[shipKey] then hull=0
  elseif hull==0 then
   -- The batch protocol uses zero for random, never for the selected hull.
   hull=hullIndex(a)
   if not hull then ui.notice='SELECT HULL';return end
  end
  local level=ui[levelKey] and 0 or ui[difficulty]
  local profile=ui.useBuild and ' '..encoded() or ''
  if ui.waves then
   send('waves',a.id,ui.waveCount,ui.first,ui.step,table.concat({ui.gap,hull,level,ui.waveSide},' ')..profile)
  else send('battle',a.id,ui.blue,ui.red,level,hull..profile) end
 end
 if ui.battleOptions then
  chooseHull(x+16,360,'spawnHull')
  stepper(x+354,360,192,'LV ',difficulty,1,10)
  btn(x+16,410,260,'RANDOM SHIPS',function() ui[shipKey]=not ui[shipKey] end,ui[shipKey])
  btn(x+285,410,261,'RANDOM LEVEL',function() ui[levelKey]=not ui[levelKey] end,ui[levelKey])
  btn(x+16,460,169,ui.waves and 'WAVES' or 'BATTLE',options)
  if ui.waves then
   btn(x+193,460,169,'TEAM  0'..ui.waveSide,function() ui.waveSide=3-ui.waveSide end)
  else btn(x+193,460,169,'STOP QUEUE',function() send('stopqueue',0) end) end
  btn(x+370,460,176,'STOP Q + WAVES',function() send('stopships',0) end)
  return
 end
 btn(x+16,460,114,ui.waves and 'BATTLE' or 'WAVES',nextView)
 btn(x+138,460,128,'OPTIONS',options)
 if ui.waves then
  stepper(x+16,360,260,'WAVES ','waveCount',1,50)
  stepper(x+285,360,261,'FIRST ','first',1,16)
  stepper(x+16,410,260,'STEP ','step',0,10)
  stepper(x+285,410,261,'GAP (s) ','gap',10,3600)
  confirmed(x+274,460,157,'START T'..ui.waveSide,'waves',launch)
  btn(x+439,460,107,'STOP',function() send('stopwaves',0) end)
 else
  local presets={{'1v1',0,1},{'3v3',2,3},{'5v5',4,5},{'10v10',9,10},{'16v16 MAX',15,16},{'PLAYER vs 10',0,10}}
  local preset=presets[ui.preset]
  stepper(x+16,360,260,'BLUE ','blue',0,16)
  stepper(x+285,360,261,'RED ','red',0,16)
  btn(x+16,410,260,'PRESET  '..preset[1],function()
   ui.preset=ui.preset%#presets+1;ui.confirm=nil
  end)
  btn(x+285,410,261,'USE COUNTS',function()
   ui.blue,ui.red=preset[2],preset[3];ui.confirm=nil
  end)
  confirmed(x+274,460,272,'ADD BOTS','battle',launch)
 end
end
local function spawn(x,a,s)
 for i,name in ipairs({'SHIPS','ESCORT','RANGE','BATTLE'}) do
  btn(x+16+(i-1)*134,310,128,name,function() ui.spawnPage=i;ui.confirm=nil end,ui.spawnPage==i)
 end
 if ui.spawnPage==1 then
  chooseHull(x+16,360,'spawnHull')
  btn(x+354,360,192,'TEAM  0'..ui.side,function() ui.side=3-ui.side;ui.confirm=nil end)
  stepper(x+16,410,225,'LV  ','spawnLevel',1,10)
  stepper(x+249,410,210,'N  ','qty',1,16)
  btn(x+467,410,79,'GOD',function() ui.spawnGod=not ui.spawnGod;ui.confirm=nil end,ui.spawnGod)
  confirmed(x+16,460,118,'QUEUE '..ui.qty,'queue',function()
   send('queue',a.id,ui.spawnHull,ui.side,ui.spawnLevel,ui.qty..' '..(ui.spawnGod and '1' or '0')..(ui.useBuild and ' '..encoded() or ''))
  end)
  btn(x+141,460,126,'STOP ALL',function() send('stopships',0) end)
  confirmed(x+274,460,126,'UNDO LAST','undolast',function() send('undolast',0) end)
  confirmed(x+407,460,139,'UNDO BATCH','undo',function() send('undo',0) end)
 elseif ui.spawnPage==2 then
  local names={'BEAM','GUNNER','HEALER','KAMIKAZE','MISSILE','SHIELD'}
  for i,name in ipairs(names) do
   btn(x+16+(i-1)%3*179,360+math.floor((i-1)/3)*50,172,name,function() ui.frigate=i;ui.confirm=nil end,ui.frigate==i)
  end
  stepper(x+16,460,205,'N  ','escorts',1,20)
  confirmed(x+229,460,155,'DEPLOY','escort',function() send('escort',a.id,ui.frigate,ui.escorts) end)
  confirmed(x+391,460,155,'CLEAR','disband',function() send('disband',a.id) end)
 elseif ui.spawnPage==3 then
  chooseHull(x+16,360,'spawnHull')
  btn(x+354,360,192,'TEAM  0'..ui.rangeSide,function() ui.rangeSide=3-ui.rangeSide;ui.confirm=nil end)
  btn(x+16,410,345,'EFFECT   /   '..(effectNames[ui.testEffect] or 'NONE'),function()
   ui.testEffect=({[0]=4,[4]=1,[1]=2,[2]=3,[3]=0})[ui.testEffect];ui.confirm=nil
  end)
  confirmed(x+369,410,177,'APPLY ALL','rangefx',function() send('rangefx',0,ui.testEffect) end)
  confirmed(x+16,460,345,'DEPLOY STATIONARY TARGET','range',function() send('range',a.id,ui.spawnHull,ui.rangeSide,ui.testEffect) end)
  confirmed(x+369,460,177,'UNDO LAST','undolast',function() send('undolast',0) end)
 else battle(x,a) end
end

local function drawControls(s,a)
 local x=46
 local tabs={'SHIP','STATS','AI','LOG','EFFECT','SPAWN'}
 for i,label in ipairs(tabs) do btn(x+(i-1)*95,169,95,label,function() ui.tab=i;ui.confirm=nil;ui.repeating=nil;ui.point=nil;if i==2 then ui.list=true end end,ui.tab==i) end
 frame(x,221,570,658,edge,panel)
 box(x+2,223,566,38,bar)
 if ui.tab==4 then
  text(x+18,240,'SESSION  /  '..#ui.logs..' EVENTS',gold)
  for i=1,12 do
   local entry=ui.logs[i+ui.offset]
   if entry then text(x+18,249+i*39,short(entry,42),white,.5) end
  end
  btn(x+16,755,123,'OLDER',function() ui.offset=math.min(math.max(0,#ui.logs-12),ui.offset+10) end)
  btn(x+145,755,119,'LATEST',function() ui.offset=0 end)
  btn(x+270,755,140,'FOLLOW',function() ui.follow=not ui.follow;ui.offset=0 end,ui.follow)
  btn(x+417,755,131,'CLEAR',function() ui.logs={};ui.offset=0 end)
  btn(x+16,809,530,'EXPORT  /  FLEET LOG',function()
   ui.notice=write('Fleet.log',table.concat(ui.logs,'\n')) and 'SAVED  /  PrivateSpace / Fleet / Fleet.log' or 'WRITE FAILED'
  end);return
 end
 if a then
  local title=a.ship:upper()..'   '..a.hp..' / '..a.mx..' HP'..(a.god and '  GOD' or '')
  text(x+18,228,title,white,math.min(.67,522/(#title*23)))
  local detail=ui.position and ('X '..a.x..'   Y '..a.y..'   Z '..a.z)
   or ('T'..a.team..'  #'..a.num..(a.bot and (a.level>0 and '  L'..a.level or '  AI') or '')..'  '..short(a.name,17))
  if ui.tab~=2 then
   text(x+18,270,detail,white,.49)
   btn(x+450,263,96,ui.position and 'PILOT' or 'XYZ',function() ui.position=not ui.position end)
  end
  if ui.tab==1 then controls(x,a)
  elseif ui.tab==2 then stats(x,a)
  elseif ui.tab==5 then effects(x,a);if ui.search then searchEffects(x);return end
  elseif ui.tab==6 then spawn(x,a,s)
  elseif ui.tab==3 then
   stepper(x+16,310,300,'LEVEL  ','level',1,10)
   if a.bot then btn(x+324,310,222,'APPLY',function() send('level',a.id,ui.level) end) end
   for i,name in ipairs({'BLUE','RED'}) do
    confirmed(x+16+(i-1)*269,360,261,'CLEAR '..name..' AI','del'..i,function() send('purge',0,i) end)
   end
   btn(x+16,410,96,'SLOT '..ui.roster,function() ui.roster=ui.roster%4+1;ui.confirm=nil end)
   btn(x+118,410,122,ui.scenario and 'V20 JSON' or 'LOCAL',function() ui.scenario=not ui.scenario;ui.confirm=nil end,ui.scenario)
   confirmed(x+246,410,147,'SAVE ROSTER','save',function() send('save',0,ui.roster,ui.scenario and 1 or 0) end)
   confirmed(x+399,410,147,'ADD SAVED','load',function()
    send('load',0,ui.roster,ui.scenario and 1 or 0,0,ui.useBuild and encoded() or nil)
   end)
   for i,name in ipairs({'BLUE','RED'}) do
    local on=s.guard and s.guard[i]
    confirmed(x+16+(i-1)*269,460,261,name..' GUARD '..(on and 'ON' or 'OFF'),'guard'..i,function()
     send('guard',0,i,on and 0 or 1)
    end)
   end
  end
 else text(x+18,239,'Select a ship',muted) end
 local blue,rows=0,{}
 for _,v in ipairs(s.roster) do
  if v.team==1 then blue=blue+1 end
  if ui.filter==0 or ui.filter==v.team then rows[#rows+1]=v end
 end
 text(x+18,523,'T1 '..blue..'   T2 '..(#s.roster-blue),gold,.55)
 btn(x+193,518,103,({'ALL','BLUE','RED'})[ui.filter+1],function() ui.filter=(ui.filter+1)%3;ui.page=0 end,ui.filter~=0)
 btn(x+302,518,76,'<',function() ui.page=math.max(0,ui.page-1) end)
 btn(x+384,518,76,'>',function() if (ui.page+1)*6<#rows then ui.page=ui.page+1 end end)
 btn(x+466,518,88,({'TEAM','HP','NAME'})[ui.sort],function() ui.sort=ui.sort%3+1;ui.page=0 end)
 ui.page=math.min(ui.page,math.max(0,math.ceil(#rows/6)-1))

 table.sort(rows,function(a,b)
  if ui.sort==2 then
   local x,y=a.sortHP or a.hp,b.sortHP or b.hp
   if x~=y then return x<y end
  end
  if ui.sort==3 and a.name~=b.name then return a.name<b.name end
  return a.team<b.team or (a.team==b.team and a.num<b.num)
 end)
 for i=1,6 do
  local v=rows[i+ui.page*6]
  if v then
   local y=570+(i-1)*50
   if v.dead then
    box(x+12,y,546,44,shade)
    box(x+12,y,5,44,outline)
    text(x+27,y+6,'T'..v.team,muted,.5)
    text(x+72,y+6,short(v.name,11),muted,.56)
    text(x+232,y+6,v.ship,muted,math.min(.56,180/(#v.ship*23)))
    text(x+423,y+6,'DESTROYED',muted,.48)
   else
   box(x+12,y,546,44,a==v and button or black)
   box(x+12,y+44,546,1,edge)
   box(x+12,y,5,44,teamColor[v.team])
   text(x+27,y+6,v.bot and (v.level>0 and 'L'..v.level or 'AI') or 'P'..v.team,teamColor[v.team],.5)
   text(x+72,y+6,short(v.name,11),a==v and gold or white,.56)
   text(x+232,y+6,v.ship,muted,math.min(.56,180/(#v.ship*23)))
   text(x+423,y+6,tostring(v.hp),white,.55)
   box(x+435,y+36,math.max(1,102*math.min(1,v.hp/math.max(1,v.mx))),3,teamColor[v.team])
   region(x+12,y,546,44,function() selectShip(v) end)
   end
  end
 end
end
-- A close ends the watch lease, so the sequence and round suffix can change.
-- Keep plain display data for one match only. Never keep a snapshot, a pending
-- action, an Unreal object, a callback or any authorization to send a request.
local remembered
local displayFields=[[
 tab speed team position index page sort filter
 stat list profiles slot useBuild
 roster scenario logs follow offset
 effect effectTenths repeatArmed search query lastQuery matches result detailRow detailLines detailPage
 spawnPage spawnHull side spawnLevel qty spawnGod frigate escorts rangeSide testEffect
 battleOptions preset blue red battleLevel randomShip randomLevel
 waves waveCount first step gap waveSide waveLevel waveRandomShip waveRandomLevel
 show bases mines jump frigates focus zoom center pan
]]
local function rememberPanel(panel)
 local s=panel.s
 if not s then return end
 local values={}
 for key in displayFields:gmatch('%w+') do values[key]=panel[key] end
 values.profiles[panel.slot]=panel.build
 local a=s.byid[panel.id]
 local e=panel.edit
 if e and not e.all then
  local x=tonumber(e.input)
  x=x and math.floor(x*e.scale+.5)
  if not x or x<e.low or x>e.high then e=nil end
 end
 remembered={
  profile=panel.profile,launch=s.token:match('^(%x+)%-'),mode=s.mode,
  pilot=panel.pilot,world=panel.world,right=panel.right,values=values,
  ship=a and {id=a.id,num=a.num,bot=a.bot,ship=a.ship,level=panel.level},
  draft=e and {key=e.key,input=e.input,all=e.all,error=e.error}
 }
end
local function restorePanel(panel,s)
 local saved=remembered
 remembered=nil
 if not saved or saved.profile~=panel.profile or saved.pilot~=panel.pilot or
    saved.right~=panel.right or panel.right~=s.right or saved.world~=panel.world or
    saved.mode~=s.mode or saved.launch~=s.token:match('^(%x+)%-') then return end
 for key,value in pairs(saved.values) do panel[key]=value end
 panel.build=panel.profiles[panel.slot]
 local target=saved.ship
 local a=target and s.byid[target.id]
 if a and a.num==target.num and a.bot==target.bot and a.ship==target.ship then
  panel.id=a.id;panel.target={num=a.num,team=a.team,name=a.name,ship=a.ship,bot=a.bot};panel.level=target.level;panel.resumeEdit=saved.draft
 elseif saved.draft and saved.draft.key=='speed' then
  panel.resumeEdit=saved.draft
 end
end
-- Hiding releases game input immediately. Only the authenticated session survives.
local function dismiss()
 if ui.hidden then return end
 ui.hidden=true;ui.click=nil;ui.confirm=nil;ui.point=nil;ui.repeating=nil
 ui.canvas:SetVisibility(1)
 ui.pc.bShowMouseCursor=ui.cursor
 StaticFindObject('/Script/UMG.Default__WidgetBlueprintLibrary'):SetInputMode_GameOnly(ui.pc)
end
-- Viewport size is in pixels. UMG placement and mouse input use DPI-scaled units.
local function fitPanel(panel)
 local layout=StaticFindObject('/Script/UMG.Default__WidgetLayoutLibrary')
 local viewport=layout:GetViewportSize(panel.pc)
 local dpi=layout:GetViewportScale(panel.pc)
 if viewport.X<=0 or viewport.Y<=0 or dpi<=0 then
  panel.click=nil
  return false
 end
 if viewport.X==panel.screenWidth and viewport.Y==panel.screenHeight and dpi==panel.dpi then return true end
 local scale=math.min(viewport.X/1720,viewport.Y/1020)/dpi
 local x,y=(viewport.X/dpi-1690*scale)/2,(viewport.Y/dpi-990*scale)/2
 panel.canvasSlot:SetPosition({X=x,Y=y})
 panel.canvas:SetRenderScale({X=scale,Y=scale})
 panel.x,panel.y,panel.scale,panel.dpi=x,y,scale,dpi
 panel.screenWidth,panel.screenHeight=viewport.X,viewport.Y
 -- A click from the old layout must never trigger a different control.
 panel.click=nil
 return true
end
local function eventLabel(event)
 local applied,skipped=event:match('^APPLIED_(%d+)_SKIP_(%d+)$')
 if not applied then return event:gsub('_',' ') end
 if skipped=='0' then return applied..' APPLIED' end
 return applied..' OK '..skipped..' SKIP'
end

local function reveal()
 if not valid(ui.pc) or not valid(ui.canvas) or not valid(ui.hud) or
    ui.pc:GetWorld():GetAddress()~=ui.world or ownerPilot(ui.pc)~=ui.pilot then close();return end
 local profile,right=grant()
 if profile~=ui.authorization or right~=ui.right then close();return end
 if ui.pc.bShowMouseCursor or not fitPanel(ui) then return end
 ui.hidden=false;ui.redraw=true;ui.click=nil
 ui.canvas:SetVisibility(0)
 ui.pc.bShowMouseCursor=true
 StaticFindObject('/Script/UMG.Default__WidgetBlueprintLibrary'):SetInputMode_UIOnly(ui.pc,ui.canvas,0)
 paint()
end
paint=function()
 ui.count=0;ui.pool.Border.used=0;ui.pool.TextBlock.used=0;ui.regions={};ui.tick=(ui.tick or 0)+1
 frame(0,0,1690,990,outline,black)
 frame(6,6,1678,978,rim,black)
 box(8,8,1674,67,shade)
 box(8,8,489,67,bar)
 box(8,75,1674,2,edge)
 text(42,22,'F L E E T   C O M M A N D',white,.8)
 box(496,24,2,35,outline)
 text(520,25,short(ui.profile,19),muted,.59)
 confirmed(1225,20,182,'STOP FLEET','stop_session',function() close() end)
 text(1430,29,'F1   HIDE',muted,.55)
 region(1420,15,168,53,dismiss)
 frame(1590,9,90,54,outline,grid)
 box(1593,12,84,21,edge)
 text(1624,13,'X',white,.92)
 region(1590,9,90,54,dismiss)
 box(32,152,1626,1.5,edge)
 box(626,154,1.5,740,edge)
 frame(638,162,1009,727,edge,black)
 local s=ui.s
 if s then
  local a=s.byid[ui.id]
  if not a and ui.target then
   for _,v in ipairs(s.players) do
    local t=ui.target
    if v.num==t.num and v.team==t.team and v.bot==t.bot and v.name==t.name and v.ship==t.ship then
     ui.id=v.id;a=v;break
    end
   end
  elseif not a and s.players[1] then
   a=s.players[1]
   for _,v in ipairs(s.players) do if v.num==ui.pc.PlayerState.PlayerId then a=v;break end end
   selectShip(a)
  end
  numberField(46,94,180,'SPEED  ','speed',ui.speed,5,500,100,function(v) ui.speed=v end,'x')
  btn(233,94,58,'-',function() ui.speed=math.max(5,ui.speed-5) end)
  btn(298,94,58,'+',function() ui.speed=math.min(500,ui.speed+5) end)
  btn(364,94,120,'APPLY',function() send('speed',0,ui.speed) end)
  btn(491,94,125,'RESET',function() ui.speed=100;send('speed',0,100) end)
  text(650,101,'BOT ACTIONS',amber,.58)
  btn(844,94,166,({'ALL','BLUE','RED'})[ui.team+1],function() ui.team=(ui.team+1)%3 end)
  for i,op in ipairs({'heal','protect','release'}) do
   btn(1022+(i-1)*210,94,199,({'HEAL','GOD ON','GOD OFF'})[i],function() send(op,0,ui.team) end)
  end
  local plans=0
  for _ in pairs(s.respawn or {}) do plans=plans+1 end
  text(891,14,'ON RESPAWN   /   '..plans..' ACTIVE',plans>0 and gold or muted,.53)
  text(891,43,short(ui.right:upper()..' / '..eventLabel(s.event),26),muted,.49)
  drawControls(s,a)
  if not a and ui.tab==2 and ui.list then
   box(640,163,1006,714,panel)
   text(690,280,'WAITING FOR SHIP',amber,.9)
   text(690,360,'Select another ship or wait for the same pilot and hull.',muted,.61)
   btn(690,440,208,'SHOW MAP',function() ui.list=false end)
  elseif not (a and ui.tab==2 and ui.list) then
  text(648,176,'TACTICAL MAP',white,.68)
  for i,label in ipairs({'BLUE','RED'}) do btn(850+(i-1)*98,169,92,label,function() ui.show[i]=not ui.show[i] end,ui.show[i]) end
  btn(1046,169,110,'JUMP',function() ui.jump=not ui.jump end,ui.jump)
  btn(1163,169,66,'-',function() zoom(-1) end)
  btn(1236,169,66,'+',function() zoom(1) end)
  btn(1310,169,147,'RESET',function() ui.pan=nil;ui.zoom=1;ui.center=false;ui.focus=nil;ui.point=nil end)
  btn(1465,169,181,'CENTER',function()
   if a then for _,q in ipairs(s.sectors) do if playable(q) and contains(q,a) then ui.pan=nil;ui.point=nil;ui.focus=q.i;ui.center=true;ui.zoom=2;break end end end
  end)
  drawMap(s,a)
  end
  if ui.point then
   btn(1290,913,172,'MOVE',function() local p=ui.point;send('move',ui.id,p.i,p.x,p.y);ui.point=nil end,true)
   btn(1470,913,175,'CANCEL',function() ui.point=nil;ui.notice='READY' end)
  end
 else text(50,191,'Waiting for the managed server...',muted) end
 box(44,896,1602,2,field)
 text(46,918,short(ui.notice,43),amber,.58)
 if ui.edit then
  local e=ui.edit
  local limits=formatted(e.low,e.scale)..' - '..formatted(e.high,e.scale)
  text(634,918,limits..'    ENTER  /  SET     ESC  /  CANCEL',e.error and amber or gold,.49)
 elseif ui.tab==2 then text(744,918,'F1 keeps profiles active. Stop Fleet ends them.',muted,.56)
 elseif not ui.point then text(844,918,'RIGHT-CLICK   /   SHIP ACTIONS OR DESTINATION',muted,.53) end
 for _,pool in pairs(ui.pool) do
  for i=pool.used+1,#pool do
   local a=pool[i]
   if not a.hidden then a.obj:SetVisibility(1);a.hidden=true end
  end
 end
end
close=function(keep)
 local old=ui
 active=false;ui=nil
 if not old then return end
 if keep then rememberPanel(old) else remembered=nil end
 if grant()==old.authorization then write((old.authorization=='Solo' or old.authorization=='Room') and old.authorization..'.watch' or 'watch','0') end
 if valid(old.canvas) then old.canvas:RemoveFromParent() end
 if not old.hidden and valid(old.pc) then
  old.pc.bShowMouseCursor=old.cursor
  if not old.cursor then StaticFindObject('/Script/UMG.Default__WidgetBlueprintLibrary'):SetInputMode_GameOnly(old.pc) end
 end
end
local function open()
 local profile,right=grant()
 if not profile then return end
 local w=FindFirstOf("W_MainHUD_01_C")
 if not valid(w) then return end
 local pc=w:GetOwningPlayer()
 if not valid(pc) or pc.bShowMouseCursor then return end
 local pilot=ownerPilot(pc)
 if not pilot then
  print('[FleetConsole] Owner not present\n');return
 end
 local root=w.WidgetTree.RootWidget
 if not valid(root) or root:GetClass():GetFName():ToString()~='CanvasPanel' then return end
 local canvas=StaticConstructObject(StaticFindObject('/Script/UMG.CanvasPanel'),w.WidgetTree)
 local slot=root:AddChildToCanvas(canvas)
 slot:SetSize({X=1690,Y=990});slot:SetZOrder(9000)
 canvas:SetRenderTransformPivot({X=0,Y=0})
 canvas:SetVisibility(0)
 ui={hud=w,pc=pc,world=pc:GetWorld():GetAddress(),tree=w.WidgetTree,canvas=canvas,profile=profile,right=right,
  authorization=profile,pilot=pilot,lookup=tostring(os.time())..tostring(math.random(100000,999999)),scans=0,
  effect=1,interval=1,query='',spawnPage=1,qty=1,escorts=1,frigate=1,slot=1,build={},profiles={},testEffect=0,follow=true,offset=0,
  bases=true,mines=true,frigates=true,blue=4,red=5,preset=1,battleLevel=5,waveLevel=5,waveSide=2,
  roster=1,spawnLevel=5,spawnHull=28,rangeSide=1,effectTenths=5,filter=0,waveCount=5,step=2,first=2,gap=60,
  side=1,index=0,stat=0,page=0,sort=1,team=0,tab=1,zoom=1,jump=true,speed=100,show={true,true},pool={Border={},TextBlock={}},logs={},cursor=pc.bShowMouseCursor,
  notice='READY',canvasSlot=slot,born=os.time()}
 if not fitPanel(ui) then canvas:RemoveFromParent();ui=nil;return end
 active=true
 heartbeat()
 paint()
 pc.bShowMouseCursor=true
 StaticFindObject('/Script/UMG.Default__WidgetBlueprintLibrary'):SetInputMode_UIOnly(pc,canvas,0)
end
local function safe(fn)
 local ok,err=pcall(fn)
 if not ok then print('[FleetConsole] '..tostring(err)..'\n');pcall(close) end
end
local function toggle()
 if not active then open() elseif ui.hidden then reveal() else dismiss() end
end
RegisterKeyBind(Key.F1,function() ExecuteInGameThread(function()
 if active or grant() then print('[FleetConsole] F1\n');safe(toggle)
 else print('[FleetConsole] Disabled in Server Manager\n') end
end) end)
local function dispatchClick(event)
  if not active or ui.hidden or not valid(ui.pc) or event.frame~=ui.tick then return end
  local x,y,right=event.x,event.y,event.right
  for i=#ui.regions,1,-1 do
   local r=ui.regions[i]
   if x>=r.x and x<r.x+r.w and y>=r.y and y<r.y+r.h then
    if r.fn~=dismiss and ui.edit and ui.edit.key~=r.input and not finishEdit(false) then
     local e=ui.edit
     ui.notice='INVALID  /  '..formatted(e.low,e.scale)..' - '..formatted(e.high,e.scale)..'  /  CANCELED'
     finishEdit(true)
     return
    end
    if not right or (not (ui.tab==2 and ui.list) and x>=640 and y>=227 and y<=887) then r.fn(x,y,right) end
    if active then ui.redraw=true end;return
   end
  end
end
local function flushClick()
 if not ui.click then return end
 local event=ui.click;ui.click=nil
 dispatchClick(event)
end
local function bindNumber(name,value,shift)
 local function pressed()
  if not active or ui.hidden then return end
  ExecuteInGameThread(function() safe(function()
   if not active or ui.hidden then return end
   if ui.click then fitPanel(ui) end
   flushClick()
   if active and not ui.hidden and ui.edit then typeNumber(value) end
  end) end)
 end
 if shift then RegisterKeyBind(Key[name],{ModifierKey.SHIFT},pressed)
 else RegisterKeyBind(Key[name],pressed) end
end
for i,k in ipairs({'ZERO','ONE','TWO','THREE','FOUR','FIVE','SIX','SEVEN','EIGHT','NINE'}) do
 bindNumber(k,tostring(i-1))
 bindNumber('NUM_'..k,tostring(i-1))
 bindNumber(k,tostring(i-1),true)
end
for _,k in ipairs({'DECIMAL','OEM_PERIOD','OEM_COMMA','SEPARATOR'}) do bindNumber(k,'.') end
for _,k in ipairs({'BACKSPACE','DEL','ESCAPE','RETURN'}) do bindNumber(k,k) end
local function click(right)
 if not active or ui.hidden then return end
 ExecuteInGameThread(function() safe(function()
  if not active or ui.hidden or not valid(ui.pc) then return end
  local layout=StaticFindObject('/Script/UMG.Default__WidgetLayoutLibrary')
  local p=layout:GetMousePositionOnViewport(ui.pc)
  ui.click={right=right,frame=ui.tick,x=(p.X-ui.x)/ui.scale,y=(p.Y-ui.y)/ui.scale}
 end) end)
end
RegisterKeyBind(Key.LEFT_MOUSE_BUTTON,function() click(false) end)
RegisterKeyBind(Key.RIGHT_MOUSE_BUTTON,function() click(true) end)
local function update()
 if not active then return end
 local profile,right=grant()
 if profile~=ui.authorization or right~=ui.right or not valid(ui.hud) or not valid(ui.pc) or not valid(ui.canvas) then close();return end
 if ui.pc:GetWorld():GetAddress()~=ui.world or ownerPilot(ui.pc)~=ui.pilot then close();return end
 if ui.profile=='Automatic' then
  ui.scans=ui.scans+1
  local candidate,launch=discover()
  if candidate and ui.scans>=3 then
   ui.profile=candidate;ui.launch=launch;ui.born=os.time()
   print('[FleetConsole] Matched '..candidate..'\n')
  elseif os.time()-ui.born>5 then
   print('[FleetConsole] '..(launch or 'No local match')..'\n');close();return
  else heartbeat();return end
 end
 heartbeat()
 profile=ui.profile
 local s=decode(profile)
 if s and ui.launch and s.token:match('^(%x+)%-')~=ui.launch then s=nil end
 if not s then if os.time()-ui.born>3 then close() end;return end
 if ui.s and s.token~=ui.s.token then close();return end
 if not ui.s then restorePanel(ui,s) end
 if ui.id and not s.byid[ui.id] then
  -- Invalidate callbacks from the former pawn once. Later frames must accept clicks.
  ui.id=nil;ui.point=nil;ui.edit=nil;ui.click=nil;ui.repeating=nil;ui.confirm=nil
  ui.redraw=true
 end
 if not ui.hidden then fitPanel(ui) end
 if ui.click~=nil then
  flushClick()
  if not active then return end
 end
 if ui.s and s.seq==ui.s.seq and not ui.redraw then return end
 ui.redraw=nil
 ui.born=os.time()
 if ui.wait and (tonumber(s.ack)>=tonumber(ui.wait) or tonumber(s.seq)>tonumber(ui.wait)+5) then
  ui.notice=ui.wait==s.ack and s.status or 'EXPIRED'
  if ui.notice=='ON_RESPAWN' then ui.notice='RESPAWN PROFILE SAVED'
  elseif ui.notice=='PROFILE_STOPPED' then ui.notice='RESPAWN OFF' end
  if not ui.follow then ui.offset=math.min(88,ui.offset+1) end
  table.insert(ui.logs,1,os.date('%H:%M:%S')..'   '..ui.command..'  /  '..ui.notice);ui.logs[101]=nil;ui.wait=nil
  if ui.repeating and ui.notice~='ADDED' and ui.notice~='OK' then ui.repeating=nil end
 end
 ui.s=s
 if ui.repeating and not ui.wait and tonumber(s.seq)>=ui.repeating then
  if s.byid[ui.id] and ui.right=='control' then
   send(effectKeys[ui.effect],ui.id);ui.repeating=tonumber(s.seq)+ui.interval*2
  else ui.repeating=nil end
 end
 if ui.hidden then return end
 paint()
 ui.resumeEdit=nil
end
LoopAsync(200,function()
 if busy or not active then return end
 busy=true
 ExecuteInGameThread(function()
  safe(function()
   update()
  end)
  busy=false
 end)
end)

-- Resolve only existing replicas in this world. No command, targeting,
-- visibility or permission changes. Native low HP and death always win.
do
 local samples,epoch={},nil
 local function replicated(ctx)
  if not next(samples) then return end
  local h=ctx:get()
  local key=h:GetAddress()
  local a=samples[key]
  if not a then return end
  local p=h:GetOwner()
  if valid(p) and valid(p.PlayerState) and p.PlayerState.PlayerId==a.id and p.PlayerState.Team==a.team
     and p:GetWorld():GetAddress()==epoch and h:GetCurrentHealth()==1048575 and h:GetMaxHealth()>=a.hp and math.abs(os.time()-a.time)<=1 then
   h.CurrentHealth.R_Value=a.hp
  else
   samples[key]=nil
  end
 end
 pcall(RegisterHook,'/Script/spacegame.HealthComponent:OnRep_CurrentHealth',replicated)
 local function lookup(pc,w,id)
  local s=pc.PlayerState
  if s.PlayerId==id then return pc.Pawn,s end
  local found
  w.GameState.PlayerArray:ForEach(function(_,entry)
   local other=entry:get()
   if valid(other) and other.PlayerId==id then found=other end
  end)
  if not found or found.bIsInactive or found.bOnlySpectator then return end
  local link=found.AssociatedShipPawn
  local ok,p=pcall(function()return link:Get()end)
  return ok and p or link,found
 end
 local function receiveHull(ctx,msg,kind,amount)
  local mode,id=kind:get():ToString():match('^Makichika_Hull(%a+)_v1_(%d+)$')
  if mode~='Max' and mode~='Now' then return end
  local value=-amount:get()
  if not (value>=1048575 and value<=10000000 and value%1==0) or msg:get():ToString()~='' then return end
  local pc=ctx:get()
  if not valid(pc) or not valid(pc.PlayerState) or pc.PlayerState.bOnlySpectator or pc.PlayerState.bIsInactive then return end
  local w=pc:GetWorld()
  if not valid(w) or valid(w.AuthorityGameMode) then return end
  if epoch~=w:GetAddress() then epoch=w:GetAddress();samples={} end
  local p,s=lookup(pc,w,tonumber(id))
  if not valid(p) or not valid(s) or not valid(p.PlayerState) or p.PlayerState:GetAddress()~=s:GetAddress()
     or p:GetWorld():GetAddress()~=epoch then return end
  -- Radar contact is authoritative on the server. Client-side detection
  -- flags on other ships can be stale. Let the native HUD control visibility.
  if s.Team~=pc.PlayerState.Team and (not valid(pc.Pawn) or pc.Pawn:HasBeenJammed()
      or (p:IsCloaked() and not p:IsCloakRevealed())) then return end
  local h=p.HealthComponent
  if not valid(h) or h:GetCurrentHealth()<=0 or h:GetMaxHealth()<1048575 then return end
  if mode=='Max' then
   h.R_MaxHealth.R_Value=value
  elseif h:GetCurrentHealth()>=1048575 and value<=h:GetMaxHealth() then
   local now=os.time()
   for k,a in pairs(samples) do if math.abs(now-a.time)>1 then samples[k]=nil end end
   samples[h:GetAddress()]={hp=value,time=now,id=s.PlayerId,team=s.Team}
   h.CurrentHealth.R_Value=value
  end
 end
 pcall(RegisterHook,'/Script/Engine.PlayerController:ClientMessage',function(...)
  pcall(receiveHull,...)
 end)
end
