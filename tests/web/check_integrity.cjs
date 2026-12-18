const {chromium}=require('playwright');
const http=require('node:http'),fs=require('node:fs'),path=require('node:path'),assert=require('node:assert/strict');
const root='/tmp/tyaga-integrity-web';
const server=http.createServer((req,res)=>{
 const name=new URL(req.url,'http://localhost').pathname;
 const file=path.join(root,name==='/'?'index.html':name);
 const mime={'.html':'text/html','.js':'application/javascript','.wasm':'application/wasm'};
 try{res.setHeader('Content-Type',mime[path.extname(file)]||'application/octet-stream');res.end(fs.readFileSync(file));}
 catch(e){res.writeHead(404);res.end();}
});
(async()=>{
 await new Promise(resolve=>server.listen(4187,'127.0.0.1',resolve));
 const browser=await chromium.launch({executablePath:'/usr/bin/chromium',headless:true,args:['--no-sandbox']});
 try {
  const context=await browser.newContext();const page=await context.newPage();
  page.on('console',m=>{if(m.text().includes('SCRIPT ERROR'))console.error(m.text());});
  await page.goto('http://127.0.0.1:4187');
  await page.waitForFunction(()=>window.tyagaTest==='saved');
  const before=await page.evaluate(()=>JSON.parse(localStorage.getItem('tyaga_shift_987654321')));
  assert(before.pending.request_id);assert(!JSON.stringify(before).includes('token'));
  const oldLaunch=before.launch_id;assert(oldLaunch);
  await page.reload();await page.waitForFunction(()=>window.tyagaTest==='new_launch_ready');
  const after=await page.evaluate(()=>JSON.parse(localStorage.getItem('tyaga_shift_987654321')));
  assert.deepEqual(after.pending,{});assert.equal(after.run_id,'');assert.notEqual(after.launch_id,oldLaunch);
  const completed=await browser.newContext();await completed.addInitScript(()=>window.tyagaCase='committed');
  const completedPage=await completed.newPage();await completedPage.goto('http://127.0.0.1:4187');await completedPage.waitForFunction(()=>window.tyagaTest==='saved');
  await completedPage.reload();await completedPage.waitForFunction(()=>window.tyagaTest==='new_launch_ready');
  const denied=await browser.newContext();await denied.addInitScript(()=>{Storage.prototype.setItem=function(){throw new DOMException('Denied','SecurityError')};});
  const deniedPage=await denied.newPage();await deniedPage.goto('http://127.0.0.1:4187');
  await deniedPage.waitForFunction(()=>window.tyagaTest==='storage_unavailable');
  const rejected=await browser.newContext();await rejected.addInitScript(()=>window.tyagaCase='reject');
  const rejectedPage=await rejected.newPage();await rejectedPage.goto('http://127.0.0.1:4187');
  await rejectedPage.waitForFunction(()=>window.tyagaTest==='rejection_resumed');
  const cancelled=await browser.newContext();await cancelled.addInitScript(()=>window.tyagaCase='cancel');
  const cancelledPage=await cancelled.newPage();await cancelledPage.goto('http://127.0.0.1:4187');
  await cancelledPage.waitForFunction(()=>window.tyagaTest==='cancel_saved');
  await cancelledPage.reload();await cancelledPage.waitForFunction(()=>window.tyagaTest==='cancel_restored');
  for(const scenario of ['legacy','legacy_other']) {
   const context=await browser.newContext();await context.addInitScript(s=>window.tyagaCase=s,scenario);
   const legacyPage=await context.newPage();await legacyPage.goto('http://127.0.0.1:4187');
   await legacyPage.waitForFunction(()=>window.tyagaTest==='legacy_checked');
  }
  console.log('WEB LAUNCH POLICY PASS: reload discards prior gameplay and registers new launch; committed receipt restored; current-launch rejection/resume and cancel; storage denied; id isolation');
 }finally{await browser.close();await new Promise(resolve=>server.close(resolve));}
})().catch(e=>{console.error(e);process.exitCode=1;server.close();});
