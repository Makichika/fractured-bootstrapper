const fs = require('fs');
const path = require('path');
const crypto = require('crypto');
const { sha } = require('./patch-source');
const menu = require('./custom-menu');
const fleet = require('./fleet-install');
const { resolveGamePaths } = require('./game-folder');
const paks = require('./bootstrapper-paks');
const { createDirs,patchLevel,dataMapping } = require('./patch_manifest');

function read(root) {
    try { return JSON.parse(fs.readFileSync(path.join(root,'bootlegger.json')))||{}; }
    catch { return {}; }
}
function current(root, profile) {
    const info=read(root);
    const legacy=fs.existsSync(path.join(root,'spacegame/Content/UIResources/frontend',menu.script));
    const channel=legacy?'makichika':'tiger';
    const ready=!fs.existsSync(path.join(root,'.makichika-install.json')) && info.status==='ok' && Number.isSafeInteger(info.version) && info.version>=patchLevel &&
        (!info.channel || info.channel===channel) &&
        (!legacy || (info.revision===menu.revision && fs.existsSync(path.join(profile,'installed.json'))));
    return {channel,ready,level:info.version || 0,revision:info.revision};
}
function targets(root) {
    const {paths, errors, create}=resolveGamePaths(root,dataMapping.map(v=>v.dest),{createDirs});
    if (errors.length) throw Error(errors.join('\n'));
    return {create,paths:dataMapping.map(v=>paks.isInFolder(v.dest)?paks.installPath(paths[v.dest]):paths[v.dest])};
}
function safe(file) {
    let dir=path.dirname(file);
    while (!fs.existsSync(dir)) {
        const parent=path.dirname(dir);
        if (parent===dir) throw Error('Missing drive');
        dir=parent;
    }
    if (fs.realpathSync.native(dir).toLowerCase()!==path.resolve(dir).toLowerCase())
        throw Error('Linked directory: '+dir);
    const st=fs.lstatSync(file,{throwIfNoEntry:false});
    if (st && (!st.isFile() || st.nlink!==1)) throw Error('Linked or invalid target: '+file);
}
// One patch asset also receives a deterministic Makichika menu edit.
// menu.plan verifies the original from the backup against the pinned base.
const browser='views/startgame/startgame-script.js';
const browserDest='spacegame/Content/UIResources/frontend/'+browser;
const soloDest='spacegame/Binaries/Win64/spserver.exe';
const stockSolo='0867f0d175a0ced06a25024a12efdd06cc5f80f72b00357e135b8c6c9febde73';
const highHullSolo='b11bee79c1c8b49a4fe56c2ef6dc242f857d6c61e12ff11393736aef0331d74c';
function soloHull(bytes) {
    const digest=sha(bytes);
    if(digest===highHullSolo)return bytes;
    if(digest!==stockSolo || bytes.readUInt32LE(0x2961b0)!==0x1f4fd50 ||
            bytes.readFloatLE(0x21e5304)!==100000 || bytes.readFloatLE(0x2729728)!==10000000)
        throw Error('Unsupported solo server build');
    // Limit both modified and raw hulls, including post-modifier bonuses.
    // Same class lookup with RAX as index, RDX as table. Keep the proxy return.
    const output=Buffer.from(bytes);
    Buffer.from('74414902','hex').copy(output,0x2961b0);
    Buffer.from('50','hex').copy(output,0x2961d9);
    Buffer.from('44','hex').copy(output,0x2961e5);
    Buffer.from('25','hex').copy(output,0x296201);
    Buffer.from('488b91880000004c3904c27518488b8ba0060000e885f61200f30f5805d507f301f30f59f00f28c60f287424304883c4405beb10cccc','hex').copy(output,0x296202);
    Buffer.from('f30f5d05da404902c3','hex').copy(output,0x296246);
    if(sha(output)!==highHullSolo)throw Error('Solo hull verification failed');
    return output;
}
function validate(root,profile,locale) {
    const info=read(root);
    const {paths}=targets(root);
    const errors=[];
    if (info.status!=='ok' || !Number.isSafeInteger(info.version) || info.version<patchLevel) errors.push('bootlegger.json');
    const planned=info.channel==='makichika' ? new Map(menu.plan(root,profile,'makichika',locale)) : null;
    dataMapping.forEach((v,i)=>{
        let digest=info.version===patchLevel?v.sha256:info.hashes?.[i];
        if(planned && v.dest===soloDest)digest=highHullSolo;
        if (planned && v.dest===browserDest) {
            if (info.version!==patchLevel || digest!==menu.base[browser] || !planned.has(paths[i]))
                throw Error('Unsupported server browser patch');
            digest=sha(planned.get(paths[i]));
        }
        if (!fs.existsSync(paths[i]) || sha(fs.readFileSync(paths[i]))!==digest) errors.push(v.dest);
    });
    if (info.channel==='makichika') {
        errors.push(...fleet.validate(root,profile));
        for (const [file,buf] of planned) {
            if (buf && (!fs.existsSync(file) || sha(fs.readFileSync(file))!==sha(buf))) errors.push(path.basename(file));
        }
    } else if (fs.existsSync(path.join(root,'spacegame/Content/UIResources/frontend',menu.script))) {
        errors.push('Custom menu still installed');
    }
    return errors;
}

