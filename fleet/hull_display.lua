-- Resolve only existing replicas in this world. No command, targeting,
-- visibility or permission changes. Native low HP and death always win.
do
 -- Dedicated passive mod. Never register native property notifications
 -- or retain any engine object. Replication may overwrite the integer
 -- after ClientMessage. Recheck only recent scalar samples on the game thread.
 local pending={}
 local function valid(o) return o and o:IsValid() end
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
 local function resolve(pc,id)
  if not valid(pc) or not valid(pc.PlayerState) or pc.PlayerState.bOnlySpectator or pc.PlayerState.bIsInactive then return end
  local w=pc:GetWorld()
  if not valid(w) or valid(w.AuthorityGameMode) then return end
  local epoch=w:GetAddress()
  local p,s=lookup(pc,w,id)
  if not valid(p) or not valid(s) or not valid(p.PlayerState) or p.PlayerState:GetAddress()~=s:GetAddress()
     or p:GetWorld():GetAddress()~=epoch then return end
  if s.Team~=pc.PlayerState.Team and (not valid(pc.Pawn) or pc.Pawn:HasBeenJammed()
      or (p:IsCloaked() and not p:IsCloakRevealed())) then return end
  local h=p.HealthComponent
  if not valid(h) or h:GetCurrentHealth()<=0 or h:GetMaxHealth()<1048575 then return end
  return h,epoch,s.Team,pc.PlayerState.Team
 end
 local function refresh()
  if not next(pending) then return end
  local hud=FindFirstOf('W_MainHUD_01_C')
  if not valid(hud) then pending={};return end
  local pc=hud:GetOwningPlayer()
  for id,r in pairs(pending) do
   local h,epoch,team,viewer=resolve(pc,id)
   if not h or epoch~=r.epoch or h:GetAddress()~=r.addr or team~=r.team or viewer~=r.viewer
      or h:GetMaxHealth()~=r.mx or h:GetCurrentHealth()<1048575
      or r.left<=0 or math.abs(os.time()-r.time)>1 then
    pending[id]=nil
   else
    r.left=r.left-1
    if h:GetCurrentHealth()==1048575 then h.CurrentHealth.R_Value=r.hp end
   end
  end
 end
 LoopInGameThreadWithDelay(32,function()
  if not pcall(refresh) then pending={} end
  return false
 end)
 local function receiveHull(ctx,msg,kind,amount)
  local mode,id=kind:get():ToString():match('^Makichika_Hull(%a+)_v1_(%d+)$')
  if mode~='Max' and mode~='Now' then return end
  local value=-amount:get()
  if not (value>=1048575 and value<=10000000 and value%1==0) or msg:get():ToString()~='' then return end
  id=tonumber(id)
  local h,epoch,team,viewer=resolve(ctx:get(),id)
  if not h then pending[id]=nil;return end
  if mode=='Max' then
   if value~=h:GetMaxHealth() then pending[id]=nil end
   h.R_MaxHealth.R_Value=value
  else
   pending[id]=nil
   if h:GetCurrentHealth()>=1048575 and value<=h:GetMaxHealth() then
    h.CurrentHealth.R_Value=value
    if value>1048575 then
     pending[id]={addr=h:GetAddress(),epoch=epoch,team=team,viewer=viewer,mx=h:GetMaxHealth(),
                  hp=value,left=32,time=os.time()}
    end
   end
  end
 end
 pcall(RegisterHook,'/Script/Engine.PlayerController:ClientMessage',function(...)
  pcall(receiveHull,...)
 end)
end
