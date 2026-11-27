const test=require('node:test');
const assert=require('node:assert/strict');
const fs=require('node:fs');
const vm=require('node:vm');
const themes=require('../themes.js');
const html=fs.readFileSync(require.resolve('../index.html'),'utf8');
const css=fs.readFileSync(require.resolve('../style.css'),'utf8');
const app=fs.readFileSync(require.resolve('../app.js'),'utf8');
const boot=html.match(/<script id="pond-startup">([\s\S]*?)<\/script>/)[1];

function bootPage(values={}){
  const properties={},root={dataset:{},style:{setProperty:(key,value)=>{properties[key]=value;}}};
  const sandbox={PondThemes:themes,window:{},document:{documentElement:root},localStorage:{getItem:key=>values[key]??null}};
  vm.runInNewContext(boot,sandbox);
  return {id:root.dataset.pondBackground,reported:sandbox.window.POND_BOOT_BACKGROUND,image:properties['--pond-bed-image']};
}
test('新用户在样式首次显示前选中第二套珊瑚浅海，页面与主程序默认一致',()=>{
  assert.equal(themes.DEFAULT_ID,'coral');assert.equal(themes.THEMES[1].id,themes.DEFAULT_ID);
  const first=bootPage();assert.equal(first.id,'coral');assert.equal(first.reported,'coral');assert.equal(first.image,'url("assets/backgrounds/coral.jpg")');
  const config=app.slice(app.indexOf('const defaults='),app.indexOf('if(saved)readSettings(saved.settings);'));
  assert.equal(vm.runInNewContext(config+';settings.background',{PondThemes:themes}),'coral');
  assert.ok(html.indexOf('src="themes.js"')<html.indexOf('id="pond-startup"'));
  assert.ok(html.indexOf('id="pond-startup"')<html.indexOf('rel="stylesheet"'));
  const bed=css.match(/\.pond-bed\{background:([^}]+)\}/)[1];
  assert.ok(bed.includes('var(--pond-bed-image,none)'));assert.ok(!bed.includes('pond.jpg'));
});
test('全部60种已保存的背景都作为启动底图，保留用户明确选中的原版荷塘',()=>{
  for(const theme of themes.THEMES){
    const page=bootPage({'bichi-pond-v1':JSON.stringify({settings:{background:theme.id}})});
    assert.equal(page.id,theme.id);assert.equal(page.image,`url("${theme.image}")`);
  }
  assert.equal(bootPage({'xitan-pond-v1':JSON.stringify({settings:{background:'autumn'}})}).id,'autumn');
});
test('损坏或不可访问的存储使用珊瑚浅海，不先显示荷塘或构造任意资源路径',()=>{
  for(const raw of ['invalid','null','{}',JSON.stringify({settings:{background:'../../invalid'}})]){
    assert.equal(bootPage({'bichi-pond-v1':raw}).id,'coral');
  }
  const root={dataset:{},style:{setProperty(){}}},context={PondThemes:themes,window:{},document:{documentElement:root},localStorage:{getItem(){throw Error('blocked');}}};
  vm.runInNewContext(boot,context);assert.equal(root.dataset.pondBackground,'coral');
});
const start=app.slice(app.indexOf('async function start(){'),app.indexOf('\nstart();'));
test('启动直接加载保存的背景，等待加载后才建场景，失败时回退到珊瑚浅海',async()=>{
  for(const requested of ['coral','autumn','lotus']){
    const calls=[];let finish;
    const sandbox={PondThemes:themes,settings:{background:requested},selectBackground:id=>{calls.push(id);return new Promise(r=>{finish=r;});},createPond:()=>calls.push('create'),requestAnimationFrame:()=>calls.push('frame'),frame(){},toast(){},persist(){}};
    const loading=vm.runInNewContext(start+';start()',sandbox);
    assert.deepEqual(calls,[requested]);finish(true);await loading;
    assert.deepEqual(calls,[requested,'create','frame']);
  }
  const calls=[],sandbox={PondThemes:themes,settings:{background:'autumn'},selectBackground:async id=>{calls.push(id);return id==='coral';},createPond:()=>calls.push('create'),requestAnimationFrame(){},frame(){},toast(){},persist(){}};
  await vm.runInNewContext(start+';start()',sandbox);
  assert.deepEqual(calls,['autumn','coral','create']);
});