// Save originals alongside their targets, so replacement stays on the same volume.
// A stopped process leaves a journal that the next install can safely roll back.
function recover(root,profile) {
    const journal=path.join(root,'.makichika-install.json');
    safe(journal);
    if (!fs.existsSync(journal)) return;
    const {id,files}=JSON.parse(fs.readFileSync(journal));
    if (!/^[a-f0-9]{32}$/.test(id)) throw Error('Invalid recovery ID');
    const ui=path.join(root,'spacegame/Content/UIResources/frontend');
    const allowed=new Set([...targets(root).paths,path.join(root,'bootlegger.json'),
        ...fleet.entries(root,profile).map(row=>row.file),...fleet.backups(profile),
        ...[...Object.keys(menu.base),menu.script].map(k=>path.join(ui,k)),
        ...Object.keys(menu.base).map(k=>path.join(profile,'frontend-backup',path.basename(k))),
        path.join(profile,'desktop.json'),path.join(profile,'installed.json')]);
    if (!Array.isArray(files) || files.length>allowed.size || new Set(files.map(x=>x.file)).size!==files.length)
        throw Error('Invalid recovery list');
    for (const {file,exists,digest} of files.reverse()) {
        if (!allowed.has(file)) throw Error('Unexpected recovery path');
        const old=file+'.old-'+id, tmp=file+'.new-'+id;
        safe(file); safe(old); safe(tmp);
        if (fs.existsSync(old)) fs.renameSync(old,file);
        else if (!exists && fs.existsSync(file) && sha(fs.readFileSync(file))===digest) fs.unlinkSync(file);
        fs.rmSync(tmp,{force:true});
    }
    fs.unlinkSync(journal);
}
function install(root,profile,channel,locale,patch) {
    recover(root,profile);
    const {paths,create}=targets(root);
    if (!['tiger','makichika'].includes(channel) || (channel==='makichika' && patch.level!==patchLevel))
        throw Error('Unsupported patch selection');
    const browserEntry=patch.mapping.find(v=>v.dest===browserDest);
    const bytes=channel==='makichika' && !patch.menuOnly ? browserEntry.read() : undefined;
    const writes=menu.plan(root,profile,channel,locale,bytes);
    const previous=read(root);
    const extra=fleet.plan(root,profile,channel,previous.channel==='makichika' && previous.fleet,safe);
    writes.push(...extra.writes);
    const meta={version:patch.level,status:'ok',channel,hashes:patch.mapping.map(v=>v.sha256)};
    if (channel==='makichika') Object.assign(meta,{revision:menu.revision,fleet:extra.owned});
    const list=patch.menuOnly ? [] : patch.mapping.map((v,i)=>({file:paths[i],get:v.read,digest:v.sha256}));
    if(channel==='makichika'){
        const index=patch.mapping.findIndex(v=>v.dest===soloDest);
        if(index<0 || patch.mapping[index].sha256!==stockSolo)throw Error('Unexpected solo server source');
        const file=paths[index];
        const input=patch.menuOnly ? ()=>fs.readFileSync(file) : patch.mapping[index].read;
        const item={file,get:()=>soloHull(input()),digest:highHullSolo};
        if(patch.menuOnly)list.push(item);
        else list[index]=item;
        meta.hashes[index]=highHullSolo;
    }
    writes.push([path.join(root,'bootlegger.json'),Buffer.from(JSON.stringify(meta))]);
    for (const [file,data] of writes) {
        const index=list.findIndex(item=>item.file===file);
        const next={file,get:()=>data,digest:data && sha(data)};
        if (index<0) list.push(next);
        else {
            if (patch.mapping[index]?.dest!==browserDest || !data)
                throw Error('Unexpected duplicate patch target');
            if (channel==='makichika') {
                if (list[index].digest!==menu.base[browser] || sha(list[index].get())!==menu.base[browser])
                    throw Error('Unexpected original server browser');
                list[index]=next;
            }
            // Tiger already supplies this file. Keep its own verified bytes.
        }
    }
    for (const item of list) {
        safe(item.file);
        item.exists=fs.existsSync(item.file);
    }
    for (const dir of create) if (!fs.existsSync(dir)) fs.mkdirSync(dir);
    for (const [file,data] of extra.writes) if (data) fs.mkdirSync(path.dirname(file),{recursive:true});
    if (writes.length>1) fs.mkdirSync(path.join(profile,'frontend-backup'),{recursive:true});
    const id=crypto.randomBytes(16).toString('hex');
    const journal=path.join(root,'.makichika-install.json');
    fs.writeFileSync(journal,JSON.stringify({id,files:list}),{flag:'wx'});
    try {
        for (const {file,exists,get,digest} of list) {
            const temp=file+'.new-'+id;
            if (digest) {
                fs.writeFileSync(temp,get(),{flag:'wx',mode:0o600});
                if (sha(fs.readFileSync(temp))!==digest) throw Error('Failed to stage '+file);
            }
            if (exists) fs.renameSync(file,file+'.old-'+id);
            if (digest) fs.renameSync(temp,file);
        }
        const errors=validate(root,profile,locale);
        if (errors.length) throw Error('Verification failed: '+errors.join(', '));
        fs.unlinkSync(journal);
    } catch (e) {
        recover(root,profile);
        throw e;
    }
    for (const {file,exists} of list) if (exists) fs.rmSync(file+'.old-'+id,{force:true});
}
function upgrade(root,profile,locale) {
    const info=read(root);
    if(info.version!==patchLevel || info.status!=='ok' || (info.channel && info.channel!=='makichika')
        || (info.revision||0)>=menu.revision || !fs.existsSync(path.join(root,'spacegame/Content/UIResources/frontend',menu.script)))return false;
    // Validate the existing installation before touching only its known menu files.
    const {paths}=targets(root);
    const serverList=paths[dataMapping.findIndex(v=>v.dest===browserDest)];
    // A Steam repair needs the verified full Tiger bundle, not a menu-only migration.
    if (!fs.existsSync(serverList) || menu.steamBrowser(fs.readFileSync(serverList))) return false;
    const planned=new Map(menu.plan(root,profile,'makichika',locale));
    if(!dataMapping.every((v,i)=>{
        if(!fs.existsSync(paths[i]))return false;
        const bytes=fs.readFileSync(paths[i]);
        const digest=sha(bytes);
        return digest===v.sha256 || (v.dest===soloDest && digest===highHullSolo) || (v.dest===browserDest && planned.has(paths[i]) &&
            (digest===sha(planned.get(paths[i])) || menu.groupedBrowser(bytes)));
    }))return false;
    install(root,profile,'makichika',locale,{mapping:dataMapping,level:patchLevel,menuOnly:true});
    return true;
}
module.exports={install,validate,current,recover,upgrade};
