const test=require('node:test');
const assert=require('node:assert/strict');
const fs=require('node:fs');
const vm=require('node:vm');
const i18n=require('../i18n.js');
const messages=require('../localization/messages.json');
const cases={en:'en','en-US':'en','zh':'zh-Hans','zh-CN':'zh-Hans','zh_SG':'zh-Hans','zh-Hans-TW':'zh-Hans','zh-Hant':'zh-Hant','zh-TW':'zh-Hant','zh-HK':'zh-Hant','zh-MO':'zh-Hant','zh-Hant-US':'zh-Hant','fr-FR':'en','ja-JP':'en','ko-KR':'en','de-DE':'en','':'en'};
test('简繁体和英文遵循系统主语言，其他语言回退英文',()=>{
  for(const [input,want] of Object.entries(cases))assert.equal(i18n.normalize(input),want,input);
  const sandbox={navigator:{language:'ja-JP',languages:['ja-JP','zh-CN','en']}};
  vm.runInNewContext(fs.readFileSync(require.resolve('../i18n.js'),'utf8'),sandbox);
  assert.equal(sandbox.PondI18n.language,'en');
  assert.equal(sandbox.PondI18n.t('我的鱼群'),'My Fish');
});
test('英文和繁体目录覆盖所有可选品种、水景、水声、音乐，且占位符完整',()=>{
  const sandbox={window:{}};
  vm.runInNewContext(fs.readFileSync(require.resolve('../audio.js'),'utf8'),sandbox);
  const options=[...require('../core.js').SPECIES,...require('../themes.js').THEMES,...sandbox.window.PondAudio.WATER_PRESETS,...sandbox.window.PondAudio.MUSIC_PRESETS];
  for(const row of options)assert.ok(messages[row.name],`Missing ${row.id}: ${row.name}`);
  const tokens=s=>[...s.matchAll(/\{\d+\}/g)].map(m=>m[0]).sort();
  for(const [key,row] of Object.entries(messages))for(const language of ['en','zh-Hant']){
    assert.ok(row[language]);assert.deepEqual(tokens(key),tokens(row[language]),key);
    if(language==='en')assert.doesNotMatch(row[language],/[\u4e00-\u9fff]/,key);
  }
});
test('数量和用户文本安全插入，占位符内容不会被二次处理',()=>{
  assert.equal(i18n.translate('共 {0} / {1} 条','en',6,90),'6 / 90 fish');
  assert.equal(i18n.translate('{0}，{1} 条','zh-Hant','小鱼{1}',2),'小鱼{1}，2 條');
  assert.equal(i18n.translate('我的鱼群','fr-FR'),'My Fish');
  assert.equal(i18n.translate('a custom fish name','en'),'a custom fish name');
});
test('共享场景校验错误使用当前界面语言',()=>{
  const sandbox={POND_LANGUAGE:'de-DE'};sandbox.window=sandbox;
  vm.runInNewContext(fs.readFileSync(require.resolve('../i18n.js'),'utf8'),sandbox);
  vm.runInNewContext(fs.readFileSync(require.resolve('../core.js'),'utf8'),sandbox);
  assert.throws(()=>sandbox.PondCore.configureSchool([],[]),/Enter a quantity for each species/);
  const plans=sandbox.PondCore.SPECIES.map(s=>({species:s.id,count:90,size:s.size}));
  assert.throws(()=>sandbox.PondCore.configureSchool([],plans),/holds up to 90 fish/);
});
