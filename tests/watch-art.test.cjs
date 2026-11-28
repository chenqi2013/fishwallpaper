const test=require('node:test');
const assert=require('node:assert/strict');
const fs=require('node:fs');
const path=require('node:path');
const crypto=require('node:crypto');
const vm=require('node:vm');
const core=require('../core.js');
const directory=path.join(__dirname,'../assets/watch-fish');
test('Watch真实鱼纹理与App绘制代码一致，8套透明贴图与16段鱼体尺寸匹配',()=>{
  const manifest=JSON.parse(fs.readFileSync(path.join(directory,'manifest.json'),'utf8'));
  const artSource=fs.readFileSync(require.resolve('../art.js'),'utf8');
  const hash=crypto.createHash('sha256').update(fs.readFileSync(require.resolve('../core.js'),'utf8')+artSource+fs.readFileSync(require.resolve('../themes.js'),'utf8')+'watch-export-v3').digest('hex');
  assert.equal(manifest.sourceHash,hash,'修改App美术后必须同步重新导出Watch纹理');
  assert.equal(manifest.profiles.length,8);assert.equal(manifest.body.segments,core.BODY.segments);
  assert.equal(manifest.body.width,core.BODY.width);assert.equal(manifest.body.length,core.BODY.length);
  const context={window:{PondCore:core}};vm.runInNewContext(artSource,context);
  const png=(file,w,h)=>{const bytes=fs.readFileSync(path.join(directory,file));assert.equal(bytes.readUInt32BE(16),w);assert.equal(bytes.readUInt32BE(20),h);assert.equal(bytes[25],6,'保留透明背景和鳍尾边缘');};
  for(const [i,p] of manifest.profiles.entries()){
    assert.equal(p.id,i);assert.equal(p.palette,i%core.PALETTES.length);assert.equal(p.finColor,core.PALETTES[p.palette].fin);
    png(p.texture,384,112);assert.equal(p.widths.length,17);
    p.widths.forEach((w,j)=>assert.ok(Math.abs(w-context.window.PondArt.halfWidth(34-j*92/16,context.window.PondArt.girthOf(p.seed),core.PALETTES[p.palette].kind))<1e-8));
  }
  assert.deepEqual(manifest.species.map(s=>s.id),core.SPECIES.map(s=>s.id));
  for(const s of manifest.species){png(s.texture,384,112);assert.equal(s.widths.length,17);assert.ok(s.widths.every(Number.isFinite));assert.match(s.base,/^#[0-9a-f]{6}$/i);}
  png('fin.png',84,56);png('pellet.png',28,28);png('glow.png',48,48);png('ring.png',64,64);
  for(const t of require('../themes.js').THEMES){assert.deepEqual(manifest.water[t.id].tint,t.water);assert.equal(manifest.water[t.id].caustic,t.caustic);assert.equal(manifest.water[t.id].fullTank,!!t.fullTank);}
});
