const fs = require('fs');
const path = require('path');
const crypto = require('crypto');
const { sha } = require('./patch-source');
const selector='drafting/ship-selector.js';
const modes='drafting/mode-selector.js';
const controller='drafting/drafting-script.js';
const browser='views/startgame/startgame-script.js';
const style='drafting/drafting-style.css';
const base = {
    [style]:'ca21d35aac8a65f535a64e0dcd54fee76de68fe87aca6923acb20f032a14e132',
    [selector]:'9e234f9b3128000459e5fb1946e0be2a3c0f2bb944f31cd6c181bdc191506a7f',
    'index.html':'85810c17bb4f51a5f621ded8e6d85401859f3a11bb8ecaf8b90cdd4b45e41150',
    'views/gamemodes/gamemodes-script.js':'7275de92e7f6e1a8035acc6466e19befaf208630eaa647dc9db033af5ea94035',
    [controller]:'f0123b19191d9208581fd8a77dcd9c440af1d8f3cff1b6811dce16aafa5cfdb1',
    [browser]:'bac58eaa7f06a1b2401e5300e0141739055736bfb66d285e28b0096b83bcc1bb',
    [modes]:'1097ecc8b068511b9a8205065627031b8496aab0e01afe726e6ce0dbd04dec03'
};
const script = 'script/private.js';
const revision = 8;

// Match only known Steam, Tiger and published menu variants. Preserve the
// original bytes for recovery, including line endings and optional grouping.
function groupedBrowser(bytes) {
    return !!bytes && sha(bytes.toString().replace(/\r\n/g,'\n'))===
        '518263603d6f3106fea4d014405324b1d78c16f736c8919d84cd2d714cfe33d4';
}
function steamBrowser(bytes) {
    // Steam depot 310381 manifest 8101770338226431610. Identification only.
    return !!bytes && crypto.createHash('sha1').update(bytes).digest('hex')===
        '9d9c7b56601a327a346daeef6734dfb085206e2e';
}
function originalFile(key,bytes) {
    if (!bytes) return false;
    if (sha(bytes)===base[key]) return true;
    if (key===browser) return groupedBrowser(bytes);
    const canonical=sha(bytes.toString().replace(/\r\n/g,'\n'));
    if (key==='index.html') return canonical==='797ac9ed403517fbb790cc3b04240c70b5ac14a2ec17e61b14d895dc62dca6de';
    if (key==='views/gamemodes/gamemodes-script.js') return canonical==='264433fd41a759a0dd9b64db0040620d5973c2c8bdc75a5edc193bebd7f9b41d';
    if (key===style) return [base[style],
        '03e445dba16bfcba1604d2d4f433b824226be09da4bc57e5bc044b41b11c3b5c'
    ].includes(canonical);
    if (key===selector) return canonical==='73213754824bcf41ec6e594f1153adb0599b5116c87fea1e25e04c0600bbcfda';
    if (key===controller) return [
        '4ac37552fec7153959913b9a62d20d95298f4ffa9c4185a12431e249ac72a48b', // stock
        '9ca74ae1a01873f7fa1efd56b31fe15b2016180fd133c99c4fe5fa26fd065e87', // Ready only
        '4e8d013ee6b48a3a3f5fa39d33d0ae45a03232b78eedd7f577d4a65493e21146', // published draft fixes
        'a2f1c1b830f6c37af08a5e3caed1a16c41fa0d0181f9746834e6f5a3e8dc8750'  // local variant
    ].includes(canonical);
    if (key!==modes) return false;
    return [base[modes],
        '1d00d1a7d039d5d13e494e13c0e8d35b74076d83e0220561a7e0e4209667f0ac', // 3v3 and Frontline
        'b41edfdf35d1c5a3ec21b250b4a3d71b60faa99a23c0f319541749e525127686', // plus Last Stand
        '9ee78fbf3e2d0b47877edce38959b1b8a01050139eac7cc1a7e7ec7d84a08ab6',
        '53a97f8e7c4890a26d38519c0220fdefa5f6fc7ce95f588d31537d8c343b28fc'
    ].includes(canonical);
}

