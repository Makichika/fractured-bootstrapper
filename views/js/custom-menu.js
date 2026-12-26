const fs = require('fs');
const path = require('path');
const crypto = require('crypto');
const { sha } = require('./patch-source');
const base = {
    'index.html':'85810c17bb4f51a5f621ded8e6d85401859f3a11bb8ecaf8b90cdd4b45e41150',
    'views/gamemodes/gamemodes-script.js':'7275de92e7f6e1a8035acc6466e19befaf208630eaa647dc9db033af5ea94035'
};
const script = 'script/private.js';
const revision = 1;

function inject(text, anchor, prefix) {
    if (text.split(anchor).length !== 2) throw Error('Unexpected game menu structure');
    return text.replace(anchor,prefix+anchor);
}
function render(files, secret, locale) {
    if (!/^[\w-]{43}$/.test(secret)) throw Error('Invalid local PrivateSpace key');
    const [index,menu] = Object.keys(base);
    const first = '      this.gameModeConfig.update();';
    let body = files[menu].toString().replace(first,first+`
      var first = this.gameModeConfig.gameModeObjects['stage-one'];
      if (first && window.PSCustomTile && !this.gameModeConfig.offline &&
          !first.some(function(mode) { return mode.Id === 'customMatch'; })) {
        first.push(window.PSCustomTile());
      }`);
    body = inject(body,'        this.prevModeType = this.modeType;',`        if (modeConfig.Id === 'customMatch' && window.PSOpenCustom) {
          if (!this.gameModeConfig.offline) window.PSOpenCustom();
          return;
        }
`);
    const template = fs.readFileSync(path.join(__dirname,'private.template'),'utf8');
    const lang = /^[a-z]{2}(-[A-Z]{2})?$/.test(locale||'') ? locale : 'en';
    return {
        [index]:Buffer.from(inject(files[index].toString(),'</body>','<script src="script/private.js"></script>\r\n')),
        [menu]:Buffer.from(body),
        [script]:Buffer.from(template.replaceAll('__DEVICE_KEY__',secret).replace('__GAME_LOCALE__',lang))
    };
}
function read(file) {
    if (!fs.existsSync(file)) return null;
    const stat=fs.lstatSync(file);
    if (!stat.isFile() || stat.nlink!==1 || stat.size>4000000) throw Error('Unexpected file: '+file);
    return fs.readFileSync(file);
}
function plan(root, profile, channel, locale) {
    const ui=path.join(root,'spacegame/Content/UIResources/frontend');
    const backup=path.join(profile,'frontend-backup');
    const marker=path.join(profile,'installed.json');
    const settings=path.join(profile,'desktop.json');
    const names=[...Object.keys(base),script];
    const current=Object.fromEntries(names.map(k=>[k,read(path.join(ui,k))]));
    const original=Object.keys(base).every(k=>current[k] && sha(current[k])===base[k]) && !current[script];
    if (original && channel==='tiger') return [];
    const mark=JSON.parse(read(marker)||'{}');
    if (!original && !names.every(k=>current[k] && sha(current[k])===String(mark[k]).toLowerCase()))
        throw Error('Unrecognized frontend edits. No files replaced. Restore the original Steam menu or the previous PrivateSpace files first.');
    const writes=[];
    const source={};
    for (const [k,digest] of Object.entries(base)) {
        const file=path.join(backup,path.basename(k));
        source[k]=read(file);
        if (!source[k] && original) {
            source[k]=current[k];
            writes.push([file,current[k]]);
        }
        if (!source[k] || sha(source[k])!==digest) throw Error('PrivateSpace recovery file missing or changed: '+k);
    }
    let out={...source,[script]:null};
    let next=null;
    if (channel==='makichika') {
        const cfg=read(settings);
        const device=cfg ? JSON.parse(cfg) : {port:18980,secret:crypto.randomBytes(32).toString('base64url')};
        if (device.port!==18980) throw Error('Unexpected PrivateSpace port');
        if (!cfg) writes.push([settings,Buffer.from(JSON.stringify(device))]);
        out=render(source,device.secret,locale);
        next=Buffer.from(JSON.stringify(Object.fromEntries(names.map(k=>[k,sha(out[k]).toUpperCase()]))));
    }
    for (const k of names) writes.push([path.join(ui,k),out[k]]);
    writes.push([marker,next]);
    return writes;
}
module.exports={plan,revision,base,script,render};
