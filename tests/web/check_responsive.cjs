const {chromium}=require('playwright');
const http=require('node:http'),fs=require('node:fs'),path=require('node:path'),assert=require('node:assert/strict');
const root=process.env.TYAGA_WEB_EXPORT||'/tmp/tyaga-widescreen-release';
const mime={'.html':'text/html','.js':'application/javascript','.png':'image/png','.wasm':'application/wasm'};
const server=http.createServer((req,res)=>{
 const name=new URL(req.url,'http://localhost').pathname;
 if(name.includes('..')){res.writeHead(400);res.end();return;}
 const file=path.join(root,name==='/'?'index.html':name);
 try{res.setHeader('Content-Type',mime[path.extname(file)]||'application/octet-stream');res.end(fs.readFileSync(file));}
 catch(_){res.writeHead(404);res.end();}
});
async function assertOffice(page){
 const shot=await page.screenshot();
 const colorful=await page.evaluate(async data=>{
  const image=new Image();image.src=data;await image.decode();
  const c=document.createElement('canvas');c.width=160;c.height=72;
  const ctx=c.getContext('2d');ctx.drawImage(image,0,0,160,72);
  const pixels=ctx.getImageData(0,0,160,72).data;let count=0;
  for(let i=0;i<pixels.length;i+=4){const hi=Math.max(pixels[i],pixels[i+1],pixels[i+2]),lo=Math.min(pixels[i],pixels[i+1],pixels[i+2]);if(hi>60&&hi-lo>20)count++;}
  return count/(160*72);
 },'data:image/png;base64,'+shot.toString('base64'));
 assert(colorful>0.2,'Office must actually render after training click, not remain on the auth screen');
}
(async()=>{
 await new Promise(r=>server.listen(4180,'127.0.0.1',r));
 const browser=await chromium.launch({executablePath:'/usr/bin/chromium',headless:true,args:['--no-sandbox','--enable-unsafe-swiftshader']});
 try{
  // Model browser support/denial deterministically; use real trusted pointer events.
  for(const [denial,touch] of [[false,false],[true,false],[false,true],[true,true]]){
   const page=await browser.newPage({viewport:{width:844,height:390},hasTouch:touch,isMobile:touch});
   await page.addInitScript(({denial})=>{
    window.fullscreenRequests=0;window.gameClicks=0;
    Object.defineProperty(document,'fullscreenEnabled',{get:()=>true});
    Element.prototype.requestFullscreen=()=>{window.fullscreenRequests++;return denial?Promise.reject(Error('Denied')):Promise.resolve();};
   },{denial});
   await page.route('**/TYAGA.js',r=>r.fulfill({contentType:'application/javascript',body:'class Engine {startGame(){return new Promise(()=>{});}}'}));
   await page.goto('http://127.0.0.1:4180/');
   await page.evaluate(()=>document.getElementById('canvas').addEventListener('pointerdown',()=>window.gameClicks++));
   if(touch)await page.touchscreen.tap(100,100);else await page.mouse.click(100,100);
   assert.equal(await page.evaluate(()=>window.fullscreenRequests),1);
   assert.equal(await page.evaluate(()=>window.gameClicks),0,'Fullscreen gesture never reaches game');
   await page.waitForTimeout(500);
   await page.evaluate(()=>document.getElementById('loader').remove());
   if(touch)await page.touchscreen.tap(100,100);else await page.mouse.click(100,100);
   assert.equal(await page.evaluate(()=>window.fullscreenRequests),1,'No repeated automatic fullscreen');
   assert.equal(await page.evaluate(()=>window.gameClicks),1,'Next gesture works even after fullscreen denial');
   await page.evaluate(()=>window.tyagaDisplay.toggleFullscreen());
   assert.equal(await page.evaluate(()=>window.fullscreenRequests),2,'Explicit menu request may retry');
   await page.close();
  }
  const context=await browser.newContext({viewport:{width:844,height:390},hasTouch:true,isMobile:true});
  await context.addInitScript(()=>Object.defineProperty(document,'fullscreenEnabled',{get:()=>false}));
  const page=await context.newPage();
  const errors=[];page.on('pageerror',e=>errors.push(e.message));
  page.on('console',m=>{if(/SCRIPT ERROR|Parse Error|Assertion failed/.test(m.text()))errors.push(m.text());});
  await page.route('https://api.tyaga-game.ru/**',r=>r.fulfill({status:503,headers:{'Access-Control-Allow-Origin':'*'},contentType:'application/json',body:'{"error":"test_offline"}'}));
  await page.goto('http://127.0.0.1:4180/');
  await page.locator('#loader').waitFor({state:'detached',timeout:60000});
  await page.evaluate(()=>{window.availableCalls=0;const get=window.tyagaDisplay.available;window.tyagaDisplay.available=()=>{window.availableCalls++;return get();};});
  await page.touchscreen.tap(90,350);
  await page.waitForTimeout(1000);
  await assertOffice(page);
  for(const [width,height] of [[1280,720],[844,390],[960,432],[904,407],[2560,1080]]){
   await page.setViewportSize({width,height});await page.waitForTimeout(250);
   await page.screenshot({path:`/tmp/tyaga-wide-office-${width}.png`});
   const metrics=await page.evaluate(()=>window.tyagaDisplay.metrics());
   if(metrics[4]!==width)console.log(await page.evaluate(()=>({inner:innerWidth,client:document.documentElement.clientWidth,visual:visualViewport.width,canvas:document.getElementById('canvas').getAttribute('style'),html:document.documentElement.getBoundingClientRect().width,body:document.body.getBoundingClientRect().width})));
   assert.equal(metrics[4],width);assert.equal(metrics[5],height);
  }
  await page.setViewportSize({width:844,height:390});
  await page.keyboard.press('d');await page.waitForTimeout(1200);
  await page.screenshot({path:'/tmp/tyaga-wide-office-middle.png'});
  // Archivist's introduction, then the employee profile on a second interaction.
  const s=390/720, extra=(844/s-1280)/2;
  await page.touchscreen.tap((1191+extra)*s,558*s);
  for(let n=0;n<14;n++){await page.touchscreen.tap(400,370);await page.waitForTimeout(100);}
  await page.touchscreen.tap((1191+extra)*s,558*s);await page.waitForTimeout(350);
  await page.screenshot({path:'/tmp/tyaga-wide-profile.png'});
  await page.keyboard.press('Escape');await page.waitForTimeout(200);
  await page.keyboard.press('d');await page.waitForTimeout(1200);
  await page.screenshot({path:'/tmp/tyaga-wide-office-last.png'});
  await page.touchscreen.tap(844-60*s,195);
  await page.waitForTimeout(3000);
  await page.screenshot({path:'/tmp/tyaga-wide-shop.png'});
  await page.keyboard.press('s');await page.waitForTimeout(500);
  await page.screenshot({path:'/tmp/tyaga-wide-desk-closed.png'});
  await page.touchscreen.tap((extra+713)*s,441*s);await page.waitForTimeout(650);
  await page.screenshot({path:'/tmp/tyaga-wide-desk-open.png'});
  await page.keyboard.press('Escape');await page.waitForTimeout(450);
  await page.evaluate(()=>{window.menuFullscreenRequests=0;window.tyagaDisplay.toggleFullscreen=()=>{window.menuFullscreenRequests++;};});
  await page.keyboard.press('p');await page.waitForTimeout(100);
  await page.touchscreen.tap(422,522*s);
  assert.equal(await page.evaluate(()=>window.menuFullscreenRequests),0,'Unsupported fullscreen has no active menu target');
  await page.evaluate(()=>{window.tyagaDisplay.available=()=>true;});
  await page.keyboard.press('p');await page.waitForTimeout(100);
  await page.keyboard.press('p');await page.waitForTimeout(150);
  await page.screenshot({path:'/tmp/tyaga-wide-pause.png'});
  console.log('FULLSCREEN CAPABILITY',await page.evaluate(()=>({enabled:document.fullscreenEnabled,available:window.tyagaDisplay.available(),calls:window.availableCalls})));
  await page.touchscreen.tap(422,522*s);
  assert.equal(await page.evaluate(()=>window.menuFullscreenRequests),1,'Godot pause menu calls the HTML fullscreen bridge');
  // Motion sampling detects stalls; software-rendered CI FPS isn't a device benchmark.
  const frames=await page.evaluate(()=>new Promise(resolve=>{let last=performance.now();const samples=[];function next(now){samples.push(now-last);last=now;if(samples.length===30)resolve(samples);else requestAnimationFrame(next);}requestAnimationFrame(next);}));
  console.log('FRAME SAMPLE ms median:',frames.sort((a,b)=>a-b)[15].toFixed(1));
  assert.deepEqual(errors,[]);
  await context.close();
  const retina=await browser.newContext({viewport:{width:960,height:432},deviceScaleFactor:2.5,isMobile:true,hasTouch:true});
  await retina.addInitScript(()=>Object.defineProperty(document,'fullscreenEnabled',{get:()=>false}));
  const highDpi=await retina.newPage();
  await highDpi.route('https://api.tyaga-game.ru/**',r=>r.fulfill({status:503,headers:{'Access-Control-Allow-Origin':'*'},contentType:'application/json',body:'{}'}));
  await highDpi.goto('http://127.0.0.1:4180/');
  await highDpi.locator('#loader').waitFor({state:'detached',timeout:60000});
  await highDpi.screenshot({path:'/tmp/tyaga-wide-auth-retina.png'});
  await highDpi.touchscreen.tap(90,394);await highDpi.waitForTimeout(1000);
  await assertOffice(highDpi);
  await highDpi.screenshot({path:'/tmp/tyaga-wide-office-retina.png'});
  await retina.close();
  const fullscreen=await browser.newPage({viewport:{width:844,height:390}});
  await fullscreen.route('**/TYAGA.js',r=>r.fulfill({contentType:'application/javascript',body:'class Engine {startGame(){return new Promise(()=>{});}}'}));
  await fullscreen.goto('http://127.0.0.1:4180/');
  if(await fullscreen.evaluate(()=>window.tyagaDisplay.available())){
   await fullscreen.mouse.click(100,100);
   await fullscreen.waitForFunction(()=>!!document.fullscreenElement);
   await fullscreen.evaluate(()=>document.exitFullscreen());
   await fullscreen.waitForFunction(()=>!document.fullscreenElement);
  }
  await fullscreen.close();
  console.log('RESPONSIVE WEB PASS: fullscreen request/denial and input isolation, real engine, responsive office/shop/profile/desk captures');
 }finally{await browser.close();server.close();}
})().catch(e=>{console.error(e);server.close();process.exitCode=1;});
