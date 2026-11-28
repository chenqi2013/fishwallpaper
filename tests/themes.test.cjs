const test=require('node:test');
const assert=require('node:assert/strict');
const fs=require('node:fs');
const path=require('node:path');
const vm=require('node:vm');
const themes=require('../themes.js');
const core=require('../core.js');
const root=path.join(__dirname,'..');
test('三个水景系列各有20种背景，已有背景ID保持可用',()=>{
  assert.deepEqual(themes.CATEGORIES.map(c=>c.name),['池塘','海底','鱼缸']);
  for(const category of themes.CATEGORIES){
    assert.equal(themes.THEMES.filter(t=>t.category===category.id).length,20);
  }
  assert.ok(themes.THEMES.every(t=>themes.CATEGORIES.some(c=>c.id===t.category)));
  assert.equal(themes.get('lotus').category,'pond');
  assert.equal(themes.get('coral').category,'ocean');
  assert.equal(themes.get('glassgarden').category,'aquarium');
  assert.ok(themes.THEMES.filter(t=>t.fullTank).every(t=>t.category==='aquarium'));
  assert.ok(themes.THEMES.filter(t=>t.category==='aquarium').every(t=>t.fullTank),'鱼缸系列全部使用完整缸体显示，保留水线、缸壁与底沿');
});
test('背景选择器显示分组数量，按当前背景展开系列',()=>{
  const source=fs.readFileSync(path.join(root,'app.js'),'utf8');
  const fn=source.slice(source.indexOf('function renderBackgroundPicker()'),source.indexOf('function bindBackgroundPicker()'));
  for(const id of ['lotus','coral','rocktank']){
    const html=vm.runInNewContext(fn+';renderBackgroundPicker()',{PondThemes:themes,activeBackground:id,icon:()=>''});
    assert.equal((html.match(/role="tab" /g)||[]).length,3);
    assert.equal((html.match(/<small>20<\/small>/g)||[]).length,3);
    assert.equal((html.match(/class="background-tile"/g)||[]).length,60);
    assert.ok(html.includes(`aria-controls="background-panel-${themes.get(id).category}" aria-selected="true"`));
    assert.equal((html.match(/aria-checked="true"/g)||[]).length,1);
    assert.equal((html.match(/ hidden>/g)||[]).length,2);
  }
});
test('60 套背景有独立素材与缩略图，未知或无背景配置时默认琉璃蓝晶缸',()=>{
  assert.equal(themes.THEMES.length,60);assert.equal(new Set(themes.THEMES.map(t=>t.id)).size,60);
  assert.equal(themes.get(undefined).id,'crystal');assert.equal(themes.get('../invalid').id,'crystal');
  assert.equal(themes.valid('../invalid'),false);
  for(const t of themes.THEMES){
    for(const asset of [t.image,t.thumbnail]){
      const data=fs.readFileSync(path.join(root,asset));assert.ok(data.length>1000);assert.equal(data.readUInt16BE(0),0xffd8);
    }
  }
});
test('水族箱隐藏池岸生物与天气，但不改写用户的原始设置',()=>{
  const saved={background:'coral',weather:'rain',turtles:true,crabs:true,butterflies:true,rainAmount:.9,night:true,speed:.8};
  const effective=themes.options(saved);
  assert.equal(effective.weather,'sunny');assert.equal(effective.crabs,false);assert.equal(effective.butterflies,false);
  assert.equal(effective.rainAmount,0);assert.equal(effective.night,true);assert.equal(effective.speed,.8);
  assert.equal(saved.weather,'rain');assert.equal(saved.crabs,true);
  const pond={...saved,background:'lotus'};assert.equal(themes.options(pond),pond);
});
function scene(){
  const context={window:{PondCore:core,PondThemes:themes},ImageData:class{constructor(w,h){this.width=w;this.height=h;this.data=new Uint8ClampedArray(w*h*4);}}};
  vm.runInNewContext(fs.readFileSync(path.join(root,'art.js'),'utf8'),context);
  vm.runInNewContext(fs.readFileSync(path.join(root,'scene.js'),'utf8'),context);
  const rnd=core.randomSeed(4),R={imageToScreen:(x,y)=>[x,y],drop(){}},sim=new core.PondSimulation([core.createFish(0,rnd)],1672,941,rnd,[],false);
  const s=new context.window.PondScene.PondScene(R,sim,rnd);s.layout(1672,941);return s;
}
test('切换所有水下背景移除旧荷叶遮挡和碰撞，切回荷塘完整恢复',()=>{
  const s=scene(),count=s.floaters.length,fish=s.sim.fish,settings={weather:'rain',rainAmount:1,turtles:true,butterflies:true,crabs:true,night:false};
  assert.ok(count>0 && s.sim.obstacles.length>0);
  for(const t of themes.THEMES.filter(t=>!t.pond)){
    s.setBackdrop(false);const options=themes.options({...settings,background:t.id});
    s.setLook(options.weather,options.night,undefined,options);
    for(let i=0;i<60;i++)s.update(1/30,options);
    assert.equal(s.floaters.length,0);assert.equal(s.sim.obstacles.length,0);assert.equal(s.crabHomes.length,0);
    assert.equal(s.petals.length,0);assert.equal(s.rain.length,0);assert.equal(s.flies.length,0);
    assert.equal(s.look.cloudCover,0);assert.equal(s.look.skyK,0);assert.equal(s.look.moon,0);
    assert.equal(s.sim.fish,fish);
  }
  s.setBackdrop(true);assert.equal(s.floaters.length,count);assert.ok(s.sim.obstacles.length>0);
});
test('直接双击 HTML 也能离线载入全部新背景',()=>{
  const sandbox={window:{}};vm.runInNewContext(fs.readFileSync(path.join(root,'assets/themes-data.js'),'utf8'),sandbox);
  assert.deepEqual(Object.keys(sandbox.window.POND_BACKGROUNDS).sort(),themes.THEMES.filter(t=>!t.pond).map(t=>t.id).sort());
  for(const t of themes.THEMES.filter(t=>!t.pond)){
    assert.equal(sandbox.window.POND_BACKGROUNDS[t.id],'data:image/jpeg;base64,'+fs.readFileSync(path.join(root,t.image)).toString('base64'));
  }
});

