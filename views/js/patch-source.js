// The fork ships no game executable. Resolve only Tiger's official Windows patch archives.
const crypto = require('crypto');
const fs = require('fs');
const path = require('path');
const https = require('https');
const { readZip } = require('../../scripts/lib/zip');
const { patchLevel, dataMapping } = require('./patch_manifest');
const project = 'Tigerhacker/fractured-bootstrapper';
const pinned = { version: '2.1.2', level: patchLevel,
    digest: 'a0dc4e00669d433889d95d8e273dcfdd5a162d7482b2cedd6d486287d8a83018' };
const sha = data => crypto.createHash('sha256').update(data).digest('hex');
const allowed = new Set(['api.github.com','github.com','release-assets.githubusercontent.com','objects.githubusercontent.com']);

function download(url, limit, redirects = 3) {
    return new Promise((resolve, reject) => {
        const u = new URL(url);
        if (redirects < 0 || !allowed.has(u.hostname) || u.protocol !== 'https:' || u.port)
            throw Error('Unexpected GitHub redirect');
        const req = https.get(u, { headers: { 'User-Agent': 'Makichika-Bootstrapper' } }, res => {
            if ([301,302,307,308].includes(res.statusCode) && res.headers.location) {
                res.resume();
                return resolve(download(new URL(res.headers.location,u),limit,redirects-1));
            }
            if (res.statusCode !== 200) {
                res.resume();
                return reject(Error('GitHub returned HTTP ' + res.statusCode));
            }
            let size = 0;
            const chunks = [];
            res.on('error',reject);
            res.on('data', chunk => {
                size += chunk.length;
                if (size > limit) res.destroy(Error('Patch download too large'));
                else chunks.push(chunk);
            });
            res.on('end',()=>resolve(Buffer.concat(chunks)));
        });
        req.setTimeout(30000,()=>req.destroy(Error('GitHub timeout')));
        req.on('error',reject);
    });
}

async function latest() {
    const data = await download('https://api.github.com/repos/'+project+'/releases/latest', 2000000);
    const release = JSON.parse(data);
    for (const a of release.assets) {
        const m = /^fractured-space-patch-v(\d+\.\d+\.\d+)-pl(\d+)\.zip$/.exec(a.name);
        if (!m || 'v'+m[1] !== release.tag_name || !/^sha256:[a-f0-9]{64}$/.test(a.digest)) continue;
        if (+m[2] === pinned.level && m[1]===pinned.version && a.digest==='sha256:'+pinned.digest) return pinned;
        if (+m[2] <= pinned.level) throw Error('Unexpected Tiger release. Check for launcher updates.');
        return { version:m[1], level:+m[2], digest:a.digest.slice(7) };
    }
    throw Error('Tiger changed the release format. Check for launcher updates.');
}

function verify(file, release) {
    if (sha(fs.readFileSync(file)) !== release.digest) throw Error('Tiger archive hash mismatch');
    const entries = new Map(readZip(file).map(e=>[e.name,e]));
    const meta = JSON.parse(entries.get('bootlegger.json').read());
    const sums = entries.get('SHA256SUMS.txt').read().toString().trim().split(/\r?\n/);
    const hashes = new Map(sums.map(line=>line.split('  ').reverse()));
    if (meta.version !== release.level || meta.status !== 'ok' || hashes.size !== dataMapping.length)
        throw Error('New patch layout. Update the launcher before installing.');
    const mapping = dataMapping.map(v=>{
        const entry = entries.get(v.dest);
        if (!entry) throw Error('Missing patch file: '+v.dest);
        const digest = sha(entry.read());
        if (hashes.get(v.dest) !== digest || (release.level===patchLevel && digest!==v.sha256))
            throw Error('Unexpected file in patch: '+v.dest);
        return {...v, sha256:digest, read:entry.read};
    });
    return { level:release.level, mapping };
}

async function load(cache, channel, installed, status) {
    let release = pinned;
    if (channel==='tiger') {
        try { release = await latest(); }
        catch (e) {
            if (installed > pinned.level || !fs.existsSync(path.join(cache,pinned.digest+'.zip'))) throw e;
            status('Tiger update check unavailable. Using verified v'+pinned.version);
        }
        if (release.level < installed) throw Error('Refusing to downgrade the installed Tiger patch.');
    }
    fs.mkdirSync(cache,{recursive:true});
    const zip = path.join(cache,release.digest+'.zip');
    if (!fs.existsSync(zip) || sha(fs.readFileSync(zip))!==release.digest) {
        const name = 'fractured-space-patch-v'+release.version+'-pl'+release.level+'.zip';
        status('Downloading Tiger v'+release.version+'…');
        const buf = await download('https://github.com/'+project+'/releases/download/v'+release.version+'/'+name, 384*1024*1024);
        if (sha(buf)!==release.digest) throw Error('Download verification failed');
        const temp = zip+'.'+crypto.randomUUID();
        fs.writeFileSync(temp,buf,{flag:'wx'});
        try { fs.renameSync(temp,zip); } finally { fs.rmSync(temp,{force:true}); }
    }
    status('Verifying patch files…');
    return verify(zip,release);
}
module.exports = { sha, pinned, latest, verify, load };
