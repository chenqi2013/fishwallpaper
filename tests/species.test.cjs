const test=require('node:test');
const assert=require('node:assert/strict');
const fs=require('node:fs');
const vm=require('node:vm');
const core=require('../core.js');
const {SPECIES,MAX_FISH,speciesInfo,createSpeciesFish,createFish,configureSchool,randomSeed,sanitizeSave,PondSimulation,fishPose}=core;
const plans=(counts={},sizes={})=>SPECIES.map(s=>({species:s.id,count:counts[s.id]||0,size:sizes[s.id]||s.size}));
test('新增20种拥有独立轮廓，透明玻璃猫与实色鳞片鱼可区分，均支持顺航向鱼跃',()=>{
  const added=SPECIES.slice(21);assert.equal(added.length,20);
  const ctx={window:{PondCore:core},ImageData:class{constructor(w,h){this.width=w;this.height=h;this.data=new Uint8ClampedArray(w*h*4);}}};
  vm.runInNewContext(fs.readFileSync(require.resolve('../art.js'),'utf8'),ctx);const art=ctx.window.PondArt;
  const outlines=new Set();
  for(const info of added){
    outlines.add(JSON.stringify(Array.from({length:84},(_,i)=>Math.round(art.halfWidth(34-i,1,info.id)*100))));
    const f=createSpeciesFish(info.id,0,randomSeed(9));f.angle=.5;f.x=f.y=.5;
    const sim=new PondSimulation([f],1200,700,randomSeed(9));assert.ok(sim.jumpAt(100,100));
    for(let n=0;n<150;n++){sim.step(1/60);if(f.jump)assert.equal(core.leapPose(f,1200,700).angle,.5);}
    assert.equal(f.jump,null);assert.equal(f.species,info.id);
  }
  assert.equal(outlines.size,20);
  const glass=art.fishLayers(0,42,3,'glasscat').albedo.data;
  const partial=Array.from(glass).filter((a,i)=>i%4===3&&a>20&&a<100).length;
  assert.ok(partial>300,'玻璃猫要有可见的半透明鱼体');
});
test('保留锦鲤并提供四十种不同观赏鱼，批量创建的身份唯一',()=>{
  assert.equal(SPECIES.length,41);assert.equal(new Set(SPECIES.map(s=>s.id)).size,41);
  const fish=Array.from({length:60},(_,i)=>createSpeciesFish(SPECIES[i%SPECIES.length].id,i%3,()=>.5));
  assert.equal(new Set(fish.map(f=>f.id)).size,60);
  for(const f of fish){assert.equal(core.fishPalette(f).name,f.species==='koi'?core.PALETTES[f.palette].name:speciesInfo(f.species).name);}
});
test('品种数量配置保留既有鱼身份、命名、花纹和吃食记录，可移出全部锦鲤',()=>{
  const first={...createFish(0,()=>.5),name:'如意',eaten:37,marks:[{x:1,y:1,r:3,color:'#ff0000'}]};
  const second=createFish(1,()=>.5),fish=[first,second];
  const result=configureSchool(fish,plans({koi:1,guppy:4,clownfish:2}));
  assert.equal(result.fish.length,7);assert.equal(result.fish[0],first);assert.equal(first.eaten,37);assert.equal(first.name,'如意');assert.equal(first.marks.length,1);
  assert.deepEqual(result.removed,[second]);assert.equal(result.added.length,6);
  const next=configureSchool(result.fish,plans({guppy:3}));assert.equal(next.fish.length,3);assert.ok(next.fish.every(f=>f.species==='guppy'));
});
test('数量越界、非整数或重复品种的整组配置被拒绝且不修改鱼群',()=>{
  const fish=[createSpeciesFish('koi',0)],before=JSON.stringify(fish);
  const bad=[plans({koi:MAX_FISH+1}),plans({koi:MAX_FISH,betta:1}),plans({koi:1.5}),plans({koi:-2}),plans({koi:1},{koi:Infinity}),plans({koi:1},{koi:6})];
  const duplicate=plans({koi:1});duplicate[10]={...duplicate[0]};bad.push(duplicate);
  for(const p of bad){assert.throws(()=>configureSchool(fish,p));assert.equal(JSON.stringify(fish),before);}
  assert.equal(configureSchool(fish,plans({neon:MAX_FISH})).fish.length,MAX_FISH);
});
test('只调整数量时保留每尾原来的大小，触碰同品种大小滑杆时再统一调整',()=>{
  const fish=[{...createFish(0),size:.57},{...createFish(1),size:1.3}];
  const p=plans({koi:3});p[0].resize=false;
  const next=configureSchool(fish,p).fish;assert.deepEqual(next.map(f=>f.size),[.57,1.3,.9]);
  p[0].resize=true;p[0].size=1.2;configureSchool(next,p);assert.ok(next.every(f=>f.size===1.2));
});
test('清空所有品种后可保存、重开和重新添加鱼，不会恢复默认鱼群',()=>{
  const fish=core.createDefaultSchool(),empty=configureSchool(fish,plans({}));
  assert.deepEqual(empty.fish,[]);assert.deepEqual(empty.removed,fish);assert.equal(empty.added.length,0);
  const saved=sanitizeSave(JSON.parse(JSON.stringify({fish:empty.fish,settings:{background:'pearl',silverCarp:true}})));
  assert.deepEqual(saved.fish,[]);assert.equal(saved.settings.background,'pearl');
  const sim=new PondSimulation(saved.fish,1200,700,randomSeed(42));
  for(let i=0;i<60;i++)sim.step(1/60);
  assert.deepEqual(sim.allFish,[]);
  const added=configureSchool(sim.fish,plans({guppy:2}));
  assert.equal(added.fish.length,2);assert.ok(added.fish.every(f=>f.species==='guppy'));
});
test('旧版青鲢开关不再创建鱼群页面之外的鱼，空存档启动也是零条',()=>{
  const source=fs.readFileSync(require.resolve('../app.js'),'utf8');
  const config=source.slice(source.indexOf('const defaults='),source.indexOf('if(saved)readSettings(saved.settings);'));
  const context={PondThemes:require('../themes.js'),PondAudio:{MUSIC:[],WATERS:[]},clamp:core.clamp};
  assert.equal(vm.runInNewContext(config+';readSettings({silverCarp:true});settings.silverCarp',context),false);
  const constructor=source.match(/const simulation=new PondSimulation\([^\n]+/)[0];
  for(const fish of [[],[createSpeciesFish('guppy',0)]]){
    const count=vm.runInNewContext(constructor+';simulation.allFish.length',{PondSimulation,fish,innerWidth:1200,innerHeight:700,Math,settings:{silverCarp:true}});
    assert.equal(count,fish.length);
  }
});
test('所有品种、大小、名称和记录往返存档；旧锦鲤及未知品种安全回退',()=>{
  const fish=SPECIES.map((s,i)=>({...createSpeciesFish(s.id,i),size:i%2?.45:1.5,eaten:i*3}));
  const saved=sanitizeSave(JSON.parse(JSON.stringify({fish,settings:{background:'coral'}})));
  assert.deepEqual(saved.fish.map(f=>[f.species,f.size,f.name,f.eaten]),fish.map(f=>[f.species,f.size,f.name,f.eaten]));
  assert.equal(sanitizeSave({fish:[{name:'旧鱼'},{name:'未知鱼',species:'bad'}]}).fish[0].species,'koi');
  assert.equal(sanitizeSave({fish:[{name:'未知鱼',species:'bad'}]}).fish[0].species,'koi');
});
test('41种鱼同时游动、追食、受惊及实时缩放时保持稳定',()=>{
  const random=randomSeed(47),fish=SPECIES.flatMap(s=>Array.from({length:3},(_,i)=>createSpeciesFish(s.id,i,random)));
  const sim=new PondSimulation(fish,1200,700,random);
  for(let i=0;i<1800;i++){
    if(i%300===0){sim.feed(300+random()*600,200+random()*300,9);fish[i%fish.length].size=i%600?1.5:.45;}
    if(i===900)sim.scare(600,350,800);
    sim.step(1/60);
    if(i%120===0)for(const f of fish){assert.ok(fishPose(f,f.size).every(Number.isFinite));assert.ok(f.x>=.03&&f.x<=.97&&f.y>=.035&&f.y<=.965);}
  }
  assert.ok(sim.totalEaten>0);
  for(const s of SPECIES){const f=createSpeciesFish(s.id,0,random);const alone=new PondSimulation([f],1000,700,random);alone.feed(500,350,5);for(let i=0;i<1440;i++)alone.step(1/60);assert.equal(f.eaten,5,`${s.name}应能进食`);}
});
test('新增鱼具有独立轮廓、身体配色与尾鳍贴图，均在图集范围内',()=>{
  const context={window:{PondCore:core},ImageData:class{constructor(w,h){this.width=w;this.height=h;this.data=new Uint8ClampedArray(w*h*4);}}};
  vm.runInNewContext(fs.readFileSync(require.resolve('../art.js'),'utf8'),context);const art=context.window.PondArt;
  const signatures=new Set();
  for(const s of SPECIES.slice(1)){
    const layers=art.fishLayers(0,42,3,s.id);assert.equal(layers.kind,s.id);let body=0,tail=0;
    for(let i=3;i<layers.albedo.data.length;i+=4){if(layers.albedo.data[i]>100)body++;if(layers.fin.data[i]>60)tail++;}
    assert.ok(body>(s.id==='glasscat'?60:300)&&tail>150,`${s.name}身尾应可见`);
    const widths=Array.from({length:94},(_,i)=>art.halfWidth(34-i,1,s.id));assert.ok(widths.every(Number.isFinite));assert.ok(Math.max(...widths)<=core.BODY.half);
    signatures.add(require('node:crypto').createHash('sha256').update(layers.albedo.data).update(layers.fin.data).digest('hex'));
  }
  assert.equal(signatures.size,40);
});
test('新池塘仅前六个品种各一条，已有存档与空鱼群保持原配置',()=>{
  const first=core.createDefaultSchool(),second=core.createDefaultSchool();
  assert.equal(first.length,6);assert.deepEqual(first,second);
  for(const [index,s] of SPECIES.entries()){const count=index<6?1:0;assert.equal(s.defaultCount,count);assert.equal(first.filter(f=>f.species===s.id).length,count);}
  const saved=sanitizeSave(JSON.parse(JSON.stringify({fish:first})));
  assert.equal(saved.fish.length,6);assert.equal(configureSchool(saved.fish,plans(Object.fromEntries(SPECIES.map(s=>[s.id,s.defaultCount]))  )).fish.length,6);
  const old=SPECIES.map((s,i)=>({...createSpeciesFish(s.id,i),color:'#457bdd',size:s.size*2}));
  assert.deepEqual(sanitizeSave({fish:old}).fish.map(f=>[f.id,f.size,f.color]),old.map(f=>[f.id,f.size,f.color]));
  assert.deepEqual(sanitizeSave({fish:[]}).fish,[]);
});
test('扩容至90条后全部品种和最后一条鱼都能往返存档，渲染槽位覆盖常驻鱼',()=>{
  const fish=Array.from({length:MAX_FISH+4},(_,i)=>createSpeciesFish(SPECIES[i%SPECIES.length].id,i));
  const saved=sanitizeSave(JSON.parse(JSON.stringify({fish})));
  assert.equal(saved.fish.length,90);assert.equal(saved.fish.at(-1).id,fish[89].id);
  const context={window:{PondCore:core}};vm.runInNewContext(fs.readFileSync(require.resolve('../gl.js'),'utf8'),context);
  assert.ok(context.window.PondGL.MAX_FISH>=MAX_FISH+core.createSilverCarpShoal().length);
});
test('Apple小组件识别所有41种鱼和60套背景，不把新增品种回退成锦鲤',()=>{
  const swift=fs.readFileSync(require.resolve('../native/apple/Shared/PondWidgetStore.swift'),'utf8');
  const list=key=>JSON.parse(swift.match(new RegExp('let '+key+' = (\\[[^\\n]+\\])'))[1]);
  assert.deepEqual(list('kinds'),SPECIES.map(s=>s.id));
  assert.deepEqual(list('backgrounds'),require('../themes.js').THEMES.map(t=>t.id));
  assert.match(swift,/rows\.prefix\(90\)/);
});
test('颜色可按品种应用、恢复原色并往返存档，不改动未触碰的品种颜色',()=>{
  const fish=core.createDefaultSchool();fish[0].color='#112233';
  const p=plans(Object.fromEntries(SPECIES.map(s=>[s.id,s.defaultCount])));const gold=p.find(p=>p.species==='goldfish');gold.color='#457BDD';gold.recolor=true;
  const result=configureSchool(fish,p).fish;assert.equal(result[0].color,'#112233');
  assert.ok(result.filter(f=>f.species==='goldfish').every(f=>f.color==='#457bdd'));
  const saved=sanitizeSave(JSON.parse(JSON.stringify({fish:result})));assert.deepEqual(saved.fish.map(f=>f.color),result.map(f=>f.color));
  gold.color=null;configureSchool(result,p);assert.ok(result.filter(f=>f.species==='goldfish').every(f=>!f.color));
  const before=JSON.stringify(result);gold.color='invalid';assert.throws(()=>configureSchool(result,p));assert.equal(JSON.stringify(result),before);
  assert.equal(sanitizeSave({fish:[{name:'鱼',color:'invalid'}]}).fish[0].color,undefined);
});
test('自定义颜色独立缓存并保留鱼身轮廓和透明度，不污染原色贴图',()=>{
  const context={window:{PondCore:core},ImageData:class{constructor(w,h){this.width=w;this.height=h;this.data=new Uint8ClampedArray(w*h*4);}}};
  vm.runInNewContext(fs.readFileSync(require.resolve('../art.js'),'utf8'),context);const art=context.window.PondArt;
  for(const s of SPECIES){
    const original=art.fishLayers(0,42,2,s.id),before=Buffer.from(original.albedo.data);
    const blue=art.fishLayers(0,42,2,s.id,'#457bdd');assert.notEqual(blue,original);assert.equal(art.fishLayers(0,42,2,s.id,'#457bdd'),blue);
    assert.deepEqual(Buffer.from(original.albedo.data),before);let changed=0;
    for(let i=0;i<blue.albedo.data.length;i+=4){assert.equal(blue.albedo.data[i+3],original.albedo.data[i+3]);if(blue.albedo.data[i]!==original.albedo.data[i])changed++;}
    assert.ok(changed>100,`${s.name}需要可见的颜色变化`);
  }
});