test('新安装仅默认显示鱼，关闭乌龟、螃蟹、蝴蝶、蜻蜓与萤火虫',()=>{
  const source=fs.readFileSync(path.join(root,'app.js'),'utf8');
  const defaults=vm.runInNewContext(source.slice(source.indexOf('const defaults='),source.indexOf('if(saved)readSettings(saved.settings);'))+';({...settings})',{PondThemes:themes});
  assert.equal(defaults.turtles,false);assert.equal(defaults.crabs,false);assert.equal(defaults.butterflies,false);
  assert.equal(defaults.silverCarp,false);
  const pond=scene();let turtleUpdates=0,crabVisible=false,butterflyUpdates=0,dragonflyUpdates=0;
  pond.turtles.forEach(t=>t.update=()=>turtleUpdates++);
  pond.butterflies.forEach(b=>b.update=()=>butterflyUpdates++);
  pond.dragonflies.forEach(d=>d.update=()=>dragonflyUpdates++);
  pond.crabs.forEach(c=>c.update=(dt,R,scale,homes,out)=>{crabVisible ||= out;});
  for(const weather of ['sunny','cloudy','rain','snow'])for(const night of [false,true]){
    const options=themes.options({...defaults,weather,night});pond.setLook(weather,night,undefined,options);
    for(let i=0;i<60;i++)pond.update(1/60,options);
    assert.equal(pond.dragonflyWeather(options),false);assert.equal(pond.flies.length,0);
  }
  assert.equal(turtleUpdates,0);assert.equal(butterflyUpdates,0);assert.equal(dragonflyUpdates,0);assert.equal(crabVisible,false);
});
