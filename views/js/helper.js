const { ipcRenderer } = require('electron')
const https = require('https');

const patchManifest = require('./patch_manifest.js');
const steam = require('./find-steam.js');

module.exports.openExternal = function (url) {
    ipcRenderer.invoke('openExternalBrowser',url)
};

// callback(err, res, body) - same shape as the old `request` library callback.
// Uses https directly because the server expects a GET with a body, which fetch() refuses.
function isTokenValid(token, callback) {
    steam(folder=>{
        let level=patchManifest.patchLevel;
        try {
            const info=JSON.parse(require('fs').readFileSync(require('path').join(folder,'bootlegger.json')));
            if (info.status==='ok' && Number.isSafeInteger(info.version)) level=info.version;
        } catch { /* No game patch yet. */ }
        checkToken(token,callback,level);
    });
}
function checkToken(token,callback,level) {
    const body = Buffer.from(String(token || ''), 'utf8');
    const req = https.request('https://lifeline.returnvector.net/api/v0/discord/bearercheck', {
        method: 'GET',
        timeout: 15000,
        headers: {
            'Content-Type': 'application/json',
            'Content-Length': body.length,
            'Accept-Charset': 'utf-8',
            'User-Agent': 'fs-bootstrapper',
            'X-Patch-Level': level
        }
    }, (res) => {
        const chunks = [];
        res.on('data', (c) => chunks.push(c));
        res.on('end', () => callback(null, res, Buffer.concat(chunks).toString('utf8')));
        res.on('error', (err) => callback(err, null, null));
    });
    req.on('timeout', () => req.destroy(new Error('Request timed out')));
    req.on('error', (err) => callback(err, null, null));
    req.end(body);
}

module.exports.isTokenValid = isTokenValid;
