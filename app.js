'use strict';
const localize = (key, ...args) => window.PondI18n ? PondI18n.t(key, ...args) : key.replace(/\{(\d+)\}/g, (_, i) => args[i]);
const {PALETTES,SPECIES,MAX_FISH,speciesInfo,validFishColor,createSpeciesFish,createDefaultSchool,configureSchool,weatherFromCode,clamp,createFish,PondSimulation,sanitizeSave,randomSeed}=PondCore;
const $=s=>document.querySelector(s);
const ICONS={
  fish:'M3 12c4-7 11-8 16-3l3-4v14l-3-4C14 20 7 19 3 12Z M8 11h.01 M13 6l-2-3 M13 18l-2 3',
  feed:'M5 13c0 5 3 8 7 8s7-3 7-8H5Z M3 13h18 M9 3v2 M15 5v2 M12 8v1',
  trophy:'M8 3h8v7a4 4 0 0 1-8 0V3Z M8 5H4v3a4 4 0 0 0 4 4 M16 5h4v3a4 4 0 0 1-4 4 M12 14v6 M8 21h8',
  sun:'M12 3V1 M12 23v-2 M3 12H1 M23 12h-2 M4 4l2 2 M18 18l2 2 M4 20l2-2 M18 6l2-2 M17 12a5 5 0 1 1-10 0 5 5 0 0 1 10 0',
  cloudy:'M7 18a5 5 0 1 1 1-10 6 6 0 0 1 11 3 3.5 3.5 0 0 1 0 7H7Z',
  rain:'M5 15a4 4 0 0 1 1-8 6 6 0 0 1 11 1 4 4 0 0 1 2 7 M7 18l-1 3 M12 17l-1 3 M17 18l-1 3',
  snow:'M12 2v20 M3 7l18 10 M3 17 21 7 M9 4l3 3 3-3 M9 20l3-3 3 3 M3 10l4-1 1-4 M16 19l1-4 4-1 M3 14l4 1 1 4 M16 5l1 4 4 1',
  moon:'M20 14a8.5 8.5 0 1 1-10-11 7 7 0 0 0 10 11Z',
  sliders:'M5 3v4 M5 11v10 M12 3v10 M12 17v4 M19 3v3 M19 10v11 M2 7h6v4H2V7Z M9 13h6v4H9v-4Z M16 6h6v4h-6V6Z',
  'sound-off':'M11 4 5 9H2v6h3l6 5V4Z M16 9l6 6 M22 9l-6 6',
  sound:'M11 4 5 9H2v6h3l6 5V4Z M15 8a6 6 0 0 1 0 8 M18 5a10 10 0 0 1 0 14',
  expand:'M8 3H3v5 M16 3h5v5 M21 16v5h-5 M8 21H3v-5',
  close:'M6 6l12 12 M18 6 6 18',
  more:'M5 12h.01 M12 12h.01 M19 12h.01'
};
// Duotone controls for the midnight aquarium interface.
const UI_GLYPHS={
  more:'<circle cx="5.5" cy="12" r="1.8"/><circle cx="12" cy="12" r="1.8"/><circle cx="18.5" cy="12" r="1.8"/>',
  school:'<path opacity=".35" d="M3 15c3-4 7-4 10-1l4-2v7l-4-2c-3 3-7 3-10-2Z"/><path d="M7 8c3.3-4.2 7.6-4.2 11 0l4-2.5v8L18 11c-3.4 4.2-7.7 4.2-11-3Z"/><circle cx="15.8" cy="7.6" r=".85" fill="#102034"/>',
  settings:'<path fill-rule="evenodd" d="m10 2-.6 2.4-1.8 1L5.2 5l-2 3.5L5 10.2v2L3.2 14l2 3.5 2.4-.4 1.8 1 .6 2.4h4l.6-2.4 1.8-1 2.4.4 2-3.5-1.8-1.8v-2l1.8-1.7-2-3.5-2.4.4-1.8-1L14 2h-4Zm2 5.7a3.5 3.5 0 1 0 0 7 3.5 3.5 0 0 0 0-7Z"/>',
  dismiss:'<path d="m7.2 6 4.8 4.8L16.8 6 18 7.2 13.2 12l4.8 4.8-1.2 1.2-4.8-4.8L7.2 18 6 16.8l4.8-4.8L6 7.2Z"/>',
  chevron:'<path d="m9 5 7 7-7 7-1.4-1.4 5.6-5.6-5.6-5.6Z"/>',
  plus:'<path d="M11 5h2v6h6v2h-6v6h-2v-6H5v-2h6Z"/>',
  minus:'<rect x="5" y="11" width="14" height="2" rx="1"/>',
  check:'<path d="m9.2 17.5-5-5 1.6-1.6 3.4 3.4L18.1 5.4 19.7 7Z"/>',
  reset:'<path d="M5 8a8 8 0 1 1-1 6M5 3v5h5" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"/>',
  feeding:'<path opacity=".35" d="M3 12h18l-2 7a3 3 0 0 1-3 2H8a3 3 0 0 1-3-2Z"/><path d="M2 10h20v3H2Z"/><circle cx="8" cy="5" r="1.6"/><circle cx="15" cy="3" r="1.5"/><circle cx="17" cy="7" r="1.2"/>',
  audio:'<path d="M3 9h4l6-5v16l-6-5H3Z"/><path opacity=".4" d="M16 7.2a7 7 0 0 1 0 9.6l-1.4-1.4a5 5 0 0 0 0-6.8Zm3-3a11.3 11.3 0 0 1 0 15.6l-1.4-1.4a9.3 9.3 0 0 0 0-12.8Z"/>',
  speed:'<path opacity=".3" d="M3 16a9 9 0 1 1 18 0v3H3Z"/><path d="m11 12 7-6-4 9a2 2 0 1 1-3-3ZM5 17h14v2H5Z"/>',
  display:'<path opacity=".3" d="M3 3h18a2 2 0 0 1 2 2v12H1V5a2 2 0 0 1 2-2Z"/><path d="M1 16h22v3H13v2h4v2H7v-2h4v-2H1Zm5-9h3v5H6Zm5-2h3v7h-3Zm5 3h3v4h-3Z"/>',
  waves:'<path opacity=".35" d="M2 5c3-3 5 3 8 0s5 3 8 0 4 0 4 0v4c-3-3-5 3-8 0S9 12 6 9 2 9 2 9Z"/><path d="M2 13c3-3 5 3 8 0s5 3 8 0 4 0 4 0v4c-3-3-5 3-8 0s-5 3-8 0-4 0-4 0Z"/>',
  music:'<path opacity=".3" d="M9 4 21 1v5L9 9Z"/><path d="M9 5h2v12a4 4 0 1 1-2-3.5Zm10-1h2v10a4 4 0 1 1-2-3.5Z"/>',
  drop:'<path opacity=".3" d="M12 1S4 10 4 15a8 8 0 0 0 16 0c0-5-8-14-8-14Z"/><path d="M7 14h2a4 4 0 0 0 4 4v2a6 6 0 0 1-6-6Z"/>'
};
const icon=n=>UI_GLYPHS[n]?`<svg class="ui-glyph" viewBox="0 0 24 24" aria-hidden="true"><g fill="currentColor" stroke="none">${UI_GLYPHS[n]}</g></svg>`:`<svg viewBox="0 0 24 24" aria-hidden="true"><path d="${ICONS[n]||ICONS.sun}"/></svg>`;
function icons(root=document){root.querySelectorAll('[data-icon]').forEach(e=>e.innerHTML=icon(e.dataset.icon));}
icons();
let saved=null,savedRaw=null;try{savedRaw=JSON.parse(localStorage.getItem('bichi-pond-v1')??localStorage.getItem('xitan-pond-v1')??localStorage.getItem('bitan-pond-v1'));saved=sanitizeSave(savedRaw);}catch{}
const defaults={background:PondThemes.DEFAULT_ID,feedOn:true,jumpOn:true,weather:'sunny',speed:1,turtles:false,crabs:false,silverCarp:false,butterflies:false,names:false,quality:'high',autoWeather:false,location:null,night:false,water:true,waterType:'bubbles',waterVol:.6,weatherSound:true,weatherVol:.6,music:'guqin',musicVol:.5,sfx:true,volume:.7,rainAmount:.5,snowAmount:.5,soundOn:true};
const settings={...defaults};
// Copy valid values from a stored settings object (this page's save, or one written by another window).
function readSettings(src){if(PondThemes.valid(src.background))settings.background=src.background;for(const key of ['feedOn','jumpOn','turtles','crabs','butterflies','names','autoWeather','night','sfx','water','weatherSound','soundOn'])if(typeof src[key]==='boolean')settings[key]=src[key];
  if(PondAudio.MUSIC.includes(src.music))settings.music=src.music;if(PondAudio.WATERS.includes(src.waterType))settings.waterType=src.waterType;for(const key of ['volume','waterVol','weatherVol','musicVol','rainAmount','snowAmount'])if(Number.isFinite(src[key]))settings[key]=clamp(src[key],0,1);
  if(['sunny','cloudy','rain','snow'].includes(src.weather))settings.weather=src.weather;
  settings.speed=clamp(Number(src.speed)||1,.3,2);
  if(['high','eco'].includes(src.quality))settings.quality=src.quality;
  const l=src.location;if(l&&typeof l.name==='string'&&Number.isFinite(l.latitude)&&Number.isFinite(l.longitude))settings.location={name:l.name.slice(0,80),latitude:clamp(l.latitude,-90,90),longitude:clamp(l.longitude,-180,180)};
}
if(saved)readSettings(saved.settings);
function dayKey(){return new Date().toLocaleDateString('en-CA');}
let daily=saved?.daily?.date===dayKey()?{date:dayKey(),count:clamp(Number(saved.daily.count)||0,0,999999)}:{date:dayKey(),count:0};
// Acknowledged Home Screen feeds are persisted with the web save, making native retries idempotent.
let widgetDaily={date:dayKey(),count:0};
if(savedRaw?.widgetDaily?.date===dayKey())widgetDaily.count=clamp(Math.floor(Number(savedRaw.widgetDaily.count)||0),0,999999);
// Render only the managed collection, including an explicitly empty saved pond.
// Legacy silverCarp preferences no longer create an invisible, uneditable resident shoal.
const fish=saved?.fish||createDefaultSchool();
const sound=new PondAudio.PondAudio();sound.configure(PondThemes.options(settings));
let canvas=$('#world');const labels=$('#labels'),labelCtx=labels.getContext('2d');
const simulation=new PondSimulation(fish,innerWidth,innerHeight,Math.random);
let width=innerWidth,height=innerHeight,dpr=1,feedMode=settings.feedOn,zen=false,paused=false,activePanel='',last=0,time=0,lastFrame=0,hostFps=60;
let previewFish=null,previewCanvas=null,previewSprite=null,previewKey='',weatherData=null,toastTimer=0,persistTimer=0,weatherRequest=0,citySearchController=null;
let renderer=null,scene=null,bedImage=null,activeBackground=settings.background,backgroundRequest=0,backgroundPending='';const sprites=PondArt.miscSprites(),spriteCache=new Map(),PREVIEW_K=4.6;
const prefersReduced=matchMedia('(prefers-reduced-motion: reduce)').matches;
// ?mode=wallpaper: the pond as a desktop or phone live wallpaper. No controls (the home screen has its own);
// taps on empty desktop space arrive through pondTap. The host stops drawing it whenever it is hidden.
const wallpaperMode=new URLSearchParams(location.search).get('mode')==='wallpaper';
if(wallpaperMode)document.body.classList.add('wallpaper');
if(prefersReduced&&!saved){settings.speed=.4;settings.quality='eco';document.body.classList.add('reduced-motion');}
// Several pages can share one pond (the desktop wallpaper on each screen plus its interactive window, the Android
// wallpaper and its app, or browser tabs); each host passes a page's saves to the others (see __pondSync).
// rev stamps the last change a person made (settings, names, fish added or let go); eating only bumps counts, which merge.
const editSignature=()=>JSON.stringify([settings,simulation.fish.map(f=>[f.id,f.species,f.color,f.name,f.palette,f.size,f.seed,marksHash(f.marks)])]);
let rev=Number(saved?.rev)||0,editSig=editSignature();
function persist(){const sig=editSignature();if(sig!==editSig)rev=Date.now();editSig=sig;const data=JSON.stringify({rev,fish:simulation.fish.map(({id,species,color,name,palette,size,seed,eaten,marks})=>({id,species:species||'koi',color,name,palette,size,seed,eaten,marks})),settings,daily,widgetDaily});
  try{localStorage.setItem('bichi-pond-v1',data);}catch{toast('浏览器暂时无法保存，下次打开可能无法恢复记录');}
  try{window.webkit?.messageHandlers?.pond?.postMessage(data);}catch{}try{window.PondHost?.postMessage(data);}catch{}try{window.chrome?.webview?.postMessage(data);}catch{}}