function draftModes(bytes) {
    if (!originalFile(modes,bytes)) throw Error('Unsupported draft mode selector');
    const text=bytes.toString();
    if (text.includes('CONQUEST_XMAS')) return bytes;
    if (text.includes('let modeName = name.toLowerCase();')) {
        const cases = `case 'conquestxmas':
        case 'conquestcharon':
          l10n = mode.Name.toLowerCase();
          break;
        ` + (text.includes('case MODES.HORDE:') ? '' : `case 'horde':
          l10n = utils.l10n.get('GameModeLastStandGameMode');
          break;
        `);
        const code=inject(text,'case MODES.CONQUEST:',cases);
        return Buffer.from(inject(code,'return `<li class="mode"',`if (modeName === 'horde') imagePath = './views/gamemodes/images/medium/last-stand.png';
    if (modeName === 'conquestcharon' || modeName === 'conquestxmas') imagePath = './drafting/modes/conquest.png';
    `));
    }
    // Keep the original mode ID, vote and reward lookup. Only the displayed
    // label and image path differ from those in the stock selector.
    const code=text.replace('switch(mode.Name) {', `switch(mode.Name.toLowerCase()) {
        case 'conquestxmas':
        case 'conquestcharon':
          l10n = mode.Name.toLowerCase();
          break;
        case 'conquest3v3':
          l10n = utils.l10n.get('GameModeConquest3v3Label');
          break;
        case 'frontline':
          l10n = utils.l10n.get('GameModeFrontlineLabel');
          break;
        case 'horde':
          l10n = utils.l10n.get('GameModeLastStandGameMode');
          break;`);
    const result=inject(code,'return `<li class="mode"',`var key = name.toLowerCase();
    var imagePath = key === 'frontline' ? './views/gamemodes/images/medium/solo-frontline.png'
      : key === 'horde' ? './views/gamemodes/images/medium/last-stand.png'
      : './drafting/modes/' + (['conquestxmas','conquestcharon','conquest3v3'].indexOf(key) >= 0 ? 'conquest' : key) + '.png';
    `);
    return Buffer.from(result.replace('./drafting/modes/${name}.png','${imagePath}'));
}

function draftStyle(bytes) {
    if (!originalFile(style,bytes)) throw Error('Unsupported draft stylesheet');
    const text=bytes.toString();
    if (text.includes('grid-auto-rows: 112px;')) return bytes;
    return Buffer.from(inject(text,'.sector-description {',`.selector .selector-mode ul {
  grid-template-rows: none;
  grid-auto-rows: 112px;
  grid-row-gap: 24px;
  max-height: 100%;
  overflow-x: hidden;
  overflow-y: auto;
  padding: 2px 8px;
}

`));
}

