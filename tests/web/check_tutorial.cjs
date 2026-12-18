const {chromium}=require('playwright');
const http=require('node:http'),fs=require('node:fs'),path=require('node:path'),assert=require('node:assert/strict');
const root='/tmp/tyaga-tutorial-web';
const server=http.createServer((req,res)=>{
 const pathname=new URL(req.url,'http://localhost').pathname;
 const file=path.join(root,pathname==='/'?'index.html':pathname);
 const mime={'.html':'text/html','.js':'application/javascript','.wasm':'application/wasm'};
 try{res.setHeader('Content-Type',mime[path.extname(file)]||'application/octet-stream');res.end(fs.readFileSync(file));}
 catch(e){res.writeHead(404);res.end();}
});
(async()=>{
 await new Promise(resolve=>server.listen(4195,'127.0.0.1',resolve));
 const browser=await chromium.launch({executablePath:'/usr/bin/chromium',headless:true,args:['--no-sandbox']});
 try{
  const context=await browser.newContext({viewport:{width:1280,height:720},hasTouch:true});
  const page=await context.newPage();page.setDefaultTimeout(20000);const errors=[];page.on('console',m=>{if(/SCRIPT ERROR|Assertion failed/.test(m.text()))errors.push(m.text());});
  console.log('WEB: office tutorial');
  await page.goto('http://127.0.0.1:4195');
  await page.waitForFunction(()=>window.tyagaTutorial);
  assert.equal((await page.evaluate(()=>window.tyagaTutorial)).active,false,'Wait for introduction');
  await page.mouse.click(100,50);
  await page.waitForFunction(()=>window.tyagaTutorial?.first_frame&&window.tyagaTutorial.cover_alpha>0&&window.tyagaTutorial.cover_alpha<1);
  assert.equal((await page.evaluate(()=>window.tyagaTutorial)).elapsed,0,'Fade precedes minimum watch time');
  await page.mouse.click(100,50);await page.touchscreen.tap(500,100);await page.keyboard.press('Escape');
  assert((await page.evaluate(()=>window.tyagaTutorial)).active,'Early input cannot dismiss');
  await page.mouse.move(100,50);await page.mouse.down();
  await page.waitForFunction(()=>window.tyagaTutorial.elapsed>=2.1);
  await page.mouse.up();assert((await page.evaluate(()=>window.tyagaTutorial)).active,'Old held press is not a new click');
  // The actual decoder must loop the one-second stream for longer than its duration.
  for(const [width,height] of [[1280,720],[1920,1080],[1560,720],[720,1280]]){
   await page.setViewportSize({width,height});
   await page.waitForFunction(([w,h])=>Math.abs(window.tyagaTutorial.viewport[0]-w)<1&&Math.abs(window.tyagaTutorial.viewport[1]-h)<1,[width,height]);
   const s=await page.evaluate(()=>window.tyagaTutorial);const [x,y,w,h]=s.rect;
   assert(Math.abs(w/h-16/9)<0.001);assert(Math.abs(x-(width-w)/2)<1&&Math.abs(y-(height-h)/2)<1);
   assert(w<=width+1&&h<=height+1);assert(Math.abs(s.alpha-0.65)<0.001);assert(s.active);
  }
  await page.setViewportSize({width:1560,height:720});await page.waitForTimeout(100);
  await page.screenshot({path:'/tmp/tyaga-tutorial-widescreen.png'});
  // Tap in the dimmed side margin, not just on the video.
  await page.touchscreen.tap(20,300);await page.waitForFunction(()=>!window.tyagaTutorial.active&&!window.tyagaTutorial.blocking);
  assert.equal((await page.evaluate(()=>window.tyagaTutorial)).clicks,0,'Closing touch and emulated mouse do not reach office');
  assert.equal(await page.evaluate(()=>localStorage.getItem('tyaga.tutorial.office1.seen')),null,'Office dismissal does not write progress');
  await page.mouse.click(100,50);await page.waitForFunction(()=>window.tyagaTutorial.clicks===1);
  await page.reload();await page.waitForFunction(()=>window.tyagaTutorial&&!window.tyagaTutorial.active);
  assert.equal((await page.evaluate(()=>window.tyagaTutorial)).blocking,false,'Reload waits for introduction');
  await page.evaluate(()=>localStorage.setItem('tyaga.tutorial.office1.seen','1'));
  await page.mouse.click(100,50);
  await page.waitForFunction(()=>window.tyagaTutorial.active&&window.tyagaTutorial.first_frame);
  // An interrupted presentation is not marked as completed.
  const interrupted=await browser.newContext({viewport:{width:1280,height:720}});const second=await interrupted.newPage();second.setDefaultTimeout(20000);
  await second.goto('http://127.0.0.1:4195');await second.waitForFunction(()=>window.tyagaTutorial);await second.mouse.click(100,50);await second.waitForFunction(()=>window.tyagaTutorial?.first_frame);
  await second.reload();await second.waitForFunction(()=>window.tyagaTutorial);assert.equal((await second.evaluate(()=>window.tyagaTutorial)).active,false);await second.mouse.click(100,50);await second.waitForFunction(()=>window.tyagaTutorial?.first_frame&&window.tyagaTutorial.active);
  assert.equal(await second.evaluate(()=>localStorage.getItem('tyaga.tutorial.office1.seen')),null);
  console.log('WEB: shift tutorial');
  const shiftContext=await browser.newContext({viewport:{width:720,height:1280},hasTouch:true});
  const shift=await shiftContext.newPage();shift.setDefaultTimeout(20000);shift.on('console',m=>{if(/SCRIPT ERROR|Assertion failed/.test(m.text()))console.log(m.text());});
  await shift.goto('http://127.0.0.1:4195/?shift=1');
  for(let index=0;index<3;index++){
   console.log(`WEB: shift clip ${index+2}`);
   await shift.waitForFunction(i=>window.tyagaTutorial?.active&&window.tyagaTutorial.clip_index===i,index);
   assert.equal(await shift.evaluate(()=>localStorage.getItem('tyaga.tutorial.shift.2-4.seen')),null);
   await shift.touchscreen.tap(20,300);
   assert.equal((await shift.evaluate(()=>window.tyagaTutorial)).clip_index,index,'Early tap does not skip');
   await shift.waitForFunction(()=>window.tyagaTutorial.elapsed>=2.1);
   await shift.touchscreen.tap(20,300);
  }
  await shift.waitForFunction(()=>!window.tyagaTutorial.running&&!window.tyagaTutorial.blocking);
  assert.equal(await shift.evaluate(()=>localStorage.getItem('tyaga.tutorial.shift.2-4.seen')),'1');
  await shift.reload();await shift.waitForFunction(()=>window.tyagaTutorial);
  assert.equal((await shift.evaluate(()=>window.tyagaTutorial)).running,false,'Completed sequence stays dismissed after browser reload');
  console.log('WEB SHIFT TUTORIAL PASS: clips 2 → 3 → 4, minimum time per clip, mobile taps, persistence after full sequence, reload');
  assert.deepEqual(errors,[]);
  console.log('WEB TUTORIAL PASS: introduction trigger, fade in, real looping video, 2s guard, held press, four aspect ratios, margin tap, no click-through, repeat after introduction despite saved flag, interrupted playback');
 }finally{await browser.close();await new Promise(resolve=>server.close(resolve));}
})().catch(e=>{console.error(e);process.exitCode=1;server.close();});