// Take in a save written by another page: its settings and collection if its edit is newer, and the larger meal counts either way.
function applyExternalSave(raw){let data;try{data=JSON.parse(raw);}catch{return;}const s=sanitizeSave(data);if(!s)return;
  const previousBackground=settings.background;
  const newer=(Number(data.rev)||0)>rev,byId=new Map(simulation.fish.map(f=>[f.id,f]));
  if(s.daily?.date===daily.date)daily.count=Math.max(daily.count,clamp(Number(s.daily.count)||0,0,999999));
  if(newer){rev=Number(data.rev);const quality=settings.quality,auto=settings.autoWeather;readSettings(s.settings);setFeedMode(settings.feedOn,{save:false,notify:false});
    const next=s.fish.map(src=>{const f=byId.get(src.id);if(!f)return src;const look=f.color!==src.color||f.species!==src.species||f.palette!==src.palette||f.seed!==src.seed||f.size!==src.size||marksHash(f.marks)!==marksHash(src.marks);
      Object.assign(f,{color:src.color,species:src.species,name:src.name,palette:src.palette,size:src.size,seed:src.seed,marks:src.marks,eaten:Math.max(f.eaten,src.eaten)});if(look)f.spriteReady=false;return f;});
    for(const f of simulation.fish)if(!next.includes(f)&&scene){scene.drop(f.x*width,f.y*height,12*scene.scale,.8);scene.wakes.delete(f);}
    simulation.fish.splice(0,simulation.fish.length,...next);simulation.allFish.forEach((f,i)=>{if(f.spriteCell!==i)f.spriteReady=false;});uploadSprites();
    if(settings.quality!==quality)resize();applyWeather();if(settings.autoWeather&&!auto)fetchWeather();syncSound();
  }else for(const src of s.fish){const f=byId.get(src.id);if(f)f.eaten=Math.max(f.eaten,src.eaten);}
  if(settings.background!==previousBackground)selectBackground(settings.background,{save:false,notify:false});
  editSig=editSignature();updateMeta();if(activePanel==='ranking')renderRanking();if(newer&&activePanel==='fish')renderFish();}
