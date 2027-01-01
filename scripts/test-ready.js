'use strict';
// Use clean installed game inputs. No device file or live match is required.
const fs=require('node:fs'),path=require('node:path'),vm=require('node:vm');
const assert=require('node:assert/strict');
const menu=require('../views/js/custom-menu');
const input=process.argv[2];
const originals=Object.fromEntries(Object.keys(menu.base).map(key=>[key,fs.readFileSync(path.join(input,path.basename(key)))]));
const out=menu.render(originals,'x'.repeat(43),'en');
const code=out['drafting/drafting-script.js'].toString();
const selector=out['drafting/ship-selector.js'].toString();
const grab=(a,b)=>{const i=code.indexOf(a),j=code.indexOf(b,i+1);assert(i>=0&&j>i,a);return code.slice(i,j)};
const btn=new EventTarget(),classes=new Set(['hidden','disabled']);
btn.classList={add:k=>classes.add(k),remove:k=>classes.delete(k),contains:k=>classes.has(k)};
const calls=[];
const scope={elReadyButton:btn,engine:{call:(...args)=>calls.push(args)},AudioPlayer:{play(){}},
    document:{createElement:()=>({}),head:{appendChild(){}},querySelectorAll:()=>[]},
    window:{},shipSelected:null,banShipVoted:null};
vm.createContext(scope);
const filter=selector.match(/var privateHullDisabled=[\s\S]*?return denied;\s*\}\)\(\);/);
assert(filter);
vm.runInContext(filter[0]+grab('var DRAFTING_STAGES =','function init()')+
    grab('function OnSetReadyButtonEnabled','function OnFTUEHighlight')+
    grab("elReadyButton.addEventListener('click'",';')+';',scope);
const stateCode=grab('if (state == DRAFTING_STAGES.BalancingTeams) {','if (state == DRAFTING_STAGES.ShipSelection)');
function stage(n){
    scope.state=scope.draftingState=n;
    scope.OnSetReadyButtonLocked.call(scope,false);
    vm.runInContext(stateCode,scope);
}
const click=()=>btn.dispatchEvent(new Event('click'));
stage(0);
assert(!classes.has('hidden')&&!classes.has('disabled'));
click();click();
assert.deepEqual(calls,[['OnReadyButtonClicked',0]]);
stage(1);click();assert.equal(calls.length,1);
stage(2);click();assert.deepEqual(calls[1],['OnReadyButtonClicked',2]);
stage(6);scope.OnSetReadyButtonEnabled.call(scope,false);click();assert.equal(calls.length,2);
scope.OnSetReadyButtonEnabled.call(scope,true);click();assert.deepEqual(calls[2],['OnReadyButtonClicked',6]);
console.log('PASS Ready visibility, waiting click, double-click lock, balancing, vote, native disable and re-enable');
