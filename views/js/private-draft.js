// Read-only handoff. Coherent may create a new storage context at map travel.
var privateHullDisabled=(function(){
    var hulls=/*__HULL_IDS__*/[], pending=true, blocked={},finished=false;
    var style=document.createElement('style');
    var cell='.ship-selector-ships .ship.ps-banned';
    style.textContent=cell+'{pointer-events:none!important;opacity:.5!important;background:#222!important;'+
        'border-color:#777!important;box-shadow:none!important;color:#aaa!important;'+
        '-webkit-filter:grayscale(100%)!important;filter:grayscale(100%)!important}'+
        cell+' *{pointer-events:none!important}'+cell+' .name{color:#ccc!important}'+
        cell+' .image,'+cell+' .icon{opacity:.52!important}';
    document.head.appendChild(style);
    function key(id){return String(id||'').replace(/[{}-]/g,'').toUpperCase();}
    function denied(id){return pending||blocked[key(id)]===true;}
    denied.preventReady=function(stage,ship,ban){
        if(stage===5)return denied(ban);
        return stage>=6&&stage<=10&&denied(ship);
    };
    denied.paint=function(list){
        var rows=list.querySelectorAll('.ship[data-id]');
        for(var i=0;i<rows.length;i++){
            var el=rows[i],ban=denied(el.getAttribute('data-id'));
            if(ban){
                el.classList.add('ps-banned');
                el.setAttribute('aria-disabled','true');
            }else if(el.classList.contains('ps-banned')){
                el.classList.remove('ps-banned');
                el.removeAttribute('aria-disabled');
            }
        }
    };
    function finish(mask){
        if(finished)return;
        finished=true;
        if(typeof mask==='number'&&mask>=0&&mask<Math.pow(2,36)&&mask%1===0){
            blocked={};
            hulls.forEach(function(id,i){if(Math.floor(mask/Math.pow(2,i))%2===1)blocked[id]=true;});
        }
        pending=false;
        denied.paint(document);
    }
    try{
        var k='PrivateSpace.nextDraft.v1',saved=window.localStorage.getItem(k);
        if(saved){
            window.localStorage.removeItem(k);
            var row=JSON.parse(saved),now=Date.now();
            if(row&&row.until>now&&row.until<=now+90000&&Array.isArray(row.ids)){
                row.ids.forEach(function(id){if(hulls.indexOf(id)>=0)blocked[id]=true;});
            }
        }
    }catch(ignore){}
    // No bridge is needed for ordinary games. Never leave a public draft disabled.
    try{
        var x=new XMLHttpRequest();
        x.open('POST','http://127.0.0.1:18981/draft',true);
        x.timeout=1600;
        x.onerror=x.ontimeout=function(){finish();};
        x.onload=function(){
            var result;
            try{if(x.status===200)result=JSON.parse(x.responseText);}catch(ignore){}
            finish(result&&result.mask);
        };
        x.send(JSON.stringify({op:'draft',auth:'__DRAFT_READ__'}));
        setTimeout(function(){finish();},1900);
    }catch(ignore){finish();}
    return denied;
})();