window.__pondSync=applyExternalSave;
// Native widget feeds have an independent daily counter; add only the unacknowledged difference.
window.__pondWidgetSync=entry=>{
  if(!entry||entry.date!==dayKey()||!Number.isFinite(entry.count))return;
  if(daily.date!==dayKey())daily={date:dayKey(),count:0};
  if(widgetDaily.date!==dayKey())widgetDaily={date:dayKey(),count:0};
  const count=clamp(Math.floor(entry.count),0,999999),delta=Math.max(0,count-widgetDaily.count);
  if(delta){daily.count=clamp(daily.count+delta,0,999999);widgetDaily.count=count;
    if(scene){simulation.feed(width*.5,height*.5);scene.drop(width*.5,height*.5,9*scene.scale,.7);}
    updateMeta();
  }
};
addEventListener('storage',e=>{if(e.key==='bichi-pond-v1'&&e.newValue)applyExternalSave(e.newValue);});
function scheduleSave(){clearTimeout(persistTimer);persistTimer=setTimeout(persist,500);}
function toast(message){$('#toast').textContent=localize(message);$('#toast').classList.add('visible');clearTimeout(toastTimer);toastTimer=setTimeout(()=>$('#toast').classList.remove('visible'),3200);}
// Draw at the screen's full pixel density (phones are 2.5–3.5×; the canvas size cap in the renderer keeps big
// desktop screens in check). A device that cannot keep up steps down in two stages, never below 1×, for this session.
const perf={t:0,n:0,level:0,scales:[1,.72,.5]};
const targetFps=()=>Math.min(hostFps,settings.quality==='eco'?30:60);
function resize(){
  width=innerWidth;height=innerHeight;dpr=settings.quality==='eco'?1:Math.max(1,Math.min(devicePixelRatio||1,3)*perf.scales[perf.level]);
  simulation.width=width;simulation.height=height;simulation.scale=clamp(Math.min(width,height)/720,.66,1.25);
  labels.width=Math.round(width*dpr);labels.height=Math.round(height*dpr);
  if(renderer){renderer.resize(width,height,dpr,settings.quality);scene.layout(width,height);}
}
addEventListener('resize',resize);resize();
// Sprites are keyed by what they depict; pond fish never change after creation, the preview does.
function marksHash(marks){let h=marks?marks.length:0;if(marks)for(const m of marks)h=(h*31+Math.round(m.x*10)*7+Math.round(m.y*10)*13+m.r*17+parseInt(m.color.slice(1),16))|0;return h;}
const spriteKey=f=>`${f.species||'koi'}:${f.color||''}:${f.palette}:${f.seed}:${marksHash(f.marks)}`;
function fishCanvas(f){const key=spriteKey(f);let c=spriteCache.get(key);if(!c){c=PondArt.fishSprite(f,PondGL.FISH_PPU);spriteCache.set(key,c);if(spriteCache.size>120)spriteCache.delete(spriteCache.keys().next().value);}return c;}
function uploadSprites(){if(!renderer)return;simulation.allFish.forEach((f,i)=>{if(!f.spriteReady||f.spriteCell!==i){renderer.setFish(i,fishCanvas(f));f.spriteReady=true;f.spriteCell=i;}});}
let waterTap=null;
const DOUBLE_TAP_MS=320;
function cancelWaterTap(){if(waterTap)clearTimeout(waterTap.timer);waterTap=null;}
function handleWaterTap(x,y,single=feedAt){
  if(!scene)return;
  if(!settings.jumpOn){cancelWaterTap();single(x,y);return;}
  const now=performance.now();
  if(waterTap&&now-waterTap.time<=DOUBLE_TAP_MS&&Math.hypot(x-waterTap.x,y-waterTap.y)<=36){
    cancelWaterTap();
    if(simulation.jumpAt(x,y,prefersReduced))scene.startle(x,y);else scene.drop(x,y,7*scene.scale,.3);
    return;
  }
  if(waterTap){const previous=waterTap;cancelWaterTap();previous.single(previous.x,previous.y);}
  waterTap={x,y,time:now,single,timer:setTimeout(()=>{const tap=waterTap;waterTap=null;if(tap&&!dialog.open&&!document.hidden)tap.single(tap.x,tap.y);},DOUBLE_TAP_MS)};
}
function bindCanvas(){canvas.addEventListener('pointerdown',e=>{if(e.isPrimary!==false&&(e.button===0||e.button===undefined))handleWaterTap(e.clientX,e.clientY);});canvas.addEventListener('keydown',e=>{if(e.code==='Space'){e.preventDefault();feedAt(width*.5,height*.5);}});}
bindCanvas();
function createPond(){
  renderer=PondGL.createRenderer(canvas,bedImage,sprites,()=>{renderer=null;createPond();},PondScene.floatMask(bedImage.naturalWidth,bedImage.naturalHeight,PondThemes.get(activeBackground).pond));
  if(!renderer){toast('当前浏览器无法绘制池塘');return;}
  if(renderer.canvas!==canvas){canvas=renderer.canvas;bindCanvas();}
  document.body.classList.toggle('gl',renderer.kind==='webgl2');
  if(scene)scene.R=renderer;else scene=new PondScene.PondScene(renderer,simulation);
  scene.setBackdrop(PondThemes.get(activeBackground).pond);
  const options=PondThemes.options(settings);resize();scene.update(0,options);scene.setLook(options.weather,options.night,undefined,options);
  simulation.allFish.forEach(f=>f.spriteReady=false);uploadSprites();
}
function drawLabels(){
  if(!settings.names){if(labels.dataset.on){labelCtx.clearRect(0,0,labels.width,labels.height);labels.dataset.on='';}return;}
  labels.dataset.on='1';labelCtx.setTransform(dpr,0,0,dpr,0,0);labelCtx.clearRect(0,0,width,height);
  labelCtx.font='11px "PingFang SC","Microsoft YaHei",sans-serif';labelCtx.textAlign='center';labelCtx.lineJoin='round';labelCtx.lineWidth=3;labelCtx.strokeStyle='rgba(34,52,45,.55)';labelCtx.fillStyle='#fbf9ec';
  for(const f of simulation.allFish){const x=f.x*width,y=f.y*height-16*f.size*simulation.scale;labelCtx.strokeText(f.name,x,y);labelCtx.fillText(f.name,x,y);}
}
function drawPreview(dt){
  if(!previewCanvas||!previewFish||!dialog.open)return;
  const c=previewCanvas.getContext('2d'),key=spriteKey(previewFish);c.clearRect(0,0,previewCanvas.width,previewCanvas.height);
  if(key!==previewKey){previewSprite=PondArt.fishSprite(previewFish,5,previewSprite);previewKey=key;}
  if(!previewFish.painting)previewFish.phase+=dt*4.2;
  PondScene.drawKoi2D(c,previewFish,previewSprite,sprites,previewCanvas.width*.53,previewCanvas.height*.5,0,previewFish.size*PREVIEW_K,previewFish.painting?0:.5);
}
function frame(now){requestAnimationFrame(frame);const frameInterval=1000/Math.min(hostFps,settings.quality==='eco'?30:60);if(now-lastFrame<frameInterval*.8)return;lastFrame=now;const dt=last?Math.min((now-last)/1000,.05):.016;last=now;if(paused||document.hidden||!renderer)return;time+=dt;
  // Judge smoothness against the frame rate this pond aims for, not a fixed number (a 30 fps host is not "slow").
  if(time>4&&perf.level<2&&dpr>1){perf.t+=dt;perf.n++;if(perf.t>5){const fps=perf.n/perf.t;if(fps<targetFps()*.75){perf.level++;resize();if(!wallpaperMode)toast('已自动调低画面精度，让池塘保持流畅');}perf.log=fps;perf.t=perf.n=0;}}
  // A status line in the host's log now and then (Android logcat, WebView2 dev tools) for checking a device.
  if(time>=(perf.next??8)){perf.next=time+60;console.info(`[pond] ${Math.round(perf.log||0)} fps · ${dpr.toFixed(2)}x · ${renderer.canvas.width}×${renderer.canvas.height} · level ${perf.level}`);}
  const eaten=simulation.totalEaten;simulation.step(dt,settings.speed);if(eaten!==simulation.totalEaten)scheduleSave();
  for(const e of simulation.events.splice(0)){
    if(e.type==='eat'){scene.drop(e.x,e.y,5*scene.scale,.3);if(sound.active)sound.gulp();}
    else if(e.type==='jumpTail'){scene.drop(e.x,e.y,7*e.strength*scene.scale,.3);scene.splash(e.x,e.y,.65*e.strength,false);}
    else if(e.type==='jumpLaunch'||e.type==='jumpLand'){scene.fishSplash(e.x,e.y,e.strength,e.type==='jumpLand');if(sound.active)sound.plop();}
  }
  const sceneOptions=PondThemes.options(settings);scene.setLook(sceneOptions.weather,sceneOptions.night,dt,sceneOptions);scene.update(dt,sceneOptions);
  for(const e of scene.events.splice(0))if(e.type==='thunder')sound.thunderAfter(e.delay,e.strength);
  scene.draw(sceneOptions);renderer.render(time,dt,scene.look);
  drawLabels();drawPreview(dt);
}
function loadBackdrop(id){
  const theme=PondThemes.get(id),src=id==='lotus'?(window.POND_IMAGE||theme.image):(window.POND_BACKGROUNDS?.[id]||theme.image);
  return new Promise((resolve,reject)=>{
    const image=new Image(),timer=setTimeout(()=>{image.onload=image.onerror=null;reject(Error('timeout'));},15000);
    image.pondFullTank=!!theme.fullTank;
    image.onload=()=>{clearTimeout(timer);resolve(image);};image.onerror=()=>{clearTimeout(timer);reject(Error('image'));};image.src=src;
  });
}
function updateBackgroundPicker(){
  document.querySelectorAll('.background-tile[data-background]').forEach(b=>{
    b.setAttribute('aria-checked',b.dataset.background===activeBackground);
    b.setAttribute('aria-busy',b.dataset.background===backgroundPending);
    b.querySelector('.background-status').textContent=b.dataset.background===backgroundPending?'载入中…':b.dataset.background===activeBackground?'已选择':'';
  });
}
async function selectBackground(id,{save=true,notify=true}={}){
  if(window.PondAccess&&!window.PondAccess.themeAllowed(id))return false;
  if(!PondThemes.valid(id))return false;
  const request=++backgroundRequest; backgroundPending=id;updateBackgroundPicker();
  try{
    const image=await loadBackdrop(id);if(request!==backgroundRequest)return false;
    if(window.PondAccess&&!window.PondAccess.themeAllowed(id)){backgroundPending='';return false;}
    const theme=PondThemes.get(id);
    if(renderer)renderer.setBedImage(image,PondScene.floatMask(image.naturalWidth,image.naturalHeight,theme.pond));
    bedImage=image;activeBackground=id;settings.background=id;backgroundPending='';
    document.documentElement.style.setProperty('--pond-bed-size',theme.fullTank?'100% 100%':'cover');
    document.documentElement.dataset.pondBackground=id;document.body.classList.toggle('underwater',!theme.pond);
    $('.pond-bed').style.backgroundImage=`url("${theme.image}")`;
    if(scene){scene.setBackdrop(theme.pond);const options=PondThemes.options(settings);scene.setLook(options.weather,options.night,undefined,options);scene.update(0,options);}
    applyWeather();updateBackgroundPicker();
    if(save)persist();if(notify)toast(localize('已切换为「{0}」',localize(theme.name)));return true;
  }catch{
    if(request!==backgroundRequest)return false;
    backgroundPending='';settings.background=activeBackground;updateBackgroundPicker();
    if(notify)toast('背景载入失败，已保留当前画面');return false;
  }
}
async function start(){
  const requested=settings.background;
  if(!await selectBackground(requested,{save:false,notify:false})){
    if(!await selectBackground(PondThemes.DEFAULT_ID,{save:false,notify:false})){toast('水景背景载入失败');return;}
    toast(localize('所选背景暂不可用，已恢复「{0}」',localize(PondThemes.get(PondThemes.DEFAULT_ID).name)));persist();
  }
  createPond();requestAnimationFrame(frame);
}

