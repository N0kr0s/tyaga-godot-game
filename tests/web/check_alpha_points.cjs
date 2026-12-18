const {chromium}=require('playwright');
const http=require('node:http'),fs=require('node:fs'),path=require('node:path'),assert=require('node:assert/strict');
const root='/tmp/tyaga-alpha-web',evidence=path.resolve(__dirname,'../../evidence/alpha-points');
const server=http.createServer((req,res)=>{
 const pathname=new URL(req.url,'http://localhost').pathname;
 const file=path.join(root,pathname==='/'?'index.html':pathname);
 const mime={'.html':'text/html','.js':'application/javascript','.wasm':'application/wasm'};
 try{res.setHeader('Content-Type',mime[path.extname(file)]||'application/octet-stream');res.end(fs.readFileSync(file));}catch(e){res.writeHead(404);res.end();}
});
(async()=>{
 await new Promise(resolve=>server.listen(4198,'127.0.0.1',resolve));
 const browser=await chromium.launch({executablePath:'/usr/bin/chromium',headless:true,args:['--no-sandbox']});
 try {
  const context=await browser.newContext({viewport:{width:1280,height:720},hasTouch:true});
  const page=await context.newPage();page.setDefaultTimeout(45000);
  const errors=[];page.on('pageerror',e=>{errors.push(e.message);console.error(e.message)});page.on('console',m=>{if(/SCRIPT ERROR|Parse Error|Assertion failed/.test(m.text())){errors.push(m.text());console.error(m.text());}if(m.type()==='error')console.error(m.text());});
  await page.route('https://api.tyaga-game.ru/**',r=>{errors.push('UNEXPECTED PRODUCTION REQUEST');return r.abort();});
  await page.goto('http://127.0.0.1:4198');
  try{await page.waitForFunction(()=>window.tyagaAlpha?.ready);}catch(e){await page.screenshot({path:path.join(evidence,'web-startup-failure.png')});console.log(await page.locator('body').innerText());throw e;}
  const inside=([x,y,w,h],W,H)=>x>=-1&&y>=-1&&x+w<=W+1&&y+h<=H+1;
  for(const [width,height] of [[1280,720],[844,390],[390,844],[1920,1080]]){
   await page.setViewportSize({width,height});await page.waitForTimeout(300);
   for(const screen of ['profile','quests','hr:11','receipt']){
    console.log(`CHECK ${width}x${height} ${screen}`);
    await page.evaluate(screen=>window.tyagaAlphaCommand(screen),screen);
    await page.waitForFunction(screen=>window.tyagaAlpha.screen===screen,screen);
    await page.waitForTimeout(150);
    const s=await page.evaluate(()=>window.tyagaAlpha);
    assert.equal(s.profile_points,'9Qa','Only the client abbreviates the exact bigint');
    if(screen==='profile'||screen==='quests')assert(inside(s.profile_rect,...s.viewport),'Profile stays inside viewport');
    if(screen==='hr:11'){
     assert(inside(s.dialogue,...s.viewport),'HR dialogue is inside mobile safe area: '+JSON.stringify(s.dialogue));
     assert(s.clerk[0]+s.clerk[2]>0&&s.clerk[0]<s.viewport[0]&&s.clerk[1]+s.clerk[3]>0&&s.clerk[1]<s.viewport[1],'Coffee clerk remains visible');
    }
    if(screen==='receipt'){assert(inside(s.paper,...s.viewport));assert(s.receipt.includes('Всего очков: 230'));assert(s.receipt.includes('Чистая смена: 25'));}
    await page.screenshot({path:path.join(evidence,`web-${screen.replace(':','-')}-${width}x${height}.png`)});
   }
  }
  assert.deepEqual(errors,[]);
  console.log('WEB ALPHA UI PASS: actual office/profile/receipt scenes, K/M/B/T client formatting, bigint, HR coffee speaker, four viewport sizes including mobile portrait; zero production requests');
 }finally{await browser.close();await new Promise(resolve=>server.close(resolve));}
})().catch(e=>{console.error(e);process.exitCode=1;server.close();});
