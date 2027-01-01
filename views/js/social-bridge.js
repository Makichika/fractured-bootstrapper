'use strict';
// This module runs in the launcher. Only the private menu on this computer uses HTTP.
const http=require('node:http');
const tls=require('node:tls');
const crypto=require('node:crypto');
const fs=require('node:fs');
const path=require('node:path');
const HOST='127.0.0.1', PORT=18981, maxFrame=524288;
const fail=()=>new Error('Social service unavailable');
function identity(profile) {
    const file=path.join(profile,'social-v1.key');
    if (!fs.existsSync(file)) {
        const {privateKey}=crypto.generateKeyPairSync('ed25519');
        fs.writeFileSync(file,privateKey.export({format:'pem',type:'pkcs8'}),{mode:0o600,flag:'wx'});
    }
    const key=crypto.createPrivateKey(fs.readFileSync(file));
    if(key.asymmetricKeyType!=='ed25519') throw fail();
    return {key,public:crypto.createPublicKey(key).export({format:'jwk'}).x};
}

class Session {
    constructor(config,profile,name) {
        this.config=config;
        this.id=identity(profile);
        this.name=name;
        this.pending=null;
        this.retry=0;
        this.until=0;
        this.closed=false;
    }
    connect() {
        const {host,port,ca}=this.config;
        this.buf=Buffer.alloc(0);
        const s=this.sock=tls.connect({host,port,ca,servername:'social.privatespace.invalid',
            minVersion:'TLSv1.3',rejectUnauthorized:true});
        let phase=0;
        const stop=()=>{if(this.sock===s)this.reset();};
        s.once('error',stop);
        s.once('close',stop);
        s.setTimeout(11000,stop);
        s.on('data',chunk=>{
            if(this.sock!==s)return;
            try {
                this.buf=Buffer.concat([this.buf,chunk]);
                if(this.buf.length>maxFrame+1)throw fail();
                const n=this.buf.indexOf(10);
                if(n<0)return;
                if(n!==this.buf.length-1||!this.pending)throw fail();
                const line=this.buf.subarray(0,n).toString('utf8');
                this.buf=Buffer.alloc(0);
                if(phase===0){
                    const challenge=Buffer.from(line,'base64');
                    if(challenge.length!==32 || !s.authorized)throw fail();
                    const proof=crypto.sign(null,Buffer.concat([Buffer.from('PrivateSpace/v1:'),challenge,Buffer.from(this.name)]),this.id.key);
                    const pub=Buffer.from(this.id.public,'base64url').toString('base64');
                    s.write(JSON.stringify({name:this.name,public:pub,proof:proof.toString('base64')})+'\n');
                    phase=1;
                }else if(phase===1){
                    if(line!=='OK')throw fail();
                    phase=2;
                    this.retry=this.until=0;
                    s.write(this.pending.line);
                }else{
                    const result=JSON.parse(line);
                    if(!result || !Array.isArray(result.users) || !Array.isArray(result.mail))throw fail();
                    const pending=this.pending;
                    this.pending=null;
                    clearTimeout(pending.timer);
                    pending.resolve(result);
                }
            } catch {stop();}
        });
    }
    reset() {
        if(this.sock)this.sock.destroy();
        this.sock=null;
        if(this.pending){
            this.retry=Math.min(15000,Math.max(900,this.retry*2));
            this.until=Date.now()+this.retry;
            clearTimeout(this.pending.timer);
            this.pending.reject(fail());
            this.pending=null;
        }
    }
    send(action) {
        if(this.closed || this.pending || Date.now()<this.until)return Promise.reject(fail());
        const line=JSON.stringify(action)+'\n';
        if(Buffer.byteLength(line)>4096)return Promise.reject(fail());
        return new Promise((resolve,reject)=>{
            this.pending={line,resolve,reject,timer:setTimeout(()=>this.reset(),3800)};
            try {
                if(this.sock)this.sock.write(line);
                else this.connect();
            } catch {this.reset();}
        });
    }
    close(){this.closed=true;this.reset();}
}
function bridge(config,profile,name,localPort=PORT) {
    const {secret}=JSON.parse(fs.readFileSync(path.join(profile,'desktop.json')));
    if(!/^[\w-]{43}$/.test(secret) || !name || typeof name!=='string')throw fail();
    const session=new Session(config,profile,name.slice(0,48));
    const fleet=require('./fleet-bridge')(new Session(config,profile,name.slice(0,48)));
    const ticket=crypto.randomBytes(32).toString('base64url');
    // The Coherent draft is a different page from the hangar. Pass only the
    // confirmed room's ban mask to it, independently of Fleet permissions.
    const draftKey=crypto.createHmac('sha256',secret).update('draft-read-v2').digest('base64url');
    let active=null,trip=null,publicDrafts=null,observed=0;
    function observeRoom(result){
        if(!result||result.error||!Object.hasOwn(result,'room'))return;
        const r=result.room;
        active=r&&/^PrivateSpace0[12]$/.test(r.instance)&&r.session&&
            ['connect','draft'].includes(r.phase)&&r.people?.some(p=>p.id===result.me)?r:null;
        publicDrafts=result.publicDrafts;observed=Date.now();
        if(trip?.slot){
            if(publicDrafts?.[trip.slot]!==trip.mask)trip=null;
        }else if(!active||active.session!==trip?.session||active.id!==trip?.id)trip=null;
    }
    const local=http.createServer({maxHeaderSize:4096,requestTimeout:5000,headersTimeout:4000},async(req,res)=>{
        const origin=req.headers.origin||'null';
        const allowed=origin==='null'||/^coui:\/\/[a-zA-Z0-9._:/-]+$/.test(origin);
        const reply=(status,data={})=>{
            if(res.writableEnded)return;
            res.writeHead(status,{'Content-Type':'application/json','Cache-Control':'no-store',
                'Access-Control-Allow-Origin':allowed?origin:'null','Access-Control-Allow-Methods':'POST, OPTIONS',
                'Access-Control-Allow-Headers':'Content-Type','X-Content-Type-Options':'nosniff'});
            res.end(JSON.stringify(data));
        };
        try {
            const h=req.headers;
            if(req.socket.remoteAddress!==HOST || h.host!==HOST+':'+local.address().port ||
                !['/private','/lobby','/draft'].includes(req.url) || !allowed || h['sec-fetch-site']==='cross-site' ||
                (origin==='null' && h['sec-fetch-mode']))return reply(403);
            if(req.method==='OPTIONS')return reply(204);
            if(req.method!=='POST'||h['transfer-encoding']||!(+h['content-length']<=4096))return reply(400);
            let body='';
            req.setEncoding('utf8');
            for await(const part of req)body+=part;
            const obj=JSON.parse(body);
            if(req.url==='/draft'){
                if(obj?.auth!==draftKey||obj.op!=='draft')return reply(403);
                if(!trip||Date.now()>trip.until)return reply(200,{});
                trip.until=Math.min(trip.until,Date.now()+6000);
                return reply(200,{mask:trip.mask});
            }
            if(!obj || obj.auth!==(req.url==='/private'?secret:ticket))return reply(403);
            if(obj.op==='publicDraft'){
                const mask=publicDrafts?.[obj.slot];
                if(req.url!=='/private'||!/^PrivateSpace0[12]$/.test(obj.slot)||Date.now()-observed>5000||
                    !Number.isSafeInteger(mask)||mask<1||mask>=2**36)return reply(409);
                trip={slot:obj.slot,mask,until:Date.now()+90000};
                return reply(200,{mask});
            }
            if(obj.op==='prepareDraft'){
                const mask=active?.rules?.shipBans;
                if(req.url!=='/lobby'||!active||active.id!==obj.room||active.session!==obj.session||
                   !Number.isSafeInteger(mask)||mask<0||mask>=2**36)return reply(409);
                trip={id:active.id,session:active.session,mask,until:Date.now()+180000};
                return reply(200,{mask});
            }
            delete obj.auth;
            delete obj.name;
            if(obj.op==='dismiss')return reply(200,{});
            if(obj.op==='wake') {
                await session.send({op:'poll'});
                return reply(200,{ticket,port:local.address().port});
            }
            if(obj.op==='fleet')return reply(403,{});
            const result=await session.send(obj);
            observeRoom(result);
            fleet.observe(result);
            reply(200,result);
        }catch{reply(503);}
    });
    local.maxConnections=8;
    local.setTimeout(5500,s=>s.destroy());
    local.once('error',()=>{fleet.close();session.close();});
    local.listen(localPort,HOST);
    return {local,close(){fleet.close();session.close();local.close();local.closeAllConnections();}};
}
function start(profile,name) {
    const config=JSON.parse(fs.readFileSync(path.join(process.resourcesPath,'social.json'),'utf8'));
    if(config.port!==7786 || !require('node:net').isIPv4(config.host))throw fail();
    const local=path.join(profile,'gateway','host.pem');
    if(fs.existsSync(local) && fs.readFileSync(local,'utf8')===config.ca){
        const addresses=Object.values(require('node:os').networkInterfaces()).flat()
            .filter(a=>!a.internal && a.family==='IPv4' && /^192\.168\./.test(a.address));
        if(addresses.length===1)config.host=addresses[0].address;
    }
    return bridge(config,profile,name);
}
module.exports={start,bridge,Session};