start();
function updateMeta(){if(daily.date!==dayKey())daily={date:dayKey(),count:0};$('#fish-count').textContent=`${simulation.fish.length} 尾鱼儿`;$('#fed-count').textContent=`今日投喂 ${daily.count} 次`;}
function feedAt(x,y){if(!scene)return;scene.startle(x,y);if(!feedMode){scene.drop(x,y,9*scene.scale,.9);simulation.scare(x,y,170*scene.scale);sound.tap();return;}scene.drop(x,y,7*scene.scale,.5);const before=simulation.food.length;if(simulation.feed(x,y)){for(const p of simulation.food.slice(before))scene.drop(p.x,p.y,3*scene.scale,.22);if(daily.date!==dayKey())daily={date:dayKey(),count:0};daily.count++;updateMeta();scheduleSave();if(sound.active)sound.plop();}else toast('鱼食还没吃完，让小鱼慢慢享用吧');}
const appMenu=$('#app-menu');
function setFeedMode(on,{save=true,notify=true}={}){
  feedMode=!!on;settings.feedOn=feedMode;
  $('#feed-button').classList.toggle('active',feedMode);$('#feed-button').setAttribute('aria-pressed',feedMode);
  $('#pond-hint').textContent=feedMode?'轻点水面，投下一点欢喜':'轻点水面，泛起一圈涟漪';
  updateAppMenu();if(save)persist();if(notify)toast(feedMode?'投喂已开启，轻点水面试试':'观鱼模式 · 轻点水面，鱼儿会受惊游开');
}
$('#feed-button').addEventListener('click',()=>setFeedMode(!feedMode));
function updateAppMenu(){
  const feed=$('#settings-feed'),audio=$('#settings-sound');
  if(feed)feed.checked=feedMode;if(audio)audio.checked=sound.active;
}
appMenu?.querySelectorAll('[data-app-action]').forEach(button=>button.addEventListener('click',()=>{
  appMenu.open=false;
  switch(button.dataset.appAction){
    case 'fish':openPanel('fish');break;
    case 'settings':openPanel('settings');break;
  }
}));
document.addEventListener('pointerdown',e=>{
  if(!appMenu?.open||appMenu.contains(e.target))return;
  appMenu.open=false;
  // Dismissing the menu on the water must not also feed or startle the fish.
  if(e.target===canvas){e.preventDefault();e.stopImmediatePropagation();}
},true);
setFeedMode(settings.feedOn,{save:false,notify:false});
function applyWeather(){document.body.classList.remove('sunny','cloudy','rain','snow','night');document.body.classList.add(PondThemes.options(settings).weather);document.body.classList.toggle('night',settings.night);const labels={sunny:'晴日',cloudy:'多云',rain:rainLabel(),snow:snowLabel()};const notes={sunny:'风轻水暖，正宜观鱼',cloudy:'云影悠悠，偷得浮生闲',rain:settings.rainAmount>.67?'骤雨打荷，满池飞珠':'一池细雨，满塘清欢',snow:settings.snowAmount>.67?'大雪纷飞，一池素白':'落雪无声，岁月安然'};$('#weather-symbol').innerHTML=icon(settings.night?'moon':settings.weather==='sunny'?'sun':settings.weather);$('#weather-label').textContent=labels[settings.weather];$('#temperature').textContent=settings.autoWeather&&weatherData?`${Math.round(weatherData.temperature_2m)}°C`:'随心天气';$('#weather-location').textContent=settings.autoWeather&&settings.location?settings.location.name:'池畔时光';$('#weather-note').textContent=settings.night&&settings.weather!=='rain'?`月色如水 · 今夜${PondScene.moonPhase().name}`:notes[settings.weather];sound.configure(PondThemes.options(settings));}
function rainLabel(){return settings.rainAmount<.34?'小雨':settings.rainAmount<.67?'中雨':'大雨';}
function snowLabel(){return settings.snowAmount<.34?'小雪':settings.snowAmount<.67?'中雪':'大雪';}
function clockTick(){const date=new Date();$('#clock').textContent=date.toLocaleTimeString('zh-CN',{hour:'2-digit',minute:'2-digit',hour12:false});$('#clock').dateTime=date.toISOString();$('#calendar').textContent=date.toLocaleDateString('zh-CN',{month:'long',day:'numeric',weekday:'long'});updateMeta();}clockTick();setInterval(clockTick,1000);applyWeather();
const dialog=$('#panel');
const viewportMeta=$('meta[name="viewport"]'),originalViewport=viewportMeta?.content;
const panelZoomLocked=()=>dialog.open&&['fish','settings'].includes(activePanel);
function lockPanelZoom(locked){if(viewportMeta)viewportMeta.content=locked?`${originalViewport},minimum-scale=1,maximum-scale=1,user-scalable=no`:originalViewport;}
// Keep single-finger scrolling; reject only page zoom gestures within these panels.
for(const type of ['gesturestart','gesturechange'])dialog.addEventListener(type,e=>{if(panelZoomLocked())e.preventDefault();},{passive:false});
for(const type of ['touchstart','touchmove'])dialog.addEventListener(type,e=>{if(panelZoomLocked()&&e.touches.length>1)e.preventDefault();},{passive:false});
dialog.addEventListener('wheel',e=>{if(panelZoomLocked()&&(e.ctrlKey||e.metaKey))e.preventDefault();},{passive:false});

