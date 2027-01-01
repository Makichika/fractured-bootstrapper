'use strict';
const fs=require('node:fs'),path=require('node:path');
const {sha}=require('./patch-source');
const packaged=process.versions.electron && !process.defaultApp;
const source=packaged ? path.join(process.resourcesPath,'fleet') : path.resolve(__dirname,'../../fleet');
const levelsHash='b91cd965cf96a59aa1a5607ec3c42659736ad8f3113a1857e98a84d404b3f0f9';
const hashes={
    'UE4SS.dll':'3843d81a8280096b0de3c750eebf15507e374c250dc551cbf07e7be7acc1e2ba',
    'UE4SS-settings.ini':'a945c03b835f8d3b61d11df5286a950ebd67fa4e7b8be1a2c01dfbc6ecd42702',
    'dwmapi.dll':'21fafb3e49958e2b16721d57d5c1af3efcaaae6d91a430bb6124a67e80f5fb42',
    'client.lua':'db07c80f987d5f60fb1045bac73697851e0c65c5e7072ec693510ce9d70beae8',
    'solo.lua':'fe08a2ad350607c0b5ba2c4a57cb0b6270b9f8c8935ba1080775fb48ac8ba4f6',
    'hull_display.lua':'ce965e2429fcd79471357cbf9e9b90e8768b416dc6fbecef12ba0e3fb743d4d3',
    'client_levels.lua':'3cd1462a46aa98f3b38ab256c450377e570eca02a44dfd3e7dbac577c289c6ea',
    'FleetLiveSolo.dll':'f0a0783be10c38f408794c5a7f791f5b7827183af9ce656f0f588ac9737cf9b3',
    'Makichika_HullHUD_P.pak':'7d85881f7d03482d2c044f81162f13b4a6fcdf139f96e7b554fab2db79d7e5bb',
    'PrivateSpaceLevels.pak':levelsHash
};
const prior={
    'client.lua':['6da21304889e25916699839f8002649d9c4eed44ea6f7b2339c5c1cc8d7c5391','cc9f327d08726c3a67ed4b42fcc4f1b5a2feb24cd4903a51c3291a0d33e120b8','e5bd4dc3e042a9d09839a3bc013defcebc3037a97798b544060c4fe9ff385fbf'],
    'solo.lua':['701dd683c2e531458fd1e6b3ee0d8b7d420a2afba840a240d706bfd95dd5609a','03aaec140475867e4f25853b91485a018cb73b1c41244a8ba9b979bdd61bcabf']
};
const empty=sha(Buffer.alloc(0));
function entries(root,profile) {
    const bin=path.join(root,'spacegame/Binaries/Win64');
    const mods=path.join(bin,'ue4ss/Mods');
    const files=[
        ['UE4SS.dll',path.join(bin,'ue4ss/UE4SS.dll')],
        ['UE4SS-settings.ini',path.join(bin,'ue4ss/UE4SS-settings.ini')],
        ['',path.join(mods,'mods.txt')],
        ['FleetLiveSolo.dll',path.join(profile,'Fleet/FleetLiveSolo.dll')],
        ['Makichika_HullHUD_P.pak',path.join(root,'spacegame/Content/Paks/Makichika_HullHUD_P.pak')],
        ['PrivateSpaceLevels.pak',path.join(root,'spacegame/Content/BootstrapperPaks/PrivateSpaceLevels.pak')]
    ];
    for (const [dir,file] of [['FleetConsole','client.lua'],['SoloFleet','solo.lua'],['HullDisplay','hull_display.lua'],['PrivateSpaceLevels','client_levels.lua']]){
        files.push([file,path.join(mods,dir,'Scripts/main.lua')],['',path.join(mods,dir,'enabled.txt')]);
    }
    files.push(['dwmapi.dll',path.join(bin,'dwmapi.dll')]);
    return files.map(([name,file])=>({name,file,id:name || (path.basename(file)==='mods.txt'?'mods.txt':path.basename(path.dirname(file))+'/enabled.txt'),digest:name?hashes[name]:empty}));
}
function original(profile,id,digest) {
    // Preserve 2.2.1 backups under their original names across repeat channel switches.
    const suffix=['.222','','.223'][prior[id].indexOf(digest)];
    return path.join(profile,'frontend-backup','fleet-'+id+suffix);
}
function backups(profile) {
    return Object.keys(prior).flatMap(id=>prior[id].map(hash=>original(profile,id,hash)));
}
function plan(root,profile,channel,previous,safe) {
    const install=channel==='makichika',owned={},writes=[];
    if (!install && !previous) return {owned,writes};
    const mods=path.join(root,'spacegame/Binaries/Win64/ue4ss/Mods');
    const existingLoader=fs.existsSync(path.join(mods,'../../dwmapi.dll'));
    if (install && fs.existsSync(mods) && (!existingLoader || !fs.existsSync(path.join(mods,'../UE4SS.dll')))) {
        safe(path.join(mods,'mods.txt'));
        if(fs.readdirSync(mods).some(n=>!['mods.txt','FleetConsole','SoloFleet','HullDisplay','PrivateSpaceLevels'].includes(n)))
            throw Error('A separate UE4SS mod setup is present. Back it up and move it out of the game before installing Makichika.');
    }
    for(const {file,name,digest,id} of entries(root,profile)){
        const known=prior[id] || [];
        const managed=previous?.[id]===digest || known.includes(previous?.[id]);
        if(!install && !managed)continue;
        safe(file);
        if(install && name==='PrivateSpaceLevels.pak' && fs.existsSync(file+'.disabled'))
            throw Error('Enable PrivateSpaceLevels.pak in Extra paks before installing.');
        const actual=fs.existsSync(file)?sha(fs.readFileSync(file)):null;
        const migrate=known.includes(actual) && (install || previous?.[id]===actual);
        if(actual && actual!==digest && !migrate)
            throw Error('Different mod file found. Back it up before continuing: '+file);
        // Older local builds could already have both official scripts before
        // Makichika was installed. Restore these on Tiger instead of removing them.
        const originalHash=previous?.['original:'+id];
        const restore=known.includes(originalHash);
        if(originalHash && !restore)throw Error('Unknown Fleet backup version: '+id);
        const old=restore?originalHash:actual;
        let saved=null;
        if(restore || (migrate && !managed)){
            const backup=original(profile,id,old);
            safe(backup);
            if(fs.existsSync(backup)){
                saved=fs.readFileSync(backup);
                if(sha(saved)!==old)throw Error('Different Fleet backup: '+id);
            } else if(restore)throw Error('Missing Fleet backup: '+id);
            else writes.push([backup,fs.readFileSync(file)]);
            if(install)owned['original:'+id]=old;
        }
        if(!install){
            if(actual || saved)writes.push([file,saved]);
            continue;
        }
        if(!actual || managed || migrate)owned[id]=digest;
        if(actual && !migrate)continue;
        const data=name?fs.readFileSync(path.join(source,name)):Buffer.alloc(0);
        if(sha(data)!==digest)throw Error('Damaged Makichika resource: '+name);
        writes.push([file,data]);
    }
    return {owned,writes};
}
function validate(root,profile){
    return entries(root,profile).filter(({file,digest})=>
        !fs.existsSync(file) || sha(fs.readFileSync(file))!==digest).map(row=>row.id);
}
module.exports={backups,entries,plan,validate,levelsHash};
