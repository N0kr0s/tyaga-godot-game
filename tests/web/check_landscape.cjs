const {chromium}=require('playwright');
const http=require('node:http'),fs=require('node:fs'),path=require('node:path'),assert=require('node:assert/strict');
const repo=path.resolve(__dirname,'../..');
const auth=process.env.TYAGA_AUTH_ROOT||path.resolve(repo,'../../tyaga-server-progression/public/auth');
const game=process.env.TYAGA_WEB_EXPORT||'/tmp/tyaga-landscape-release';
const types={'.html':'text/html','.css':'text/css','.js':'application/javascript','.png':'image/png','.wasm':'application/wasm'};
const server=http.createServer((req,res)=>{
  const url=new URL(req.url,'http://localhost');
  if(url.pathname==='/twitch/start'){res.end('Redirect verified');return;}
  const isAuth=url.pathname.startsWith('/auth/');
  const relative=url.pathname.replace(/^\/(auth|game)\//,'')||'index.html';
  if(relative.includes('..')){res.writeHead(400);res.end();return;}
  const file=path.join(isAuth?auth:game,relative);
  try{
    let body=fs.readFileSync(file);
    if(isAuth && file.endsWith('.html'))body=Buffer.from(body.toString().replaceAll('https://api.tyaga-game.ru/auth/','/auth/'));
    res.setHeader('Content-Type',types[path.extname(file)]||'application/octet-stream');
    res.end(body);
  }catch(e){res.writeHead(404);res.end();}
});
const stub='class Engine { constructor(config){} startGame(options){ window.__options=options; return new Promise((resolve,reject)=>{window.__finish=resolve;window.__fail=reject;}); } }';
(async()=>{
 await new Promise(r=>server.listen(4179,'127.0.0.1',r));
 const browser=await chromium.launch({executablePath:'/usr/bin/chromium',headless:true,args:['--no-sandbox','--enable-unsafe-swiftshader']});
 try{
  const sizes=[[568,320],[844,390],[932,430],[1280,720],[1920,1080]];
  for(const [width,height] of sizes){
   const context=await browser.newContext({viewport:{width,height},isMobile:width<1000,hasTouch:width<1000});
   const page=await context.newPage();
   const errors=[];page.on('pageerror',e=>errors.push(e.message));
   await page.goto('http://127.0.0.1:4179/auth/?challenge='+'a'.repeat(64));
   await page.locator('.background').evaluate(async el=>{const img=new Image();img.src=getComputedStyle(el).backgroundImage.slice(5,-2);await img.decode();});
   const button=page.locator('#twitchButton');
   const box=await button.boundingBox();
   assert(box.height>=48 && box.x>=0 && box.y>=0 && box.x+box.width<=width+1 && box.y+box.height<=height+1,JSON.stringify({width,height,box}));
   assert.equal(await page.locator('.screen').evaluate(el=>el.inert),false);
   assert.equal(await page.locator('#telegramButton').isVisible(),false);
   if(width===844||width===1920)await page.screenshot({path:'/tmp/auth-landscape-'+width+'.png'});
   await page.setViewportSize({width:390,height:844});
   assert.equal(await page.locator('.rotate-notice').count(),0);
   assert(!(await page.locator('.screen').evaluate(el=>el.inert)));
   const portraitButton=await button.boundingBox();
   assert(portraitButton.height>=48 && portraitButton.x>=0 && portraitButton.x+portraitButton.width<=391 && portraitButton.y+portraitButton.height<=845);
   if(width===844)await page.screenshot({path:'/tmp/auth-portrait-390.png'});
   await page.setViewportSize({width,height});
   await page.waitForFunction(()=>!document.querySelector('.screen').inert);
   if(width<1000)await button.tap();else await button.click();
   await page.waitForURL('**/twitch/start?challenge=*');
   assert.equal(new URL(page.url()).searchParams.get('challenge'),'a'.repeat(64));
   assert.deepEqual(errors,[]);
   await context.close();
  }
  for(const [width,height] of [[320,568],[1080,1920]]){
   const page=await browser.newPage({viewport:{width,height}});
   await page.goto('http://127.0.0.1:4179/auth/#challenge='+'b'.repeat(64));
   const button=page.locator('#twitchButton');
   const bounds=await button.boundingBox();
   assert(bounds.height>=48 && bounds.x>=0 && bounds.x+bounds.width<=width+1 && bounds.y+bounds.height<=height+1);
   await button.click();
   await page.waitForURL('**/twitch/start?challenge=*');
   assert.equal(new URL(page.url()).searchParams.get('challenge'),'b'.repeat(64));
   await page.close();
  }
  const context=await browser.newContext({viewport:{width:844,height:390},isMobile:true,hasTouch:true});
  const page=await context.newPage();
  await page.route('**/TYAGA.js',route=>route.fulfill({contentType:'application/javascript',body:stub}));
  await page.goto('http://127.0.0.1:4179/game/');
  await page.waitForFunction(()=>!!window.__options);
  await page.evaluate(()=>window.__options.onProgress(35,100));
  assert.equal(await page.locator('#loadingPercent').textContent(),'35%');
  await page.waitForTimeout(250);
  await page.screenshot({path:'/tmp/loader-landscape-844.png'});
  await page.evaluate(()=>window.__options.onProgress(0,0));
  assert(await page.locator('#progressFill').evaluate(el=>el.classList.contains('is-indeterminate')));
  await page.setViewportSize({width:390,height:844});
  await page.waitForFunction(()=>document.getElementById('canvas').inert);
  assert(await page.locator('.rotate-notice').isVisible());
  assert(await page.locator('#canvas').evaluate(el=>el.inert));
  await page.evaluate(()=>window.__finish());
  await page.waitForFunction(()=>document.getElementById('loadingPercent').textContent==='100%');
  assert(await page.locator('#loader').isVisible(),'Keep progress UI over the native splash until first frame');
  await page.evaluate(()=>window.dispatchEvent(new Event('tyaga:first-frame')));
  await page.waitForFunction(()=>!document.getElementById('loader'));
  assert(await page.locator('.rotate-notice').isVisible(),'Guard survives engine startup');
  await page.setViewportSize({width:844,height:390});
  await page.waitForFunction(()=>!document.getElementById('canvas').inert);
  assert(!(await page.locator('#canvas').evaluate(el=>el.inert)));
  assert.equal(await page.evaluate(()=>document.activeElement.id),'canvas');
  await context.close();
  for(const [width,height] of sizes){
   const page=await browser.newPage({viewport:{width,height}});
   await page.route('**/TYAGA.js',route=>route.fulfill({contentType:'application/javascript',body:stub}));
   await page.goto('http://127.0.0.1:4179/game/');
   await page.waitForFunction(()=>!!window.__options);
   const bounds=await page.locator('.loading-ui').boundingBox();
   assert(bounds.x>=0 && bounds.y>=0 && bounds.x+bounds.width<=width+1 && bounds.y+bounds.height<=height+1);
   assert(Math.abs(bounds.x+bounds.width/2-width/2)<1,'Progress UI is centered');
   await page.evaluate(()=>window.__options.onProgress(42,100));
   await page.waitForTimeout(250);
   assert(await page.locator('#progressBar').isVisible());
   assert((await page.locator('#loadingText').textContent()).includes('ЗАГРУЖАЕМ'));
   if(width===568||width===1280)await page.screenshot({path:'/tmp/loader-centered-'+width+'.png'});
   await page.evaluate(()=>window.__fail(new Error('Проверка ошибки запуска. '.repeat(30)+'<script>not executable</script>')));
   await page.locator('#errorBox.is-visible').waitFor();
   await page.locator('#retryButton').scrollIntoViewIfNeeded();
   assert(await page.locator('#retryButton').isVisible());
   const retry=await page.locator('#retryButton').boundingBox();
   assert(retry.height>=48 && retry.y+retry.height<=height+1);
   if(width===568)await page.screenshot({path:'/tmp/loader-error-568.png'});
   await page.close();
  }
  const missing=await browser.newPage({viewport:{width:844,height:390}});
  await missing.route('**/TYAGA.js',route=>route.fulfill({status:404,body:''}));
  await missing.goto('http://127.0.0.1:4179/game/');
  await missing.locator('#errorBox.is-visible').waitFor();
  assert((await missing.locator('#errorMessage').textContent()).includes('движок'));
  await missing.close();
  const live=await browser.newPage({viewport:{width:844,height:390}});
  await live.addInitScript(()=>Object.defineProperty(document,'fullscreenEnabled',{get:()=>false}));
  const engineErrors=[];live.on('pageerror',e=>engineErrors.push(e.message));
  await live.route('https://api.tyaga-game.ru/**',route=>route.fulfill({status:503,contentType:'application/json',body:'{"error":"test_offline"}'}));
  await live.goto('http://127.0.0.1:4179/game/');
  await live.waitForFunction(()=>!document.getElementById('loader'),{},{timeout:60000});
  assert.deepEqual(engineErrors,[],'Real exported engine boots without JavaScript errors');
  await live.screenshot({path:'/tmp/tyaga-engine-auth-landscape.png'});
  await live.mouse.click(100,350);
  await live.waitForTimeout(800);
  assert.deepEqual(engineErrors,[],'Exported auth screen can enter the office');
  await live.screenshot({path:'/tmp/tyaga-engine-office-smoke.png'});
  await live.close();
  console.log('LANDSCAPE HTML CHECKS PASS: responsive auth in both orientations, touch and challenge redirect, loader gating, progress, startup and errors');
 }finally{await browser.close();server.close();}
})().catch(e=>{console.error(e);server.close();process.exitCode=1});
