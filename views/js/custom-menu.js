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
const revision = 4;

// Accept the stock selector with either newline convention and the two
// known prepatched variants. Keep the exact original for a Tiger restore.
function originalFile(key,bytes) {
    if (!bytes) return false;
    if (sha(bytes)===base[key]) return true;
    const canonical=sha(bytes.toString().replace(/\r\n/g,'\n'));
    if (key===style) return [base[style],
        '03e445dba16bfcba1604d2d4f433b824226be09da4bc57e5bc044b41b11c3b5c'
    ].includes(canonical);
    if (key===selector) return canonical==='73213754824bcf41ec6e594f1153adb0599b5116c87fea1e25e04c0600bbcfda';
    if (key===controller) return [
        '4ac37552fec7153959913b9a62d20d95298f4ffa9c4185a12431e249ac72a48b', // stock
        '4e8d013ee6b48a3a3f5fa39d33d0ae45a03232b78eedd7f577d4a65493e21146', // published draft fixes
        'a2f1c1b830f6c37af08a5e3caed1a16c41fa0d0181f9746834e6f5a3e8dc8750'  // local variant
    ].includes(canonical);
    if (key!==modes) return false;
    return [base[modes],
        '9ee78fbf3e2d0b47877edce38959b1b8a01050139eac7cc1a7e7ec7d84a08ab6',
        '53a97f8e7c4890a26d38519c0220fdefa5f6fc7ce95f588d31537d8c343b28fc'
    ].includes(canonical);
}

function draftModes(bytes) {
    if (!originalFile(modes,bytes)) throw Error('Unsupported draft mode selector');
    const text=bytes.toString();
    if (text.includes('CONQUEST_XMAS')) return bytes;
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
function plan(root, profile, channel, locale, browserBytes) {
    const ui=path.join(root,'spacegame/Content/UIResources/frontend');
    const backup=path.join(profile,'frontend-backup');
    const marker=path.join(profile,'installed.json');
    const settings=path.join(profile,'desktop.json');
    const names=[...Object.keys(base),script];
    const current=Object.fromEntries(names.map(k=>[k,read(path.join(ui,k))]));
    // Steam's original browser is replaced by the verified Tiger patch.
    // Keep an existing Makichika browser subject to its recorded hash.
    const mark=JSON.parse(read(marker)||'{}');
    if (channel==='makichika' && browserBytes!==undefined && (!current[script] || !mark[browser])) {
        if (!Buffer.isBuffer(browserBytes) || sha(browserBytes)!==base[browser])
            throw Error('Unsupported original server browser');
        current[browser]=browserBytes;
    }
    const original=!current[script] && Object.keys(base).every(k=>
        (k===browser && channel==='tiger') || originalFile(k,current[k]));
    if (original && channel==='tiger') return [];
    const added=k=>[selector,modes,controller,browser,style].includes(k) && !mark[k];
    if (!original && !names.every(k=>added(k)?originalFile(k,current[k]):current[k] && sha(current[k])===String(mark[k]).toLowerCase()))
        throw Error('Unrecognized frontend edits. No files replaced. Restore the original Steam menu or the previous PrivateSpace files first.');
    const writes=[];
    const source={};
    for (const k of Object.keys(base)) {
        const file=path.join(backup,path.basename(k));
        source[k]=read(file);
        if (!source[k] && (original || added(k))) {
            source[k]=current[k];
            writes.push([file,current[k]]);
        }
        if (!originalFile(k,source[k]) || ((original || added(k)) && !source[k].equals(current[k])))
            throw Error('PrivateSpace recovery file missing or changed: '+k);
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
