const {chromium}=require('playwright');
const http=require('node:http'),fs=require('node:fs'),path=require('node:path'),assert=require('node:assert/strict');
const root=process.env.TYAGA_WEB_EXPORT||'/tmp/tyaga-audio-release';
const base=process.env.TYAGA_WEB_URL||'http://127.0.0.1:4181/';
const mime={'.html':'text/html','.js':'application/javascript','.png':'image/png','.wasm':'application/wasm'};
const server=http.createServer((req,res)=>{
 const name=new URL(req.url,'http://localhost').pathname;
 if(name.includes('..')){res.writeHead(400);res.end();return;}
 const file=path.join(root,name==='/'?'index.html':name);
 try{res.setHeader('Content-Type',mime[path.extname(file)]||'application/octet-stream');res.end(fs.readFileSync(file));}
 catch(_){res.writeHead(404);res.end();}
});
async function level(page){
 let peak=0;
 for(let i=0;i<10;i++){
  await page.waitForTimeout(100);
  const rms=await page.evaluate(()=>{
   let max=0;
   for(const meter of window.audioMeters){const data=new Float32Array(meter.fftSize);meter.getFloatTimeDomainData(data);let power=0;for(const value of data)power+=value*value;max=Math.max(max,Math.sqrt(power/data.length));}
   return max;
  });peak=Math.max(peak,rms);
 }
 return peak;
}
(async()=>{
 await new Promise(r=>server.listen(4181,'127.0.0.1',r));
 const browser=await chromium.launch({executablePath:'/usr/bin/chromium',headless:true,args:['--no-sandbox','--enable-unsafe-swiftshader']});
 try{
  const context=await browser.newContext({viewport:{width:960,height:432},hasTouch:true,isMobile:true});
  await context.addInitScript(()=>{
   Object.defineProperty(document,'fullscreenEnabled',{get:()=>false});
   window.audioContexts=[];window.audioMeters=[];
   const Native=window.AudioContext;
   window.AudioContext=class extends Native{constructor(...args){super(...args);window.audioContexts.push(this);}};
   const connect=AudioNode.prototype.connect;
   AudioNode.prototype.connect=function(destination,...args){
    const result=connect.call(this,destination,...args);
    if(destination instanceof AudioDestinationNode){const meter=this.context.createAnalyser();meter.fftSize=2048;connect.call(this,meter);window.audioMeters.push(meter);}
    return result;
   };
  });
  const page=await context.newPage();const errors=[];
  page.on('pageerror',e=>errors.push(e.message));
  page.on('console',m=>{if(/SCRIPT ERROR|Parse Error|Failed loading resource/.test(m.text()))errors.push(m.text());});
  await page.route('https://api.tyaga-game.ru/**',r=>r.fulfill({status:503,headers:{'Access-Control-Allow-Origin':'*'},contentType:'application/json',body:'{}'}));
  async function office(){await page.goto(base);await page.locator('#loader').waitFor({state:'detached',timeout:120000});await page.touchscreen.tap(90,394);await page.waitForTimeout(1200);}
  await office();
  assert((await page.evaluate(()=>window.audioContexts.map(c=>c.state))).includes('running'),'Browser unlocks audio after touch');
  const audible=await level(page);assert(audible>0.00001,`Office music must produce real audio, got ${audible}`);
  await page.touchscreen.tap(924,33);await page.waitForTimeout(150);
  await page.screenshot({path:'/tmp/tyaga-audio-office-menu.png'});
  // Office's centered native VBox: sliders at logical x=600..1000, y=275/388.
  await page.touchscreen.tap(362,257);await page.waitForTimeout(200);
  assert(await level(page)>0.00001,'Muting effects does not stop music');
  await page.touchscreen.tap(362,189);await page.waitForTimeout(300);
  const silent=await level(page);assert(silent<0.00001,`Music slider really mutes output, got ${silent}`);
  await page.waitForTimeout(600);
  await page.screenshot({path:'/tmp/tyaga-audio-office-muted.png'});
  await page.reload();await page.locator('#loader').waitFor({state:'detached',timeout:120000});await page.touchscreen.tap(90,394);await page.waitForTimeout(1200);
  assert(await level(page)<0.00001,'Mute survives browser reload');
  await page.touchscreen.tap(924,33);await page.waitForTimeout(150);
  await page.touchscreen.tap(480,189);await page.waitForTimeout(200);
  assert(await level(page)>0.00001,'Music can be restored after reload');
  await page.touchscreen.tap(480,121);await page.waitForTimeout(100);
  await page.keyboard.press('d');await page.waitForTimeout(1200);await page.keyboard.press('d');await page.waitForTimeout(1200);
  await page.touchscreen.tap(924,216);await page.waitForTimeout(3000);
  await page.keyboard.press('p');await page.waitForTimeout(200);
  await page.screenshot({path:'/tmp/tyaga-audio-shop-menu.png'});
  assert(await level(page)>0.00001,'Shuffled shop music plays through the shared music mix');
  await page.touchscreen.tap(373,153);await page.waitForTimeout(300);
  assert(await level(page)<0.00001,'Shop music is muted independently while paused');
  await page.touchscreen.tap(548,222);
  await page.touchscreen.tap(480,88);await page.waitForTimeout(100);
  await page.keyboard.press('d');
  assert(await level(page)>0.00001,'Confirmed sale produces audible SFX with music muted');
  assert.deepEqual(errors,[]);
  console.log('AUDIO WEB PASS: real PCM output, separate effects/music controls, persistent mute after reload, shop transition; initial RMS',audible.toFixed(5));
  await context.close();
 }finally{await browser.close();server.close();}
})().catch(e=>{console.error(e);server.close();process.exitCode=1;});
