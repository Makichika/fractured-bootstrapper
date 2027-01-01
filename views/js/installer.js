const fs = require('fs');
const path = require('path');
const { ipcRenderer } = require('electron');
const steam = require('./find-steam.js');
const settings = require('./settings');
const bootstrapperPaks = require('./bootstrapper-paks.js');
const source = require('./patch-source');
const patch = require('./patch-install');
const profile = path.join(process.env.LOCALAPPDATA || require('os').homedir(),'PrivateSpace');
const locale = () => settings.sotreGet('game_language') || 'en';
const selected = () => settings.sotreGet('patch_channel')==='makichika'?'makichika':'tiger';

// Paks in BootstrapperPaks/ that the bootstrapper didn't install (mods, leftovers) can change
// gameplay or break online play; tell the user which ones are active and how to turn them off.
function warnExtraPaks(directory) {
    let extra = [];
    try { extra = bootstrapperPaks.extraEnabled(directory); } catch (e) { console.log(e); }
    if (!extra.length) return;
    ipcRenderer.invoke("showMessageBox", {
        "title": " ",
        "type": "warning",
        "message": `${extra.length} extra pak${extra.length === 1 ? '' : 's'} will be loaded`,
        "detail": `These files in ${bootstrapperPaks.FOLDER} were not installed by the bootstrapper:\n\n`
            + extra.map((p) => `${p.name}${p.modified ? ' (changed from the bootstrapper version)' : ''}`).join("\n")
            + `\n\nMods can change gameplay or stop the game from working online. Turn them off under "Extra paks", `
            + `or tick "Safe mode" there to start the game without any of them.`
    });
}

// Returns false (nothing copied) if a target folder is missing
function checkDirectXRedist(){
    // Only meaningful on Windows; Proton ships its own d3dx9
    if (process.platform !== 'win32') return;
    if (fs.existsSync('C:\\Windows\\system32\\D3DX9_43.dll')) {
        console.log("Detected DirectX End-User Runtimes (June 2010)")
    } else {
        // Handled in the main process: the page reloads right after an install, which
        // would otherwise discard the button click before it could open the link.
        ipcRenderer.invoke("promptDirectXRedist");
    }
}


function failure(e) {
    ipcRenderer.invoke('showMessageBox',{title:'Patch',type:'error',message:'Patch operation failed',detail:e.message});
}
let busy=false;
function gameRunning(){
    if(process.platform!=='win32')return false;
    const tasks=require('node:child_process').execFileSync('tasklist.exe',['/fo','csv','/nh'],{encoding:'utf8',windowsHide:true,timeout:5000});
    return /^(?:"Fractured Space\.exe"|"spserver\.exe")/im.test(tasks);
}
module.exports.install = function(callback, status) {
    if (busy) return;
    busy=true;
    const channel=selected();
    steam(async folder=>{
        let success=false;
        try {
            if (!folder) throw Error('Select your Fractured Space folder first.');
            const root=path.resolve(folder);
            const {checkGameFolder}=require('./game-folder');
            if (!checkGameFolder(root).ok) throw Error('Select the Steam Space folder containing Engine, launcher and spacegame.');
            if(gameRunning())throw Error('Close Fractured Space and the solo server before installing.');
            patch.recover(root,profile);
            const installed=patch.current(root,profile);
            const bundle=await source.load(path.join(profile,'patch-cache'),channel,installed.level,status);
            status('Installing and verifying…');
            if(gameRunning())throw Error('Close Fractured Space and the solo server before installing.');
            patch.install(root,profile,channel,locale(),bundle);
            success=true;
            checkDirectXRedist();
            warnExtraPaks(root);
        } catch(e) { failure(e); }
        finally { busy=false; callback(success); }
    });
};
module.exports.validate = function() {
    steam(folder=>{
        try {
            if (!folder) throw Error('Select your game folder first.');
            const errors=patch.validate(path.resolve(folder),profile,locale());
            if (errors.length) throw Error('Reinstall the patch to repair: '+errors.join(', '));
            ipcRenderer.invoke('showMessageBox',{title:'Patch',type:'info',message:'Patch validated successfully'});
        } catch(e) { failure(e); }
    });
};
module.exports.isInstalled = function(callback) {
    steam(folder=>{
        if(folder && !busy && process.platform==='win32'){
            try {
                const root=path.resolve(folder);
                const state=patch.current(root,profile);
                if (state.channel==='makichika' && !state.ready && state.level &&
                    !fs.existsSync(path.join(root,'.makichika-install.json'))) {
                    if(!gameRunning())patch.upgrade(root,profile,locale());
                }
            } catch(e) {failure(e);}
        }
        const state=folder ? patch.current(path.resolve(folder),profile) : {ready:false,level:0};
        callback(state.ready,state);
    });
};
module.exports.tigerLevel = async () => (await source.latest()).level;