document.querySelectorAll('[data-panel]').forEach(b=>b.addEventListener('click',()=>openPanel(b.dataset.panel)));
$('.close-panel').addEventListener('click',()=>dialog.close());
dialog.addEventListener('click',e=>{if(e.target===dialog){const r=dialog.getBoundingClientRect();if(e.clientX<r.left||e.clientX>r.right||e.clientY<r.top||e.clientY>r.bottom)dialog.close();}});
dialog.addEventListener('close',()=>{if(dialog.open)return;lockPanelZoom(false);activePanel='';previewCanvas=null;previewFish=null;citySearchController?.abort();});
function openPanel(type){cancelWaterTap();dialog.classList.toggle('aquarium-panel',['fish','settings'].includes(type));lockPanelZoom(['fish','settings'].includes(type));dialog.classList.toggle('fish-panel',type==='fish');dialog.classList.toggle('settings-panel',type==='settings');if(appMenu)appMenu.open=false;activePanel=type;previewCanvas=null;previewFish=null;const names={fish:['我的鱼群','MEET YOUR LITTLE FRIENDS'],ranking:['锦鲤食量榜','A LITTLE APPETITE, A LOT OF JOY'],weather:['池塘天气','EVERY WEATHER HAS ITS POETRY'],settings:['设置','PREFERENCES']};$('#panel-glyph').innerHTML=icon(type==='fish'?'school':type==='settings'?'settings':'waves');$('#panel-title').textContent=names[type][0];$('#panel-eyebrow').textContent=names[type][1];({fish:renderFish,ranking:renderRanking,weather:renderWeather,settings:renderSettings})[type]();if(!dialog.open)dialog.showModal();}
function thumbnail(f,width=120,height=60){const c=document.createElement('canvas');c.width=width*2;c.height=height*2;c.style.width=`${width}px`;c.style.height=`${height}px`;const context=c.getContext('2d');context.scale(2,2);const s=Math.min(f.size*.95,width*.86/96);PondScene.drawKoi2D(context,{...f,phase:1},fishCanvas(f),sprites,width*.5+12*s,height*.5-1.4*s,-.12,s,.35);return c;}
function schoolRows(){return SPECIES.map(info=>{const group=simulation.fish.filter(f=>speciesInfo(f.species).id===info.id);return {info,count:group.length,size:group.length?Math.round(group.reduce((n,f)=>n+f.size,0)/group.length*100)/100:info.size};});}
function renderFish(){
  const content=$('#panel-content');
  const rows=SPECIES.map(info=>{
    const group=simulation.fish.filter(f=>speciesInfo(f.species).id===info.id),first=group[0];
    const color=validFishColor(first?.color)?first.color:'',base=info.id==='koi'?PALETTES[first?.palette||0].spot:info.base;
    return {info,first,count:group.length,size:group.length?Math.round(group.reduce((n,f)=>n+f.size,0)/group.length*100)/100:info.size,color,base};
  });
  content.innerHTML=`<p class="fish-list-note">新池塘默认前 6 个品种各 1 条；数量设为 0 可移出该品种；全部设为 0 并保存可清空鱼群。</p><form id="school-form"><div class="species-list-head" aria-hidden="true"><span>品种</span><span>数量</span><span>大小</span><span>颜色</span></div><ul class="species-list">${rows.map(({info,count,size,color,base})=>`<li class="species-row" data-species-card="${info.id}"><div class="species-identity"><div class="species-art" data-species-art="${info.id}" aria-hidden="true"></div><span class="species-name">${info.name}</span></div><div class="fish-stepper"><button type="button" data-count-step="-1" aria-label="减少${info.name}">${icon('minus')}</button><input type="number" data-species-count="${info.id}" aria-label="${info.name}数量" min="0" max="${MAX_FISH}" step="1" value="${count}" inputmode="numeric" required/><button type="button" data-count-step="1" aria-label="增加${info.name}">${icon('plus')}</button></div><div class="species-size"><input type="range" data-species-size="${info.id}" aria-label="${info.name}大小" min="0.45" max="1.5" step="0.01" value="${size}"/><output>${Math.round(size*100)}%</output></div><div class="species-color"><input type="color" data-species-color="${info.id}" data-selected-color="${color}" data-base-color="${base}" aria-label="${info.name}颜色" value="${color||base}"/><button type="button" data-reset-color="${info.id}" aria-label="恢复${info.name}原色" title="恢复原色">${icon('reset')}</button></div></li>`).join('')}</ul><div class="school-actions"><span id="school-total" role="status"></span><div class="school-buttons"><button id="school-defaults" type="button" class="secondary">${icon('reset')}<span>恢复默认</span></button><button class="primary" type="submit">${icon('check')}<span>保存</span></button></div></div></form>`;
  const drawPreview=(id)=>{
    const row=rows.find(r=>r.info.id===id),input=content.querySelector(`[data-species-color="${id}"]`);
    const f={...(row.first||createSpeciesFish(id,0,randomSeed(42))),size:.85};
    if(input.dataset.selectedColor)f.color=input.dataset.selectedColor;else delete f.color;
    content.querySelector(`[data-species-art="${id}"]`).replaceChildren(thumbnail(f,80,42));
  };
  for(const {info} of rows)drawPreview(info.id);
  const updateTotal=()=>{
    let total=0,valid=true;
    content.querySelectorAll('[data-species-count]').forEach(input=>{const n=Number(input.value);if(input.value===''||!Number.isInteger(n)||n<0||n>MAX_FISH)valid=false;total+=n;input.closest('.species-row').classList.toggle('not-stocked',n===0);});
    valid=valid&&total>=0&&total<=MAX_FISH;
    $('#school-total').textContent=`共 ${total} / ${MAX_FISH} 条${total>MAX_FISH?' · 请减少数量':total===0?' · 保存后清空鱼群':''}`;
    $('#school-total').classList.toggle('over-capacity',!valid);$('#school-form button[type=submit]').disabled=!valid;
  };
  content.querySelectorAll('[data-species-count]').forEach(input=>input.addEventListener('input',updateTotal));
  content.querySelectorAll('[data-count-step]').forEach(button=>button.addEventListener('click',()=>{const input=button.closest('.fish-stepper').querySelector('input');input.value=clamp((Number(input.value)||0)+Number(button.dataset.countStep),0,MAX_FISH);updateTotal();}));
  content.querySelectorAll('[data-species-size]').forEach(input=>input.addEventListener('input',()=>{input.dataset.resized='true';input.parentElement.querySelector('output').value=`${Math.round(Number(input.value)*100)}%`;}));
  content.querySelectorAll('[data-species-color]').forEach(input=>input.addEventListener('input',()=>{input.dataset.recolored='true';input.dataset.selectedColor=input.value;drawPreview(input.dataset.speciesColor);}));
  const resetColor=(id)=>{const input=content.querySelector(`[data-species-color="${id}"]`);input.value=input.dataset.baseColor;input.dataset.selectedColor='';input.dataset.recolored='true';drawPreview(id);};
  content.querySelectorAll('[data-reset-color]').forEach(button=>button.addEventListener('click',()=>resetColor(button.dataset.resetColor)));
  $('#school-defaults').addEventListener('click',()=>{for(const info of SPECIES){content.querySelector(`[data-species-count="${info.id}"]`).value=info.defaultCount;const size=content.querySelector(`[data-species-size="${info.id}"]`);size.value=info.size;size.dispatchEvent(new Event('input',{bubbles:true}));resetColor(info.id);}updateTotal();});
  $('#school-form').addEventListener('submit',e=>{e.preventDefault();try{
    const plans=SPECIES.map(info=>{const size=content.querySelector(`[data-species-size="${info.id}"]`),color=content.querySelector(`[data-species-color="${info.id}"]`);return {species:info.id,count:Number(content.querySelector(`[data-species-count="${info.id}"]`).value),size:Number(size.value),resize:size.dataset.resized==='true',color:color.dataset.selectedColor||null,recolor:color.dataset.recolored==='true'};});
    const result=configureSchool(simulation.fish,plans);for(const f of result.removed)scene?.wakes.delete(f);
    simulation.fish.splice(0,simulation.fish.length,...result.fish);uploadSprites();persist();updateMeta();renderFish();toast('鱼群设置已保存');
  }catch(error){toast(error.message);}});
  updateTotal();
}
// Advanced fish tools are kept for a future entry point, outside the simplified list.
function renderAdvancedFishTools(){const content=$('#panel-content');content.innerHTML=`<p class="description">保留锦鲤，再添 40 种观赏鱼。数量设为 0 可移出该品种；大小滑杆可统一调整同品种鱼儿。</p><form id="school-form"><div class="species-grid">${schoolRows().map(({info,count,size})=>`<section class="species-card ${count?'stocked':''}" data-species-card="${info.id}"><div class="species-art" data-species-art="${info.id}" aria-hidden="true"></div><div class="species-heading"><strong>${info.name}</strong><span class="species-count-label">${count?'已放入 '+count+' 尾':'未放入'}</span></div><p>${info.note}</p><label class="species-quantity">数量 <span class="fish-stepper"><button type="button" data-count-step="-1" aria-label="减少${info.name}">−</button><input type="number" data-species-count="${info.id}" aria-label="${info.name}数量" min="0" max="${MAX_FISH}" step="1" value="${count}" inputmode="numeric" required/><button type="button" data-count-step="1" aria-label="增加${info.name}">＋</button></span></label><label class="species-size">大小 <input type="range" data-species-size="${info.id}" aria-label="${info.name}大小" min="0.45" max="1.5" step="0.01" value="${size}"/><output>${Math.round(size*100)}%</output></label></section>`).join('')}</div><div class="school-actions"><span id="school-total" role="status"></span><button class="primary" type="submit">应用鱼群配置</button></div><p class="small-note">自选鱼群合计 0–${MAX_FISH} 尾；减少数量会移走该品种多出的鱼。保留下来的鱼会保留名字和投喂记录。大小仅在移动对应滑杆后统一调整；也可在下方逐尾调整。</p></form><details class="fish-customizer"><summary>单独添加与命名</summary><div class="form-row"><label for="fish-species">鱼儿品种</label><select id="fish-species">${SPECIES.map(info=>`<option value="${info.id}">${info.name}</option>`).join('')}</select></div><div class="fish-preview"><canvas id="preview" width="880" height="290" aria-label="鱼儿外观预览"></canvas><span class="preview-label">轻摆尾鳍 · 预览大小</span></div><div class="form-row koi-options"><label>锦鲤花色</label><div class="palette">${PALETTES.map((p,i)=>`<button type="button" class="swatch ${i===0?'selected':''}" style="background:${p.spot}" data-palette="${i}" aria-label="${p.name}" aria-pressed="${i===0}"></button>`).join('')}</div><span id="palette-name" class="small-note">红白</span></div><div class="form-row"><label for="fish-size">鱼儿大小</label><input id="fish-size" type="range" min="0.45" max="1.5" step="0.01" value="0.9"/><output id="fish-size-value">90%</output><button id="new-pattern" type="button" class="edit-fish">换个花纹 ↻</button></div><div class="form-row paint-tools koi-options"><label for="paint-toggle">手绘花纹</label><input id="paint-toggle" type="checkbox" aria-label="手绘花纹"/><span class="small-note">开启后在鱼身涂画</span><input id="paint-color" type="color" value="#bc5036" aria-label="画笔颜色"/><button id="clear-paint" type="button" class="edit-fish">清除</button></div><form id="add-fish-form"><div class="form-row"><label for="fish-quantity">放入数量</label><input id="fish-quantity" type="number" min="1" max="${MAX_FISH}" step="1" value="1" inputmode="numeric" required/></div><div class="form-row"><label for="fish-name">给它起名</label><input id="fish-name" type="text" maxlength="12" placeholder="例如：小满、如意、听雨" autocomplete="off"/></div><div class="form-actions"><span class="small-note">批量加入时，会在名字后追加编号</span><button class="primary" type="submit">放入水景 ＋</button></div></form></details><h3>我的小伙伴 <span id="collection-count" class="small-note"></span></h3><div class="fish-grid" id="fish-grid"></div>`;
  for(const info of SPECIES){const f=createSpeciesFish(info.id,0,randomSeed(42));f.palette=0;f.size=1;const image=thumbnail(f);image.setAttribute('aria-label',info.name);content.querySelector(`[data-species-art="${info.id}"]`).append(image);}
  const updateTotal=()=>{let total=0,valid=true;content.querySelectorAll('[data-species-count]').forEach(input=>{const n=Number(input.value);if(input.value===''||!Number.isInteger(n)||n<0||n>MAX_FISH)valid=false;total+=n;const card=input.closest('.species-card');card.classList.toggle('stocked',n>0);card.querySelector('.species-count-label').textContent=n>0?`已选择 ${n} 尾`:'未放入';});valid=valid&&total>=0&&total<=MAX_FISH;$('#school-total').textContent=`已选择 ${total} / ${MAX_FISH} 尾${total>MAX_FISH?' · 请减少数量':total===0?' · 保存后清空鱼群':''}`;$('#school-total').classList.toggle('over-capacity',!valid);$('#school-form button[type=submit]').disabled=!valid;};
  content.querySelectorAll('[data-species-count]').forEach(input=>input.addEventListener('input',updateTotal));
  content.querySelectorAll('[data-count-step]').forEach(button=>button.addEventListener('click',()=>{const input=button.closest('.fish-stepper').querySelector('input');input.value=clamp((Number(input.value)||0)+Number(button.dataset.countStep),0,MAX_FISH);updateTotal();}));
  content.querySelectorAll('[data-species-size]').forEach(input=>input.addEventListener('input',()=>{input.dataset.resized='true';input.parentElement.querySelector('output').value=`${Math.round(Number(input.value)*100)}%`;}));
  $('#school-form').addEventListener('submit',e=>{e.preventDefault();try{const plans=SPECIES.map(info=>{const size=content.querySelector(`[data-species-size="${info.id}"]`);return {species:info.id,count:Number(content.querySelector(`[data-species-count="${info.id}"]`).value),size:Number(size.value),resize:size.dataset.resized==='true'};});const result=configureSchool(simulation.fish,plans);for(const f of result.removed)scene?.wakes.delete(f);simulation.fish.splice(0,simulation.fish.length,...result.fish);uploadSprites();persist();updateMeta();renderFish();toast('鱼群配置已保存');}catch(error){toast(error.message);}});updateTotal();
  previewFish={...createSpeciesFish('koi',0),palette:0,angle:0,size:.9,marks:[]};previewCanvas=$('#preview');previewKey='';
  $('#fish-species').addEventListener('change',e=>{previewFish={...createSpeciesFish(e.target.value,0),palette:0,angle:0,marks:[]};$('#fish-size').value=previewFish.size;$('#fish-size-value').value=`${Math.round(previewFish.size*100)}%`;$('#paint-toggle').checked=false;previewCanvas.style.cursor='default';content.querySelectorAll('.koi-options').forEach(el=>el.hidden=e.target.value!=='koi');content.querySelectorAll('[data-palette]').forEach(b=>{b.classList.toggle('selected',b.dataset.palette==='0');b.setAttribute('aria-pressed',b.dataset.palette==='0');});$('#palette-name').textContent=PALETTES[0].name;});
  content.querySelectorAll('[data-palette]').forEach(b=>b.addEventListener('click',()=>{previewFish.palette=Number(b.dataset.palette);content.querySelectorAll('[data-palette]').forEach(s=>{s.classList.toggle('selected',s===b);s.setAttribute('aria-pressed',s===b);});$('#palette-name').textContent=PALETTES[previewFish.palette].name;}));
  let painting=false;
  $('#paint-toggle').addEventListener('change',e=>{previewFish.painting=e.target.checked;previewCanvas.style.cursor=previewFish.painting?'crosshair':'default';});
  $('#clear-paint').addEventListener('click',()=>{previewFish.marks=[];});
  function brush(e){if(!previewFish?.painting||!painting)return;const box=previewCanvas.getBoundingClientRect(),scale=previewFish.size*PREVIEW_K;const x=((e.clientX-box.left)*previewCanvas.width/box.width-previewCanvas.width*.53)/scale,y=((e.clientY-box.top)*previewCanvas.height/box.height-previewCanvas.height*.5)/scale;if(x < -32 || x > 32 || Math.abs(y)>12)return;const mark={x,y,r:3,color:$('#paint-color').value};if(previewFish.marks.length<400)previewFish.marks.push(mark);}
  previewCanvas.addEventListener('pointerdown',e=>{painting=true;previewCanvas.setPointerCapture(e.pointerId);brush(e);});previewCanvas.addEventListener('pointermove',brush);previewCanvas.addEventListener('pointerup',()=>painting=false);previewCanvas.addEventListener('pointercancel',()=>painting=false);
  $('#fish-size').addEventListener('input',e=>{previewFish.size=Number(e.target.value);$('#fish-size-value').value=`${Math.round(previewFish.size*100)}%`;});$('#new-pattern').addEventListener('click',()=>previewFish.seed=Math.floor(Math.random()*100000));
  $('#add-fish-form').addEventListener('submit',e=>{e.preventDefault();const count=Number($('#fish-quantity').value);if(!Number.isInteger(count)||count<1||count>MAX_FISH)return toast(`请输入 1–${MAX_FISH} 的整数数量`);if(simulation.fish.length+count>MAX_FISH)return toast(`还可放入 ${MAX_FISH-simulation.fish.length} 尾鱼，请减少数量`);const addedSpecies=speciesInfo(previewFish.species).name,name=$('#fish-name').value.trim(),existing=simulation.fish.filter(f=>speciesInfo(f.species).id===previewFish.species).length;for(let i=0;i<count;i++){const f={...createSpeciesFish(previewFish.species,existing+i),palette:previewFish.palette,size:previewFish.size,seed:i===0?previewFish.seed:Math.floor(Math.random()*100000),marks:previewFish.marks.map(m=>({...m}))};if(name)f.name=(count===1?name:`${name.slice(0,9)}${i+1}`).slice(0,12);simulation.fish.push(f);}uploadSprites();updateMeta();persist();renderFish();toast(`${count} 尾${addedSpecies}已游入水景`);});renderCollection();}
