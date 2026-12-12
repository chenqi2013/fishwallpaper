const test = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const vm = require('node:vm');
const source = fs.readFileSync(require.resolve('../android/pond-access.js'), 'utf8');
const SAVE = 'bichi-pond-v1', BACKUP = 'livingfish-member-configuration';

function host({member = false, values = {}} = {}) {
  const storage = new Map(Object.entries(values));
  const sandbox = {console, Date, localStorage: {
    getItem: key => storage.get(key) ?? null,
    setItem: (key, value) => storage.set(key, value), removeItem: key => storage.delete(key)
  }};
  sandbox.window = sandbox;
  sandbox.PondHost = {membershipLimited: () => !member};
  vm.createContext(sandbox);
  for (const file of ['core.js', 'themes.js']) vm.runInContext(fs.readFileSync(require.resolve('../' + file), 'utf8'), sandbox);
  vm.runInContext(source, sandbox);
  let current = JSON.parse(storage.get(SAVE) || 'null');
  const clean = current ? sandbox.PondCore.sanitizeSave(current) : null;
  current = {...current, fish: clean?.fish || sandbox.PondCore.createDefaultSchool(), settings: clean?.settings || {background: sandbox.PondThemes.DEFAULT_ID}};
  sandbox.persist = () => storage.set(SAVE, JSON.stringify(current));
  sandbox.__pondSync = raw => {
    const data = JSON.parse(raw);
    current = {...data, ...sandbox.PondCore.sanitizeSave(data)};
  };
  return {sandbox, storage, setMember(value) { member = value; sandbox.PondAccess.refresh(); },
    get current() {return current;},
    plans() {return sandbox.PondCore.SPECIES.map((s, i) => ({species: s.id, count: i < 6 ? 1 : 0, size: s.size}));}
  };
}

test('国内免费默认六个品种六条鱼，每个分类仅前三个背景可用', () => {
  const h = host(), {PondCore: core, PondThemes: themes, PondAccess: access} = h.sandbox;
  assert.equal(h.current.fish.length, 6);
  assert.equal(h.current.settings.background, 'amazon');
  assert.deepEqual(Array.from(new Set(h.current.fish.map(f => f.species))), Array.from(core.SPECIES.slice(0, 6).map(s => s.id)));
  for (const category of ['pond', 'ocean', 'aquarium']) {
    const all = themes.THEMES.filter(t => t.category === category);
    assert.equal(all.filter(t => access.themeAllowed(t.id)).length, 3);
    all.forEach((theme, i) => assert.equal(access.themeAllowed(theme.id), i < 3, theme.id));
  }
  assert.equal(access.themeAllowed('../../invalid'), false);
});

test('新增第七条鱼和免费目录之外的鱼在修改存档前被拒绝；释放一条后可补一条', () => {
  const h = host(), core = h.sandbox.PondCore, before = JSON.stringify(h.current.fish);
  const tooMany = h.plans(); tooMany[0].count++;
  assert.throws(() => core.configureSchool(h.current.fish, tooMany), /最多饲养 6/);
  const premium = h.plans(); premium[0].count = 0; premium[6].count = 1;
  assert.throws(() => core.configureSchool(h.current.fish, premium), /会员专享/);
  assert.equal(JSON.stringify(h.current.fish), before);
  const valid = h.plans(); valid[0].count = 2; valid[1].count = 0;
  const next = core.configureSchool(h.current.fish, valid);
  assert.equal(next.fish.length, 6);
  assert.equal(next.fish[0], h.current.fish[0]);
  const empty = h.plans().map(p => ({...p, count: 0}));
  assert.equal(core.configureSchool(h.current.fish, empty).fish.length, 0);
});

function fullSave() {
  const core = require('../core.js');
  const fish = core.SPECIES.slice(0, 9).map((s, i) => core.createSpeciesFish(s.id, i, core.randomSeed(i + 42)));
  return {rev: 7, fish, settings: {background: 'crystal', volume: .6}, daily: {date:'2026-12-12', count: 13}};
}

test('旧存档按免费额度显示，会员开通后恢复原配置，退出后再次收回额度', () => {
  const full = fullSave(), h = host({values: {[SAVE]: JSON.stringify(full)}});
  assert.equal(h.current.fish.length, 6);
  assert.equal(h.current.settings.background, 'amazon');
  assert.equal(JSON.parse(h.storage.get(BACKUP)).fish.length, 9);
  h.current.fish[0].eaten = 99;
  h.current.settings.volume = .2;
  h.setMember(true);
  assert.equal(h.current.fish.length, 9);
  assert.equal(h.current.settings.background, 'crystal');
  assert.equal(h.current.settings.volume, .2);
  assert.equal(h.current.fish[0].eaten, 99);
  assert.equal(h.storage.has(BACKUP), false);
  h.setMember(false);
  assert.equal(h.current.fish.length, 6);
  assert.equal(h.current.settings.background, 'amazon');
  assert.equal(JSON.parse(h.storage.get(BACKUP)).fish.length, 9);
  h.setMember(true);
  assert.equal(h.current.fish.length, 9);
  assert.equal(h.current.settings.background, 'crystal');
});

test('重启时会员可恢复本地原配置，免费存档不反复补鱼，空鱼群保留', () => {
  const full = fullSave(), h = host({member: true, values: {[BACKUP]: JSON.stringify(full), [SAVE]: JSON.stringify({...full, fish: full.fish.slice(0, 6), settings: {...full.settings, background: 'amazon'}})}});
  assert.equal(h.current.fish.length, 9);
  assert.equal(h.current.settings.background, 'crystal');
  assert.equal(h.storage.has(BACKUP), false);
  const empty = host({values: {[SAVE]: JSON.stringify({fish: [], settings: {background: 'stream'}})}});
  assert.equal(empty.current.fish.length, 0);
  assert.equal(empty.current.settings.background, 'stream');
});

test('会员使用全部背景和九十条上限，支付状态变化立即用于保存校验', () => {
  const h = host({member: true}), core = h.sandbox.PondCore;
  assert.equal(h.current.settings.background, 'crystal');
  assert.ok(h.sandbox.PondThemes.THEMES.every(t => h.sandbox.PondAccess.themeAllowed(t.id)));
  const plans = h.plans().map((p, i) => ({...p, count: i === 8 ? 90 : 0}));
  assert.equal(core.configureSchool(h.current.fish, plans).fish.length, 90);
  h.setMember(false);
  assert.throws(() => core.configureSchool(h.current.fish, plans), /会员专享/);
  assert.throws(() => h.sandbox.PondAccess.validateBackground('crystal'), /会员专享/);
  h.setMember(true);
  assert.doesNotThrow(() => h.sandbox.PondAccess.validateBackground('crystal'));
});
