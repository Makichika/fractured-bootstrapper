'use strict';
const fs=require('node:fs'),path=require('node:path');
// Electron preload can expose the browser's numeric timer handles.
const {setInterval,clearInterval}=require('node:timers');
module.exports=function fleetBridge(session,base=process.env.LOCALAPPDATA,automatic=true){
 const dir=path.join(base,'PrivateSpace','Fleet');
 fs.mkdirSync(dir,{recursive:true});
 const file=name=>path.join(dir,'Room.'+name);
 function read(name,max){
  try{const p=file(name);if(fs.statSync(p).size<=max)return fs.readFileSync(p,'utf8');}catch{}
  return '';
 }
 function write(name,value){
  const dest=file(name);
  fs.writeFileSync(dest+'.tmp',value);
  fs.renameSync(dest+'.tmp',dest);
 }
 let match=null,busy=false,last='',closed=false,tracking=false,polled=0;
 const now=()=>Math.floor(Date.now()/1000);
 function clear(){
  match=null;last='';
  for(const key of ['lease','watch','state','request'])try{write(key,'');}catch{}
 }
 clear();
// Inside fleetBridge. Inputs are authenticated social snapshots, never client-supplied settings.
 let levelsPending=false,levelsBound='',levelsStamp=0;
 function renewLevels(){
  return !!levelsBound&&Math.abs(now()-levelsStamp)>=90;
 }
 function syncLevels(result){
  const r=result.room;
  const step=r?.rules?.upgradeEvery;
  const valid=(step===1||step===2)&&/^PrivateSpace0[12]$/.test(r.instance)&&
      ['queued','starting','connect','draft','match'].includes(r.phase)&&
      Array.isArray(r.people)&&r.people.some(p=>p.id===result.me);
  const ticket=r?.levels;
  const bound=valid&&['connect','draft','match'].includes(r.phase)&&r.session&&typeof ticket?.id==='string'&&
      /^[a-zA-Z0-9_-]{16,96}$/.test(ticket.id)&&typeof ticket?.started==='string'&&
      /^[1-9][0-9]{0,18}$/.test(ticket.started);
  const key=bound?step+' '+ticket.id+' '+ticket.started:'';
  levelsPending=valid&&!bound;
  if(levelsBound!==key||renewLevels()){
   const stamp=now();
   write('levels',key?stamp+' '+key:'');
   levelsStamp=stamp;
   levelsBound=key;
  }
 }
 write('levels','');

 function observe(result){
  if(closed||!result||!Object.hasOwn(result,'room'))return;
  syncLevels(result);
  const r=result.room;
  tracking=!!(r?.f1?.enabled&&r.f1.players.includes(result.me)&&r.phase!=='lobby');
  if(!r?.session||!['connect','draft','match'].includes(r.phase)||!r.f1?.enabled||
     !r.f1.players.includes(result.me)){if(match)clear();return;}
  if(match?.room!==r.id||match.session!==r.session){
   clear();match={room:r.id,session:r.session};
  }
  write('lease',String(now()));
 }
// Match identifiers never leave the local machine. This optional poll carries only its operation.
 const levelHash=require('node:crypto').createHash;
 let directLast='',directNext=0,directTries=0;
 function directRequest(){
  const raw=read('world',160);
  if(!raw||closed||levelsPending||levelsBound)return null;
  const match=/^(\d{1,12}) ([a-zA-Z0-9_-]{16,96}) ([1-9][0-9]{0,18})$/.exec(raw);
  if(!match||Math.abs(now()-Number(match[1]))>10)return null;
  if(raw!==directLast){
   directLast=raw;
   directNext=directTries=0;
  }
  if(Date.now()<directNext||directTries>=2)return null;
  directNext=Date.now()+1000;
  directTries++;
  return {raw,id:match[2],started:match[3]};
 }
 async function directCheck(local){
  busy=true;
  try{
   const snapshot=await session.send({op:'poll'});
   if(closed||read('world',160)!==local.raw||levelsBound||levelsPending)return;
   const values=snapshot?.openLevels;
   const choices=[];
   if(!snapshot?.room&&Array.isArray(values)&&values.length<=2&&
       values.every(v=>typeof v==='string'&&/^[a-f0-9]{64}$/.test(v))){
    const key='PSLevels1 '+local.id+' '+local.started+' ';
    for(const n of [1,2]){
     if(values.includes(levelHash('sha256').update(key+n,'ascii').digest('hex')))choices.push(n);
    }
   }
   const ticket=choices.length===1?[now(),choices[0],local.id,local.started].join(' '):'';
   write('direct',ticket);
   write('world','');
   directTries=2;
  }catch{}finally{busy=false;}
 }
 write('direct','');

 async function tick(){
  if(!busy&&!closed){
   const query=directRequest();
   if(query){await directCheck(query);return;}
  }
  if(busy||closed||(!tracking&&!levelsPending&&!renewLevels()))return;
  if(((levelsPending||renewLevels())&&Date.now()-polled>=950)||!match||Math.abs(now()-Number(read('watch',16)))>2){
   if(Date.now()-polled<950)return;
   polled=Date.now();busy=true;
   try{observe(await session.send({op:'poll'}));}catch{}finally{busy=false;}
   return;
  }
  const current=match,action={op:'fleet',...current};
  const cmd=read('request',320);
  if(cmd&&cmd!==last&&/^[a-f0-9]{32}-\d+ \d+ [a-z]+ \d+ -?\d+ -?\d+ -?\d+( [ -~]*)?$/.test(cmd)){
   action.command=cmd;last=cmd;
  }
  busy=true;
  try{
   const result=await session.send(action);
   if(match!==current||closed)return;
   if(result.error){write('state','');observe(await session.send({op:'poll'}));return;}
   const state=result.fleet?.state;
   if(typeof state==='string'&&Buffer.byteLength(state)<=32768&&state.endsWith('\nEND')&&
      /^[a-f0-9]{32}-\d+ \d+ \d+ Room \w+ control \d+ [\w.]+\n/.test(state)){
    write('state',state.replace(/^(\S+ \d+ )\d+ /,(_,prefix)=>prefix+now()+' '));
    write('lease',String(now()));
   }
  }catch{}finally{busy=false;}
 }
 const timer=automatic?setInterval(tick,400):null;
 if(timer)timer.unref();
 return {observe,tick,close(){closed=true;clearInterval(timer);clear();write('levels','');write('world','');write('direct','');session.close();}};
};
