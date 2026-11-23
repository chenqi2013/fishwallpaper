const test=require('node:test');
const assert=require('node:assert/strict');
const fs=require('node:fs');
const vm=require('node:vm');
const source=fs.readFileSync(require('node:path').join(__dirname,'../app.js'),'utf8');
const sync=source.slice(source.indexOf('window.__pondWidgetSync='),source.indexOf("addEventListener('storage'"));
function page(){
  const ctx={window:{},daily:{date:'2026-11-23',count:4},widgetDaily:{date:'2026-11-23',count:0},dayKey:()=> '2026-11-23',
    clamp:(x,a,b)=>Math.max(a,Math.min(b,x)),scene:null,updateMeta(){},Number,Math};
  vm.createContext(ctx);vm.runInContext(sync,ctx);return ctx;
}
test('桌面投喂合并到网页存档；重试不重复计数，应用投喂仍能累加',()=>{
  const p=page();p.window.__pondWidgetSync({date:'2026-11-23',count:2});assert.equal(p.daily.count,6);
  p.window.__pondWidgetSync({date:'2026-11-23',count:2});assert.equal(p.daily.count,6);
  p.daily.count++;p.window.__pondWidgetSync({date:'2026-11-23',count:3});assert.equal(p.daily.count,8);
  // Native retries may arrive after a newer counter.
  p.window.__pondWidgetSync({date:'2026-11-23',count:1});assert.equal(p.daily.count,8);
  assert.equal(p.widgetDaily.count,3);
});
test('桌面投喂跨日重置；过期消息和异常计数不影响存档',()=>{
  const p=page();p.daily.date=p.widgetDaily.date='2026-11-22';
  p.window.__pondWidgetSync({date:'2026-11-22',count:9});assert.equal(p.daily.count,4);
  p.window.__pondWidgetSync({date:'2026-11-23',count:NaN});assert.equal(p.daily.count,4);
  p.window.__pondWidgetSync({date:'2026-11-23',count:1});assert.equal(p.daily.count,1);assert.equal(p.widgetDaily.count,1);
});
test('网页保存包含桌面投喂收据，重启后能避免重复合并',()=>{
  const p=page();p.window.__pondWidgetSync({date:'2026-11-23',count:2});
  let stored;
  Object.assign(p,{editSignature:()=>'',editSig:'',rev:0,simulation:{fish:[]},settings:{},localStorage:{setItem(k,v){stored=JSON.parse(v);}}});
  vm.runInContext(source.slice(source.indexOf('function persist(){'),source.indexOf('// Take in a save')),p);
  p.persist();assert.deepEqual(stored.widgetDaily,{date:'2026-11-23',count:2});assert.equal(stored.daily.count,6);
});