function inject(text, anchor, prefix) {
    if (text.split(anchor).length !== 2) throw Error('Unexpected game menu structure');
    return text.replace(anchor,prefix+anchor);
}
function render(files, secret, locale) {
    if (!/^[\w-]{43}$/.test(secret)) throw Error('Invalid local PrivateSpace key');
    const index='index.html',menu='views/gamemodes/gamemodes-script.js';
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
    const source = name => fs.readFileSync(path.join(__dirname,name),'utf8');
    const catalog = JSON.stringify(JSON.parse(source('private-rules.json')));
    const rules = source('private-rules.js').replace('/*__RULE_CATALOG__*/', () => catalog);
    const css = JSON.stringify(source('private-rules.css'));
    const template = source('private.template').replace('/*__PRIVATE_RULES__*/', () =>
        'style.textContent += '+css+';\n'+rules);
    const ids=Object.keys(JSON.parse(catalog).flatMap(g=>g.fields).find(f=>f.key==='shipBans').hulls).sort();
    if(ids.length!==36||ids.some(id=>!/^[A-F0-9]{32}$/.test(id)))throw Error('Draft catalogue changed');
    const readKey=crypto.createHmac('sha256',secret).update('draft-read-v2').digest('base64url');
    const guard=source('private-draft.js').replace('/*__HULL_IDS__*/[]',JSON.stringify(ids)).replace('__DRAFT_READ__',readKey);
    const draft = inject(files[selector].toString(),'var ShipSelector =',guard+'\n');
    const customize = (code,old,next)=>{
        if(code.split(old).length!==2)throw Error('Unexpected draft selector');
        return code.replace(old,next);
    };
    let filtered = customize(draft,
        'if (shipId && shipId !== this.selectedShip', 'if (shipId && !privateHullDisabled(shipId) && shipId !== this.selectedShip');
    filtered=customize(filtered,'this.elList.innerHTML = finalHTML;', 'this.elList.innerHTML = finalHTML; privateHullDisabled.paint(this.elList);');
    filtered=customize(filtered,'this.onSelect(shipGuid, true);','if (!privateHullDisabled(shipGuid)) this.onSelect(shipGuid, true);');
    let control=files[controller].toString();
    if (!control.includes("case 'conquestxmas':")) {
        control=customize(control,'    case Config.GAME_MODE_IDS.CONQUEST:',`    case 'conquestcharon':
    case 'conquestxmas':
      setHeaderGameModeName(gameMode, true);
      shipOverview.SetGameModeName(gameMode);
      AudioPlayer.playVO(AudioPlayer.DraftingConquestGameMode);
      return;
    case Config.GAME_MODE_IDS.CONQUEST:`);
        if (control.includes('if (state == DRAFTING_STAGES.WaitingforUsers || state == DRAFTING_STAGES.BalancingTeams) {'))
            control=customize(control,'if (state == DRAFTING_STAGES.WaitingforUsers || state == DRAFTING_STAGES.BalancingTeams) {',
                'if (state == DRAFTING_STAGES.BalancingTeams) {');
    }
    for(const fn of ['onPlayerShipSelected(shipId, shipOwned)','onBanShipSelected(shipId)']){
        const anchor='function '+fn+' {';
        control=customize(control,anchor,anchor+'\n  if (privateHullDisabled(shipId)) return;');
    }
    control=customize(control,'function OnReadyButtonClicked() {', 'function OnReadyButtonClicked() {\n  if (privateHullDisabled.preventReady(draftingState, shipSelected, banShipVoted)) return;');
    const join="engine.call('Sessions_JoinServer', this.selectedServerIndex * 1, server.Name || '', joiningAsPureSpectator);";
    const sessions=customize(files[browser].toString(),join,
        "if (window.PSJoinAsSpectator && window.PSJoinAsSpectator(server)) joiningAsPureSpectator = true;\n"+
        "        var index = this.selectedServerIndex * 1;\n"+
        "        if (!joiningAsPureSpectator && window.PSPublicDraft && window.PSPublicDraft(server,function(){\n"+
        "          engine.call('Sessions_JoinServer', index, server.Name || '', false);\n"+
        "        })) return;\n        "+join);
    const lang = /^[a-z]{2}(-[A-Z]{2})?$/.test(locale||'') ? locale : 'en';
    return {
        [selector]:Buffer.from(filtered),
        [modes]:draftModes(files[modes]),
        [style]:draftStyle(files[style]),
        [controller]:Buffer.from(control),
        [browser]:Buffer.from(sessions),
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
// A lost receipt is not permission to overwrite an arbitrary local script.
// Check the complete legacy template using this PC's key and a valid locale.
function legacyScript(bytes,secret) {
    const text=bytes.toString().replace(/\r\n/g,'\n');
    if (!text.includes(secret) || text.includes('__DEVICE_KEY__') || text.includes('__GAME_LOCALE__')) return false;
    const template=text.replaceAll(secret,'__DEVICE_KEY__')
        .replace(/var requested='[a-z]{2}(?:-[A-Z]{2})?'/,"var requested='__GAME_LOCALE__'");
    return ['83ba62af4c63c3d6656e0ed864a244242642d6959afce1af3111187da8298964',
        '30a17d42c7c555be70834c60e86696170ec7f53fa5d93d5f390a16c8f784cb84',
        '005eba1c568475150c0f4d59fbf9ff649fa724fc16a7b5a1fbba98c920368a3d',
        'ca3c6b4e8cf67f648d05f14f01ff3324853d92b7654c84b8c2a8cb2dfb765f83',
        'a0a93038368db2e94d0005a3e056201abb01577e157a048d7f1c5211af65cbe5'].includes(sha(template));
}
function plan(root, profile, channel, locale, browserBytes) {
    const ui=path.join(root,'spacegame/Content/UIResources/frontend');
    const backup=path.join(profile,'frontend-backup');
    const marker=path.join(profile,'installed.json');
    const settings=path.join(profile,'desktop.json');
    const names=[...Object.keys(base),script];
    const current=Object.fromEntries(names.map(k=>[k,read(path.join(ui,k))]));
    if (channel==='tiger' && !current[script] && Object.keys(base).every(k=>
        k===browser || originalFile(k,current[k]))) return [];
    const receipt=read(marker);
    let mark;
    try { mark=JSON.parse(receipt || '{}'); }
    catch { throw Error('Invalid PrivateSpace installed.json. No files replaced. Restore the previous installation record.'); }
    if (!mark || typeof mark!=='object' || Array.isArray(mark)) throw Error('Invalid PrivateSpace installed.json. No files replaced.');
    if (channel==='makichika' && browserBytes!==undefined) {
        if (!Buffer.isBuffer(browserBytes) || sha(browserBytes)!==base[browser])
            throw Error('Unsupported original server browser');
        if (!current[browser] || steamBrowser(current[browser])) current[browser]=browserBytes;
    }
    // Steam can restore any subset of the menu while leaving private.js in place.
    // Validate each live file independently. Never back up generated bytes as stock.
    const writes=[];
    const source={};
    let unknown=[];
    const recorded=k=>current[k] && sha(current[k])===String(mark[k]).toLowerCase();
    for (const k of Object.keys(base)) {
        const file=path.join(backup,path.basename(k));
        source[k]=read(file);
        const original=originalFile(k,current[k]);
        if (!source[k] && original) {
            source[k]=current[k];
            writes.push([file,current[k]]);
        }
        if (!original && !recorded(k) && (current[k] || !source[k])) unknown.push(k);
        if ((source[k] || recorded(k)) && !originalFile(k,source[k]))
            throw Error('PrivateSpace recovery file missing or changed: '+k);
    }
    if (current[script] && !recorded(script)) unknown.push(script);
    if (unknown.length && !receipt && Object.values(source).every(Boolean)) {
        const cfg=read(settings);
        if (cfg) {
            const {secret}=JSON.parse(cfg);
            const expected=render(source,secret,locale);
            unknown=unknown.filter(k=>!current[k].equals(expected[k]) &&
                !(k===script && legacyScript(current[k],secret)));
        }
    }
    if (unknown.length) {
        const details=unknown.map(k=>k+(!current[k]?' (missing)':k===script || k===selector?'':' (SHA-256 '+sha(current[k])+')'));
        throw Error('Unrecognized frontend edits. No files replaced.\n'+details.join('\n')+
            '\nBack up these files before restoring the original menu. For support, share only this message.');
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
module.exports={plan,revision,base,script,render,groupedBrowser,steamBrowser};
