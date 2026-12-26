const fs = require('fs');
const path = require('path');
const crypto = require('crypto');
const { sha } = require('./patch-source');
const menu = require('./custom-menu');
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
function validate(root,profile,locale) {
    const info=read(root);
    const {paths}=targets(root);
    const errors=[];
    if (info.status!=='ok' || !Number.isSafeInteger(info.version) || info.version<patchLevel) errors.push('bootlegger.json');
    dataMapping.forEach((v,i)=>{
        const digest=info.version===patchLevel?v.sha256:info.hashes?.[i];
        if (!fs.existsSync(paths[i]) || sha(fs.readFileSync(paths[i]))!==digest) errors.push(v.dest);
    });
    if (info.channel==='makichika') {
        for (const [file,buf] of menu.plan(root,profile,'makichika',locale)) {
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
    const writes=menu.plan(root,profile,channel,locale);
    const meta={version:patch.level,status:'ok',channel,hashes:patch.mapping.map(v=>v.sha256)};
    if (channel==='makichika') meta.revision=menu.revision;
    const list=patch.menuOnly ? [] : patch.mapping.map((v,i)=>({file:paths[i],get:v.read,digest:v.sha256}));
    writes.push([path.join(root,'bootlegger.json'),Buffer.from(JSON.stringify(meta))]);
    for (const [file,data] of writes) list.push({file,get:()=>data,digest:data && sha(data)});
    for (const item of list) {
        safe(item.file);
        item.exists=fs.existsSync(item.file);
    }
    for (const dir of create) if (!fs.existsSync(dir)) fs.mkdirSync(dir);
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
    menu.plan(root,profile,'makichika',locale);
    const {paths}=targets(root);
    if(!dataMapping.every((v,i)=>fs.existsSync(paths[i]) && sha(fs.readFileSync(paths[i]))===v.sha256))return false;
    install(root,profile,'makichika',locale,{mapping:dataMapping,level:patchLevel,menuOnly:true});
    return true;
}
module.exports={install,validate,current,recover,upgrade};
