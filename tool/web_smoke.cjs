// Run against the packaged site with playwright-core available on NODE_PATH.
const { chromium, webkit } = require('playwright-core');
const http = require('node:http');
const fs = require('node:fs');
const path = require('node:path');
const assert = require('node:assert/strict');

const root = path.resolve('build/web');
const types = {'.html':'text/html','.js':'application/javascript','.wasm':'application/wasm','.json':'application/json','.ttf':'font/ttf','.png':'image/png'};
const server = http.createServer((req, res) => {
  const relative = new URL(req.url, 'http://localhost').pathname;
  const file = path.resolve(root, '.' + (relative === '/' ? '/index.html' : relative));
  if (!file.startsWith(root + path.sep) || !fs.existsSync(file) || !fs.statSync(file).isFile()) {
    res.writeHead(404).end();
    return;
  }
  res.setHeader('content-type',types[path.extname(file)] || 'application/octet-stream');
  fs.createReadStream(file).pipe(res);
});

server.listen(0,'127.0.0.1',async () => {
  const address = process.env.GAME_URL || 'http://127.0.0.1:'+server.address().port+'/';
  let browser;
  try {
    browser = process.env.BROWSER==='webkit' ? await webkit.launch() : await chromium.launch({channel:process.env.BROWSER || 'msedge', headless:true});
    const context = await browser.newContext({viewport:{width:390,height:844}});
    const page = await context.newPage();
    const errors = [], external = new Set();
    context.on('request',req=>{
      const url = new URL(req.url());
      if (url.protocol.startsWith('http') && url.origin !== new URL(address).origin) external.add(url.origin);
    });
    page.on('pageerror',err=>{errors.push(err.message);console.error(err.message);});
    page.on('console',msg=>console.log(msg.text().slice(0,200)));
    context.on('requestfailed',req=>console.log(req.url(),req.failure()));
    page.setDefaultTimeout(25000);
    await page.goto(address);
    await page.waitForFunction(()=>window.offlineStatus==='Ready offline' && navigator.serviceWorker.controller && document.querySelector('flutter-view') && localStorage.length>0);
    await context.setOffline(true);
    const generate = args => page.evaluate(args=>new Promise((resolve,reject)=>{
      const w=new Worker('puzzles.js');
      w.onmessage=e=>{w.terminate();resolve(JSON.parse(e.data)?.s?.length);};
      w.onerror=()=>reject(Error('Puzzle worker failed'));
      w.postMessage(JSON.stringify(args));
      setTimeout(()=>reject(Error('Worker timeout')),10000);
    }), args);
    assert.equal(await generate([0,0,42]),81);
    assert.equal(await generate([1,0,10000014]),81);
    const saved = () => {
      const value = JSON.parse(localStorage.getItem('sudoaptku.session'));
      return (typeof value === 'string' ? JSON.parse(value) : value).game;
    };
    await page.waitForTimeout(500);
    await page.keyboard.press('n');
    await page.keyboard.press('3');
    await page.waitForTimeout(500);
    const initial = await page.evaluate(saved);
    assert.ok(initial.pencil && initial.now.n[initial.selected]===4);
    await page.reload();
    await page.waitForFunction(()=>document.querySelector('flutter-view'));
    await page.waitForTimeout(2300);
    assert.deepEqual((await page.evaluate(saved)).now,initial.now);
    await page.keyboard.press('p');
    await page.waitForTimeout(500);
    assert.ok((await page.evaluate(saved)).paused);
    assert.deepEqual(errors,[]);
    assert.deepEqual([...external],[]);
    console.log('Offline reload, saved input, pause, puzzle worker and local-only resources passed.');
  } finally {
    if(browser) await browser.close();
    server.close();
  }
});
