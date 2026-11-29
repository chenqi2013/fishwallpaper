const test = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const vm = require('node:vm');
const core = require('../core.js');
const themes = require('../themes.js');
const source = fs.readFileSync(require.resolve('../native/apple/iOS/PondNativeBridge.swift'), 'utf8').split('#"""')[1].split('"""#')[0];

function host(language) {
  const settings = {background: 'coral', feedOn: true, jumpOn: false, soundOn: false, speed: 1, quality: 'high', volume: .7};
  const fish = core.createDefaultSchool();
  fish[0].name = '小满'; fish[0].eaten = 12;
  const stats = {saved: [], uploads: 0, resize: 0, wakes: [], canceled: 0};
  const world = {style: {}};
  const sandbox = {
    ...core, settings, simulation: {fish}, renderer: {},
    window: {pondControl: {}}, document: {documentElement: {}, head: {appendChild() {}}, createElement: () => ({}), getElementById: () => world},
    PondThemes: themes, PondAudio: {WATER_PRESETS: [{id: 'stream', name: '溪流潺潺'}], MUSIC_PRESETS: [{id: 'guqin', name: '古琴'}]},
    sound: {active: false, async setActive(on) { this.active = on; }},
    thumbnail: f => ({toDataURL: () => 'data:image/png;base64,' + Buffer.from(JSON.stringify({species:f.species,color:f.color??null,seed:f.seed})).toString('base64')}),
    scene: {wakes: {delete: f => stats.wakes.push(f.id)}},
    cancelWaterTap: () => stats.canceled++, setFeedMode: on => { settings.feedOn = on; },
    resize: () => stats.resize++, applyWeather() {}, updateSoundButton() {}, updateMeta() {},
    readSettings: patch => Object.assign(settings, patch),
    selectBackground: async id => { if (!themes.valid(id)) return false; settings.background = id; return true; },
    uploadSprites: () => stats.uploads++, persist: () => stats.saved.push(JSON.parse(JSON.stringify({settings, fish}))),
    setTimeout,
  };
  if (language) {
    sandbox.window.POND_LANGUAGE = language;
    vm.runInNewContext(fs.readFileSync(require.resolve('../i18n.js'),'utf8'), sandbox);
    sandbox.PondI18n = sandbox.window.PondI18n;
  }
  vm.runInNewContext(source, sandbox);
  return {...sandbox, stats, world, request: async (command, payload) => JSON.parse(await sandbox.window.pondNative.request(command, payload))};
}

test('原生页面读取完整品种、背景和声音目录，与当前存档一致', async () => {
  const h = host(), s = await h.request('snapshot');
  assert.equal(s.species.length, core.SPECIES.length);
  assert.equal(s.themes.length, themes.THEMES.length);
  assert.equal(s.species.reduce((n, r) => n + r.count, 0), h.simulation.fish.length);
  assert.equal(s.maxFish, core.MAX_FISH);
  assert.equal(s.settings.background, 'coral');
  assert.ok(s.species.every(row => row.size === 1 && row.defaultSize === 1));
  assert.equal(s.waterPresets[0].id, 'stream');
});

test('原生鱼群编辑保留鱼的身份与投喂记录，支持改色、清空、容量校验', async () => {
  const h = host(), s = await h.request('snapshot'), first = h.simulation.fish[0];
  const plans = s.species.map(row => ({species: row.id, count: row.count, size: row.size, resize: false, recolor: false}));
  const p = plans.find(row => row.species === first.species);
  p.size = 1.25; p.resize = true; p.color = '#457bdd'; p.recolor = true;
  await h.request('school', {plans});
  assert.equal(h.simulation.fish[0], first);
  assert.equal(first.name, '小满'); assert.equal(first.eaten, 12);
  assert.equal(first.size, 1.25 * core.speciesInfo(first.species).size); assert.equal(first.color, '#457bdd');
  assert.equal(h.stats.saved.length, 1); assert.equal(h.stats.uploads, 1);
  p.count = core.MAX_FISH;
  await assert.rejects(h.request('school', {plans}), /最多容纳/);
  assert.equal(h.stats.saved.length, 1);
  p.count = 1; p.color = null;
  await h.request('school', {plans}); assert.equal(first.color, undefined);
  for (const row of plans) row.count = 0;
  await h.request('school', {plans});
  assert.equal(h.simulation.fish.length, 0);
  assert.ok(h.stats.wakes.length > 0);
});

test('原生设置连续写入不丢失其他偏好，更新画质、声音与背景并持久化', async () => {
  const h = host();
  await Promise.all([
    h.request('settings', {feedOn: false, jumpOn: true}),
    h.request('settings', {quality: 'eco', speed: .7}),
    h.request('settings', {soundOn: true, background: 'lotus'}),
  ]);
  assert.equal(h.settings.feedOn, false); assert.equal(h.settings.jumpOn, true);
  assert.equal(h.settings.speed, .7); assert.equal(h.settings.volume, .7);
  assert.equal(h.settings.background, 'lotus'); assert.equal(h.sound.active, true);
  assert.equal(h.stats.resize, 1); assert.equal(h.stats.saved.length, 3);
});

