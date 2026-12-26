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
    const ticket=crypto.randomBytes(32).toString('base64url');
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
                !['/private','/lobby'].includes(req.url) || !allowed || h['sec-fetch-site']==='cross-site' ||
                (origin==='null' && h['sec-fetch-mode']))return reply(403);
            if(req.method==='OPTIONS')return reply(204);
            if(req.method!=='POST'||h['transfer-encoding']||!(+h['content-length']<=4096))return reply(400);
            let body='';
            req.setEncoding('utf8');
            for await(const part of req)body+=part;
            const obj=JSON.parse(body);
            if(!obj || obj.auth!==(req.url==='/private'?secret:ticket))return reply(403);
            delete obj.auth;
            delete obj.name;
            if(obj.op==='dismiss')return reply(200,{});
            if(obj.op==='wake') {
                await session.send({op:'poll'});
                return reply(200,{ticket,port:local.address().port});
            }
            reply(200,await session.send(obj));
        }catch{reply(503);}
    });
    local.maxConnections=8;
    local.setTimeout(5500,s=>s.destroy());
    local.once('error',()=>session.close());
    local.listen(localPort,HOST);
    return {local,close(){session.close();local.close();local.closeAllConnections();}};
}
function start(profile,name) {
    const config=JSON.parse(fs.readFileSync(path.join(process.resourcesPath,'social.json'),'utf8'));
    if(config.port!==7786 || !require('node:net').isIPv4(config.host))throw fail();
    const local=path.join(profile,'gateway','host.pem');
    if(fs.existsSync(local) && fs.readFileSync(local,'utf8')===config.ca)config.host='192.168.1.200';
    return bridge(config,profile,name);
}
module.exports={start,bridge,Session};