function renderCollection(){$('#collection-count').textContent=`/ ${simulation.fish.length} 尾`;const grid=$('#fish-grid');grid.replaceChildren();for(const f of simulation.fish){const tile=document.createElement('div');tile.className='fish-tile';const thumb=document.createElement('div');thumb.className='fish-thumb';thumb.append(thumbnail(f));const foot=document.createElement('div');foot.className='fish-tile-foot';const name=document.createElement('span');name.textContent=f.name;const edit=document.createElement('button');edit.className='edit-fish';edit.textContent='改名';edit.setAttribute('aria-label',`给${f.name}改名`);edit.addEventListener('click',()=>{const input=document.createElement('input');input.type='text';input.value=f.name;input.maxLength=12;input.setAttribute('aria-label','鱼儿新名字');input.style.cssText='padding:5px;min-width:0;font-size:10px';name.replaceWith(input);edit.textContent='保存';edit.setAttribute('aria-label',`保存${f.name}的新名字`);let done=false;const commit=()=>{if(done)return;done=true;f.name=input.value.trim().slice(0,12)||f.name;persist();renderCollection();toast('名字已保存');};edit.onclick=commit;input.addEventListener('keydown',e=>{if(e.key==='Enter'){e.preventDefault();commit();}if(e.key==='Escape'){e.stopPropagation();renderCollection();}});input.focus();input.select();},{once:true});const release=document.createElement('button');release.className='edit-fish release-fish';release.textContent='放生';release.setAttribute('aria-label',`放生${f.name}`);let armed=0;release.addEventListener('click',()=>{if(!armed){release.textContent='确认放生';release.classList.add('armed');armed=setTimeout(()=>{armed=0;release.textContent='放生';release.classList.remove('armed');},3000);return;}clearTimeout(armed);releaseFish(f);});const actions=document.createElement('span');actions.className='fish-actions';actions.append(edit,release);foot.append(name,actions);const sizeRow=document.createElement('label');sizeRow.className='individual-size';const caption=document.createElement('span');caption.textContent=speciesInfo(f.species).name;const size=document.createElement('input');size.type='range';size.min='.45';size.max='1.5';size.step='.01';size.value=f.size;size.dataset.fishSize=f.id;size.setAttribute('aria-label',`${f.name}的大小`);const value=document.createElement('output');value.value=`${Math.round(f.size*100)}%`;size.addEventListener('input',()=>{f.size=Number(size.value);value.value=`${Math.round(f.size*100)}%`;scheduleSave();});size.addEventListener('change',()=>persist());sizeRow.append(caption,size,value);tile.append(thumb,foot,sizeRow);grid.append(tile);}}
// Letting a koi go: it slips away with a ripple; later fish move up one atlas cell, so their sprites are re-uploaded.
function releaseFish(f){const i=simulation.fish.indexOf(f);if(i<0)return;if(scene){scene.drop(f.x*width,f.y*height,12*scene.scale,.8);scene.wakes.delete(f);}simulation.fish.splice(i,1);simulation.fish.forEach((g,j)=>{if(j>=i)g.spriteReady=false;});uploadSprites();updateMeta();persist();renderFish();toast(`「${f.name}」已放生，愿它自在悠游`);}
function renderRanking(){const total=simulation.fish.reduce((n,f)=>n+f.eaten,0);$('#panel-content').innerHTML=`<p class="description">每一粒鱼食都有归属，每一尾鱼儿都值得偏爱。<br>小伙伴们一共吃掉了 <strong>${total}</strong> 粒鱼食 · 数据保存在此设备</p><div class="ranking-list" id="ranking-list"></div><div class="dialog-footer">按累计进食数量排序。去水面投喂，再回来看看谁是小吃货。</div>`;[...simulation.fish].sort((a,b)=>b.eaten-a.eaten).forEach((f,i)=>{const row=document.createElement('div');row.className='rank-row';row.innerHTML=`<span class="rank-number">${String(i+1).padStart(2,'0')}</span><div class="rank-thumbnail"></div><div class="rank-info"><span></span><small>${PALETTES[f.palette].name}</small></div><div class="rank-score">${f.eaten}<small>粒</small></div>`;row.querySelector('.rank-info span').textContent=f.name;row.querySelector('.rank-thumbnail').append(thumbnail(f,72,43));$('#ranking-list').append(row);});}
function renderWeather(){$('#panel-content').innerHTML=`<p class="description">晴日看波光，雨天听水声。让池塘拥有此刻的心情。</p><div class="weather-options">${[['sunny','晴日','sun'],['cloudy','多云','cloudy'],['rain','下雨','rain'],['snow','落雪','snow']].map(([v,n,i])=>`<button class="weather-option ${settings.weather===v?'selected':''}" data-weather="${v}" aria-pressed="${settings.weather===v}">${icon(i)}<span>${n}</span></button>`).join('')}</div><div class="setting-row"><div>雨量<small id="rain-note">${rainLabel()} · 下雨时生效，跟随城市天气时自动调整</small></div><input id="rain-amount" type="range" aria-label="雨量" min="0" max="1" step="0.05" value="${settings.rainAmount}"/></div><div class="setting-row"><div>雪量<small id="snow-note">${snowLabel()} · 落雪时生效，荷叶上会渐渐积雪</small></div><input id="snow-amount" type="range" aria-label="雪量" min="0" max="1" step="0.05" value="${settings.snowAmount}"/></div><div class="setting-row"><div>月下观鱼<small>夜色里，池中倒映今夜的月亮</small></div><input id="night" type="checkbox" aria-label="月下观鱼" ${settings.night?'checked':''}/></div><div class="setting-row"><div>跟随城市天气<small>每 15 分钟同步晴、雨、雪</small></div><input id="auto-weather" type="checkbox" aria-label="跟随城市天气" ${settings.autoWeather?'checked':''}/></div><h3>城市天气</h3><form id="city-form" class="form-row"><input id="city-input" aria-label="城市名称" type="text" maxlength="80" placeholder="输入城市，如北京、杭州、Shanghai" required/><button class="secondary" type="submit">查询</button></form><div id="city-results" class="city-results" aria-live="polite"></div><div class="weather-info" id="weather-info"></div><p class="dialog-footer">城市查询仅发送城市名称，天气查询使用所选城市坐标。<br>天气数据由 <a href="https://open-meteo.com/" target="_blank" rel="noopener">Open-Meteo</a> 提供，无需 API 密钥。</p>`;
  updateWeatherInfo();document.querySelectorAll('[data-weather]').forEach(b=>b.addEventListener('click',()=>{settings.weather=b.dataset.weather;settings.autoWeather=false;weatherRequest++;persist();applyWeather();renderWeather();}));$('#night').addEventListener('change',e=>{settings.night=e.target.checked;applyWeather();persist();});$('#rain-amount').addEventListener('input',e=>{settings.rainAmount=Number(e.target.value);$('#rain-note').firstChild.textContent=`${rainLabel()} · 下雨时生效，跟随城市天气时自动调整`;applyWeather();scheduleSave();});$('#snow-amount').addEventListener('input',e=>{settings.snowAmount=Number(e.target.value);$('#snow-note').firstChild.textContent=`${snowLabel()} · 落雪时生效，荷叶上会渐渐积雪`;applyWeather();scheduleSave();});$('#auto-weather').addEventListener('change',e=>{if(e.target.checked&&!settings.location){e.target.checked=false;toast('先查询并选择一个城市');$('#city-input').focus();return;}settings.autoWeather=e.target.checked;if(!settings.autoWeather)weatherRequest++;persist();applyWeather();if(settings.autoWeather)fetchWeather();updateWeatherInfo();});$('#city-form').addEventListener('submit',searchCity);}
