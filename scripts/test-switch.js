'use strict';
const fs=require('fs'), os=require('os'),path=require('path'),assert=require('node:assert/strict');
const patch=require('../views/js/patch-install');
const source=require('../views/js/patch-source');
const menu=require('../views/js/custom-menu');
const [zip,originals]=process.argv.slice(2);
const temp=fs.mkdtempSync(path.join(os.tmpdir(),'fs-switch-'));
const root=path.join(temp,'Space'),profile=path.join(temp,'profile');
const ui=path.join(root,'spacegame/Content/UIResources/frontend');
const file=path.join(ui,menu.script);
const read=f=>fs.readFileSync(f);
const hash=f=>source.sha(read(f));
try {
    assert.throws(()=>source.verify(zip,{...source.pinned,digest:'0'.repeat(64)}),/hash mismatch/);
    const bundle=source.verify(zip,source.pinned);
    for(const entry of bundle.mapping) fs.mkdirSync(path.dirname(path.join(root,entry.dest)),{recursive:true});
    fs.mkdirSync(path.dirname(file),{recursive:true});
    for(const k of Object.keys(menu.base)){
        fs.mkdirSync(path.dirname(path.join(ui,k)),{recursive:true});
        fs.copyFileSync(path.join(originals,path.basename(k)),path.join(ui,k));
    }
    const switchTo=channel=>patch.install(root,profile,channel,'fr-FR',bundle);
    const check=channel=>{
        const state=patch.current(root,profile);
        assert.equal(state.ready,true);
        assert.equal(state.channel,channel);
        assert.deepEqual(patch.validate(root,profile,'fr-FR'),[]);
    };
    switchTo('tiger');
    check('tiger');
    assert(!fs.existsSync(file));
    console.log('Tiger initial install verified');
    switchTo('makichika');
    check('makichika');
    const custom=hash(file);
    new Function(read(file).toString());
    assert(!read(file).includes('__DEVICE_KEY__'));
    fs.appendFileSync(file,'/*local edit*/');
    assert.throws(()=>switchTo('tiger'),/Unrecognized/);
    fs.truncateSync(file,fs.statSync(file).size-14);
    assert.equal(hash(file),custom);
    console.log('Custom menu, per-device configuration and edit protection verified');
    const rename=fs.renameSync;
    fs.renameSync=(a,b)=>{if(b.endsWith('bootlegger.json') && a.includes('.new-')) throw Error('locked');rename(a,b);};
    try {assert.throws(()=>switchTo('tiger'),/locked/);}
    finally {fs.renameSync=rename;}
    check('makichika');
    assert.equal(hash(file),custom);
    console.log('Late failure restored original Makichika patch');
    switchTo('tiger');
    check('tiger');
    for(const [k,digest] of Object.entries(menu.base))assert.equal(hash(path.join(ui,k)),digest);
    assert(!fs.existsSync(file));
    console.log('Tiger restored, original Steam menu byte-identical');
    switchTo('makichika');
    check('makichika');
    assert.equal(hash(file),custom);
    console.log('Second switch verified');
    const before=hash(file), link=path.join(temp,'private-copy');
    fs.linkSync(file,link);
    assert.throws(()=>switchTo('tiger'),/Unexpected file|Linked/);
    assert.equal(hash(file),before);
    fs.unlinkSync(link);
    const journal=path.join(root,'.makichika-install.json');
    const id='a'.repeat(32);
    fs.writeFileSync(journal,JSON.stringify({id,files:[{file,exists:true}]}));
    fs.renameSync(file,file+'.old-'+id);
    assert.equal(patch.current(root,profile).ready,false);
    patch.recover(root,profile);
    check('makichika');
    assert.equal(hash(file),before);
    console.log('Hash mismatch, hard link and interrupted install checks passed');
} finally {fs.rmSync(temp,{recursive:true,force:true});}