test('加载背景或声音失败时报告错误并保持可用状态，后续操作仍可执行', async () => {
  const h = host();
  await assert.rejects(h.request('settings', {background: 'missing'}), /背景载入失败/);
  assert.equal(h.settings.background, 'coral');
  h.sound.setActive = async () => { throw Error('audio failed'); };
  await assert.rejects(h.request('settings', {soundOn: true}), /声音暂时无法播放/);
  assert.equal(h.settings.soundOn, false);
  await h.request('settings', {feedOn: false});
  assert.equal(h.settings.feedOn, false);
});

test('原生面板打开时取消待触发的水面点击，关闭后恢复交互', async () => {
  const h = host();
  await h.request('panel', {open: true}); assert.equal(h.world.style.pointerEvents, 'none');
  await h.request('panel', {open: false}); assert.equal(h.world.style.pointerEvents, '');
  assert.equal(h.stats.canceled, 2);
});


test('每个品种支持50%–500%相对体型，保存重开不截断，越界不修改鱼群', async () => {
  for (const scale of [.5, 5]) {
    const h = host(), before = await h.request('snapshot');
    const plans = before.species.map(row => ({species: row.id, count: 1, size: scale, resize: true, recolor: false}));
    const after = await h.request('school', {plans});
    assert.ok(after.species.every(row => row.size === scale));
    const saved = core.sanitizeSave({fish: h.simulation.fish, settings: h.settings});
    for (const f of saved.fish) assert.equal(f.size, core.speciesInfo(f.species).size * scale);
    const sim = new core.PondSimulation(saved.fish, 1200, 700, core.randomSeed(42));
    for (let i = 0; i < 180; i++) sim.step(1 / 60);
    assert.ok(saved.fish.every(f => core.fishPose(f, f.size).every(Number.isFinite)));
    for (const invalid of [.49, 5.01, Infinity]) {
      plans[0].size = invalid;
      await assert.rejects(h.request('school', {plans}), /50%–500%/);
      assert.equal(h.stats.saved.length, 1);
    }
  }
});


test('颜色预览沿用鱼的花纹，实时改色及恢复原色不修改池塘或存档', async () => {
  const h = host(), initial = await h.request('snapshot'), before = JSON.stringify(h.simulation.fish);
  assert.equal(initial.fishCount, 6);
  assert.deepEqual(initial.species.filter(r=>r.count).map(r=>r.id), core.SPECIES.slice(0,6).map(s=>s.id));
  for (const id of ['koi', 'mandarin']) {
    const row = initial.species.find(r => r.id === id);
    const blue = await h.request('preview', {species:id, color:'#457bdd'});
    const red = await h.request('preview', {species:id, color:'#ee3344'});
    const natural = await h.request('preview', {species:id, color:null});
    assert.notEqual(blue.preview, red.preview);
    assert.notEqual(blue.preview, natural.preview);
    assert.equal(natural.preview, row.naturalPreview);
  }
  assert.equal(JSON.stringify(h.simulation.fish), before);
  assert.equal(h.stats.saved.length, 0);
  await assert.rejects(h.request('preview', {species:'koi', color:'invalid'}), /有效/);
});


test('原生目录按系统语言显示，翻译不修改存档、品种标识或自定义名字', async () => {
  for (const [language, koi, background, water] of [
    ['en', 'Koi', 'Crystal Blue Aquarium', 'Gentle Stream'],
    ['zh-CN', '锦鲤', '琉璃蓝晶缸', '溪流潺潺'],
    ['zh-HK', '錦鯉', '琉璃藍晶缸', '溪流潺潺'],
    ['fr-FR', 'Koi', 'Crystal Blue Aquarium', 'Gentle Stream'],
  ]) {
    const h = host(language), before = JSON.stringify(h.simulation.fish), s = await h.request('snapshot');
    assert.equal(s.species[0].name, koi);
    assert.equal(s.species[0].id, 'koi');
    assert.equal(s.themes.find(t=>t.id==='crystal').name, background);
    assert.equal(s.waterPresets[0].name, water);
    assert.equal(h.simulation.fish[0].name, '小满');
    assert.equal(JSON.stringify(h.simulation.fish), before);
    assert.equal(h.stats.saved.length, 0);
    await assert.rejects(h.request('preview', {species:'invalid'}), language==='zh-CN' ? /请选择/ : language==='zh-HK' ? /請選擇/ : /Choose a valid/);
  }
});