function updateWeatherInfo(){const box=$('#weather-info');if(!box)return;if(settings.location&&weatherData){box.textContent=`${settings.location.name} · ${Math.round(weatherData.temperature_2m)}°C · 风速 ${weatherData.wind_speed_10m} km/h · ${settings.autoWeather?'正在联动池塘':'未开启天气联动'}`;}else if(settings.location){box.textContent=`已选择 ${settings.location.name} · ${settings.autoWeather?'正在获取实时天气…':'天气联动未开启'}`;}else box.textContent='当前为手动天气。查询城市后，选择搜索结果即可开启实时联动。';}
async function searchCity(e){e.preventDefault();const query=$('#city-input').value.trim();if(!query)return;const results=$('#city-results'),button=$('#city-form button');citySearchController?.abort();const controller=new AbortController();citySearchController=controller;const timeout=setTimeout(()=>controller.abort(),12000);button.disabled=true;button.textContent='查询中';results.textContent='正在寻找城市…';try{const response=await fetch(`https://geocoding-api.open-meteo.com/v1/search?name=${encodeURIComponent(query)}&count=5&language=zh&format=json`,{signal:controller.signal});if(!response.ok)throw Error('network');const data=await response.json();if(!results.isConnected)return;results.replaceChildren();if(!data.results?.length){results.textContent='没有找到这个城市，试试城市拼音或英文名称。';return;}for(const place of data.results){const b=document.createElement('button');b.className='city-result';b.textContent=`${place.name} · ${place.admin1||''} ${place.country||''}`;b.addEventListener('click',()=>{settings.location={name:place.name,latitude:place.latitude,longitude:place.longitude};settings.autoWeather=true;weatherData=null;persist();applyWeather();renderWeather();fetchWeather();});results.append(b);}}catch{if(results.isConnected)results.textContent='城市查询失败，请检查网络后重试。仍可使用上方的手动天气。';}finally{clearTimeout(timeout);if(button.isConnected){button.disabled=false;button.textContent='查询';}}}
async function fetchWeather(){if(!settings.autoWeather||!settings.location)return;const request=++weatherRequest,location={...settings.location};try{const response=await fetch(`https://api.open-meteo.com/v1/forecast?latitude=${location.latitude}&longitude=${location.longitude}&current=temperature_2m,weather_code,wind_speed_10m,precipitation,snowfall&timezone=auto`,{signal:AbortSignal.timeout(12000)});if(!response.ok)throw Error('network');const data=await response.json();if(request!==weatherRequest||!settings.autoWeather)return;if(!Number.isFinite(data.current?.temperature_2m)||!Number.isFinite(data.current?.weather_code))throw Error('data');weatherData=data.current;settings.weather=weatherFromCode(weatherData.weather_code);if(settings.weather==='rain'&&Number.isFinite(weatherData.precipitation))settings.rainAmount=clamp(.15+weatherData.precipitation/8,.15,1);if(settings.weather==='snow'&&Number.isFinite(weatherData.snowfall))settings.snowAmount=clamp(.2+weatherData.snowfall/1.5,.2,1);applyWeather();persist();if(activePanel==='weather')renderWeather();}catch{if(request!==weatherRequest)return;$('#weather-note').textContent='天气同步失败 · 保留当前天气';if(activePanel==='weather'&&$('#weather-info'))$('#weather-info').textContent='天气服务暂时无法连接，已保留当前池塘天气，可稍后重试。';toast('实时天气暂不可用，已保留当前天气');}}
setInterval(fetchWeather,15*60*1000);if(settings.autoWeather)fetchWeather();
function settingsLabel(name,detail,glyph,forID=''){const tag=forID?'label':'div';return `<${tag} class="setting-label" ${forID?`for="${forID}"`:''}><span class="setting-glyph" aria-hidden="true">${icon(glyph)}</span><span>${name}<small>${detail}</small></span></${tag}>`;}
function renderBackgroundPicker(){
  const selectedCategory=PondThemes.get(activeBackground).category;
  return `<h3 class="settings-section-title">${icon('waves')}<span>水景背景</span></h3><div class="background-series" role="tablist" aria-label="水景系列">${PondThemes.CATEGORIES.map(c=>`<button type="button" id="background-tab-${c.id}" role="tab" data-background-category="${c.id}" aria-controls="background-panel-${c.id}" aria-selected="${c.id===selectedCategory}" tabindex="${c.id===selectedCategory?0:-1}">${c.name}<small>${PondThemes.THEMES.filter(t=>t.category===c.id).length}</small></button>`).join('')}</div>${PondThemes.CATEGORIES.map(c=>`<div id="background-panel-${c.id}" role="tabpanel" aria-labelledby="background-tab-${c.id}" ${c.id===selectedCategory?'':'hidden'}><div class="background-grid" tabindex="0" role="radiogroup" aria-label="选择${c.name}背景">${PondThemes.THEMES.filter(t=>t.category===c.id).map(theme=>`<button type="button" class="background-tile" role="radio" aria-checked="${theme.id===activeBackground}" data-background="${theme.id}" aria-label="${theme.name}：${theme.note}"><img src="${theme.thumbnail}" alt="" loading="lazy"/><span class="background-check">${icon('check')}</span><span class="background-caption"><strong>${theme.name}</strong><small class="background-status">${theme.id===activeBackground?'已选择':''}</small></span><span class="background-note">${theme.note}</span></button>`).join('')}</div></div>`).join('')}`;
}
function bindBackgroundPicker(){
  const tabs=[...document.querySelectorAll('[data-background-category]')];
  const centerSelected=()=>requestAnimationFrame(()=>{
    const rail=document.querySelector('[role="tabpanel"]:not([hidden]) .background-grid');
    if(!rail?.isConnected)return;
    const selected=rail.querySelector('[aria-checked=true]');
    if(selected)rail.scrollLeft=Math.max(0,selected.offsetLeft-(rail.clientWidth-selected.clientWidth)/2);
  });
  const activate=tab=>{
    for(const item of tabs){const selected=item===tab;item.setAttribute('aria-selected',selected);item.tabIndex=selected?0:-1;document.getElementById(item.getAttribute('aria-controls')).hidden=!selected;}
    centerSelected();
  };
  tabs.forEach((tab,i)=>{
    tab.addEventListener('click',()=>activate(tab));
    tab.addEventListener('keydown',e=>{
      const index=e.key==='Home'?0:e.key==='End'?tabs.length-1:e.key==='ArrowRight'?(i+1)%tabs.length:e.key==='ArrowLeft'?(i+tabs.length-1)%tabs.length:-1;
      if(index<0)return;e.preventDefault();activate(tabs[index]);tabs[index].focus();
    });
  });
  document.querySelectorAll('.background-tile[data-background]').forEach(b=>b.addEventListener('click',()=>selectBackground(b.dataset.background)));
  centerSelected();
}
function renderSettings(){$('#panel-content').innerHTML=`<div class="settings-toggles"><div class="setting-row">${settingsLabel('投喂','开启后轻点水面投喂，关闭后轻点水面逗鱼','feeding','settings-feed')}<input id="settings-feed" role="switch" type="checkbox" aria-label="投喂" ${feedMode?'checked':''}/></div><div class="setting-row">${settingsLabel('双击鱼跃','开启后双击水面，附近的鱼跃起并落水','fish','settings-jump')}<input id="settings-jump" role="switch" type="checkbox" aria-label="双击鱼跃" ${settings.jumpOn?'checked':''}/></div><div class="setting-row">${settingsLabel('声音','控制水声、环境音、音乐和互动音效','audio','settings-sound')}<input id="settings-sound" role="switch" type="checkbox" aria-label="声音" ${sound.active?'checked':''}/></div></div>${renderBackgroundPicker()}<div class="setting-row">${settingsLabel('游动速度','慢一点，也是一种生活','speed')}<input id="swim-speed" type="range" aria-label="游动速度" min="0.3" max="2" step="0.1" value="${settings.speed}"/></div><div class="setting-row">${settingsLabel('画面品质','节能模式限制至 30 帧','display')}<select id="quality" aria-label="画面品质"><option value="high" ${settings.quality==='high'?'selected':''}>细腻 · 60 帧</option><option value="eco" ${settings.quality==='eco'?'selected':''}>节能 · 30 帧</option></select></div><h3 class="settings-section-title">${icon('audio')}<span>声音调节</span></h3><div class="setting-row">${settingsLabel('总音量','上方声音开关可控制全部声音','audio')}<input id="volume" type="range" aria-label="总音量" min="0" max="1" step="0.05" value="${settings.volume}"/></div><div class="setting-row">${settingsLabel('水声','池畔流水，独立于天气','waves')}<div class="sound-ctl"><input data-vol="waterVol" type="range" aria-label="水声音量" min="0" max="1" step="0.05" value="${settings.waterVol}"/><select id="water-type" aria-label="水声">${PondAudio.WATER_PRESETS.map(({id,name})=>`<option value="${id}" ${settings.waterType===id?'selected':''}>${name}</option>`).join('')}</select></div></div><div class="setting-row">${settingsLabel('禅意音乐','稀疏几声，不扰清静','music')}<div class="sound-ctl"><input data-vol="musicVol" type="range" aria-label="禅意音乐音量" min="0" max="1" step="0.05" value="${settings.musicVol}"/><select id="music" aria-label="禅意音乐">${PondAudio.MUSIC_PRESETS.map(({id,name})=>`<option value="${id}" ${settings.music===id?'selected':''}>${name}</option>`).join('')}</select></div></div><div class="setting-row">${settingsLabel('互动水声','投喂、吞食与轻点水面的声音','drop')}<input data-sound="sfx" role="switch" type="checkbox" aria-label="互动水声" ${settings.sfx?'checked':''}/></div>${window.PondHost?`<div class="setting-row"><div>手机动态壁纸<small id="wallpaper-note">${PondHost.isWallpaperActive()?'池塘已在桌面上 · 轻点桌面空白处投喂':'把池塘设为手机桌面背景'}${PondHost.wallpaperStatus?.()?`<br>壁纸状态：${PondHost.wallpaperStatus().replace(/[<>&]/g,'')}`:''}</small></div><button id="set-wallpaper" class="secondary">设为壁纸</button></div>`:''}`;$('#settings-feed').addEventListener('change',e=>setFeedMode(e.target.checked));$('#settings-jump').addEventListener('change',e=>{cancelWaterTap();settings.jumpOn=e.target.checked;persist();});$('#settings-sound').addEventListener('change',async e=>{const input=e.currentTarget;input.disabled=true;try{await toggleSound();}finally{input.disabled=false;updateAppMenu();}});bindBackgroundPicker();$('#set-wallpaper')?.addEventListener('click',()=>PondHost.setWallpaper());$('#swim-speed').addEventListener('input',e=>{settings.speed=Number(e.target.value);scheduleSave();});document.querySelectorAll('[data-setting]').forEach(input=>input.addEventListener('change',()=>{settings[input.dataset.setting]=input.checked;persist();}));$('#quality').addEventListener('change',e=>{settings.quality=e.target.value;resize();persist();});const hint=()=>{if(!sound.active)toast('先开启上方声音开关即可试听');};$('#water-type').addEventListener('change',e=>{settings.water=true;settings.waterType=e.target.value;sound.configure(PondThemes.options(settings));persist();hint();});$('#music').addEventListener('change',e=>{settings.music=e.target.value;sound.configure(PondThemes.options(settings));persist();hint();});document.querySelectorAll('[data-sound]').forEach(input=>input.addEventListener('change',()=>{settings[input.dataset.sound]=input.checked;sound.configure(PondThemes.options(settings));persist();hint();}));document.querySelectorAll('[data-vol]').forEach(input=>input.addEventListener('input',()=>{settings[input.dataset.vol]=Number(input.value);sound.configure(PondThemes.options(settings));scheduleSave();}));$('#volume').addEventListener('input',e=>{settings.volume=Number(e.target.value);sound.configure(PondThemes.options(settings));scheduleSave();});}
function setZen(value){zen=value;document.body.classList.toggle('zen',zen);document.querySelectorAll('.ui').forEach(el=>el.inert=zen);$('#exit-zen').hidden=!zen;$('#zen-button').setAttribute('aria-label',zen?'退出沉浸模式':'进入沉浸模式');updateAppMenu();try{window.webkit?.messageHandlers?.pondUI?.postMessage({fullscreen:zen});}catch{}}
$('#zen-button').addEventListener('click',()=>setZen(true));$('#exit-zen').addEventListener('click',()=>{setZen(false);if(document.fullscreenElement)document.exitFullscreen().catch(()=>{});});
document.addEventListener('keydown',e=>{if(panelZoomLocked()&&(e.ctrlKey||e.metaKey)&&['+','=','-','0'].includes(e.key)){e.preventDefault();return;}if(e.key==='Escape'&&appMenu?.open){appMenu.open=false;appMenu.querySelector('summary').focus();e.preventDefault();return;}if(['INPUT','SELECT','TEXTAREA'].includes(e.target.tagName))return;if(e.key==='Escape'&&!dialog.open)setZen(false);if(e.key.toLowerCase()==='h'&&!dialog.open)setZen(!zen);});
document.addEventListener('fullscreenchange',()=>{if(!document.fullscreenElement)setZen(false);});
function updateSoundButton(on){$('#sound-button').innerHTML=icon(on?'sound':'sound-off');$('#sound-button').setAttribute('aria-pressed',on);$('#sound-button').setAttribute('aria-label',on?'关闭声音':'开启声音');updateAppMenu();}
let soundSyncing=false;
// Follow the saved sound setting. The desktop wallpaper's pages carry no controls of their own (the bottom bar is
// hidden in wallpaper mode and taps on the desktop become food), so this is the only way they can ever play sound.
async function syncSound(){if(soundSyncing)return sound.active;soundSyncing=true;try{const on=await sound.setActive(settings.soundOn);updateSoundButton(on);return on;}catch{return false;}finally{soundSyncing=false;}}
async function toggleSound(){try{settings.soundOn=!sound.active;const on=await sound.setActive(settings.soundOn);updateSoundButton(on);toast(on?'声音已开启，可在设置里分别调节水声、环境音与音乐':'声音已关闭');persist();}catch{toast('当前浏览器无法播放声音');}}
$('#sound-button').addEventListener('click',toggleSound);
if(settings.soundOn)syncSound();
document.addEventListener('visibilitychange',()=>{last=0;if(sound.context&&sound.active){if(document.hidden)sound.context.suspend();else sound.context.resume();}if(document.hidden){cancelWaterTap();persist();}});
addEventListener('pagehide',persist);
function setPausedState(value){paused=!!value;last=0;if(sound.context&&sound.active){if(paused)sound.context.suspend();else sound.context.resume();}}
// For a host app (the macOS menu-bar item, the Windows tray): switch weather, night or sound, pause the pond, read the current state.
window.pondControl={
  set(o={}){if(['sunny','cloudy','rain','snow'].includes(o.weather)){settings.weather=o.weather;settings.autoWeather=false;weatherRequest++;}if(typeof o.night==='boolean')settings.night=o.night;if(typeof o.soundOn==='boolean'){settings.soundOn=o.soundOn;syncSound();}applyWeather();persist();if(activePanel==='weather')renderWeather();return this.state();},
  pause(value){setPausedState(value);return this.state();},
  state(){return{weather:settings.weather,night:settings.night,autoWeather:settings.autoWeather,soundOn:sound.active,paused};}
};
// A tap on the live wallpaper (CSS px): food while there is room for more, otherwise just a ripple that stirs the koi.
window.pondTap=(x,y)=>handleWaterTap(x,y,wallpaperSingleTap);
// macOS observes desktop clicks without intercepting Finder. Honor the same feed/jump settings as the app.
window.pondDesktopTap=(x,y)=>{if(!paused&&!document.hidden)handleWaterTap(x,y);};
function wallpaperSingleTap(x,y){if(!scene)return;if(simulation.food.length<=160){feedMode=true;feedAt(x,y);}else{scene.startle(x,y);scene.drop(x,y,9*scene.scale,.9);simulation.scare(x,y,170*scene.scale);}}
// Wallpaper Engine web wallpaper lifecycle and editable properties.
window.wallpaperPropertyListener={applyGeneralProperties(properties){if(properties.fps)hostFps=clamp(Number(properties.fps)||60,1,144);},applyUserProperties(properties){if(properties.weather&&['sunny','cloudy','rain','snow'].includes(properties.weather.value)){settings.weather=properties.weather.value;settings.autoWeather=false;weatherRequest++;}if(properties.speed)settings.speed=clamp(Number(properties.speed.value)||1,.3,2);if(properties.showui)setZen(!properties.showui.value);for(const [p,k] of [['water','water'],['weathersound','weatherSound']])if(properties[p])settings[k]=!!properties[p].value;if(properties.rainamount)settings.rainAmount=clamp(Number(properties.rainamount.value)||0,0,1);if(properties.snowamount)settings.snowAmount=clamp(Number(properties.snowamount.value)||0,0,1);if(properties.watertype&&PondAudio.WATERS.includes(properties.watertype.value))settings.waterType=properties.watertype.value;if(properties.music&&PondAudio.MUSIC.includes(properties.music.value))settings.music=properties.music.value;if(properties.volume)settings.volume=clamp(Number(properties.volume.value)||0,0,1);applyWeather();if(properties.sound&&!!properties.sound.value!==sound.active)toggleSound();},setPaused:setPausedState};
