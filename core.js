(function (root) {
  'use strict';
  const localize = (key, ...args) => root.PondI18n ? root.PondI18n.t(key, ...args) : key.replace(/\{(\d+)\}/g, (_, i) => args[i]);
  const PALETTES = [
    { name: '红白', base: '#f5f0e2', spot: '#cc4a2c', fin: '#f3f0e6', kind: 'kohaku' },
    { name: '大正三色', base: '#f3eee1', spot: '#c8482c', second: '#1d2526', fin: '#f0ede3', kind: 'sanke' },
    { name: '黄金', base: '#d9a23a', spot: '#d49a2e', fin: '#e2b458', kind: 'ogon' },
    { name: '白写', base: '#efeee5', spot: '#1e2727', fin: '#ecebe3', kind: 'utsuri' },
    { name: '丹顶', base: '#f6f3ea', spot: '#cf3f2b', fin: '#f2f1e9', kind: 'tancho' },
    { name: '墨鲤', base: '#2a3130', spot: '#161c1d', fin: '#444c49', kind: 'karasu' },
    { name: '纯红', base: '#cb3025', spot: '#cb3025', fin: '#c9382c', kind: 'benigoi' }
  ];
  const SILVER_CARP = { name: '青鲢', base: '#184140', spot: '#184140', fin: '#a9c4bd', kind: 'silvercarp' };
  // One overhead silhouette, fin profile and swimming temperament per species.
  const SPECIES = [
    {id:'koi',name:'锦鲤',note:'圆润长身 · 悠然摆尾',size:.9,cruise:1,beat:1},
    {id:'goldfish',name:'金鱼',note:'橙金圆身 · 双叶扇尾',size:.8,width:12.2,length:50,peak:.48,tail:'double',finScale:1.1,cruise:.72,beat:.8,base:'#ed922b',spot:'#ffd76b',fin:'#efab45'},
    {id:'guppy',name:'孔雀鱼',note:'纤巧银身 · 彩色三角尾',size:.55,width:5.8,length:48,peak:.35,tail:'fan',finScale:.65,cruise:1.25,beat:1.5,school:true,base:'#87bfc4',spot:'#ef8e31',fin:'#e97330'},
    {id:'betta',name:'斗鱼',note:'宝蓝鱼身 · 飘逸长鳍',size:.7,width:7.5,length:48,peak:.4,tail:'veil',finScale:1.55,cruise:.65,beat:.85,base:'#2856ba',spot:'#c23c78',fin:'#7752b3'},
    {id:'neon',name:'红绿灯鱼',note:'荧蓝光带 · 红色尾腹',size:.45,width:5.4,length:68,peak:.36,tail:'fork',finScale:.5,cruise:1.35,beat:1.6,school:true,base:'#16464f',spot:'#23e1ee',fin:'#c9ded5'},
    {id:'zebra',name:'斑马鱼',note:'流线体形 · 蓝银纵纹',size:.5,width:5.5,length:71,peak:.34,tail:'fork',finScale:.65,cruise:1.5,beat:1.6,school:true,base:'#c4d6c6',spot:'#244f83',fin:'#a5c7bc'},
    {id:'angel',name:'神仙鱼',note:'银白窄背 · 黑带长鳍',size:.85,width:7,length:48,peak:.5,tail:'lyre',finScale:1.45,cruise:.75,beat:.8,base:'#d9dfcf',spot:'#253c43',fin:'#becdbe'},
    {id:'discus',name:'七彩神仙鱼',note:'饱满彩背 · 蓝绿波纹',size:.85,width:12.6,length:48,peak:.5,tail:'round',finScale:.8,cruise:.65,beat:.8,base:'#cc6d39',spot:'#48c8bd',fin:'#c87c49'},
    {id:'molly',name:'玛丽鱼',note:'丝绒墨色 · 圆润扇尾',size:.65,width:8.8,length:58,peak:.4,tail:'round',finScale:.9,cruise:.95,beat:1.15,base:'#283c40',spot:'#6f9c98',fin:'#40595c'},
    {id:'platy',name:'月光鱼',note:'蜜橙短身 · 黑色尾柄',size:.6,width:9.2,length:53,peak:.43,tail:'round',finScale:.75,cruise:1.05,beat:1.2,school:true,base:'#f2ad36',spot:'#e06125',fin:'#ec9930'},
    {id:'clownfish',name:'小丑鱼',note:'橙白环带 · 黑缘圆鳍',size:.65,width:8.3,length:55,peak:.42,tail:'round',finScale:.9,cruise:.9,beat:1.2,base:'#ef792c',spot:'#f4f1d9',fin:'#e98835'},
    {id:'swordtail',name:'红剑鱼',note:'朱红长身 · 剑形尾尖',size:.65,width:6.8,length:57,peak:.36,tail:'sword',finScale:.8,cruise:1.2,beat:1.3,base:'#db4b2b',spot:'#ffb146',fin:'#e65d29'},
    {id:'tigerbarb',name:'虎皮鱼',note:'琥珀金身 · 四道黑带',size:.6,width:10.3,length:52,peak:.43,tail:'fork',finScale:.8,cruise:1.25,beat:1.45,school:true,base:'#e7b456',spot:'#253b39',fin:'#df6237'},
    {id:'harlequin',name:'三角灯鱼',note:'玫瑰铜背 · 黑色楔斑',size:.48,width:6.6,length:58,peak:.4,tail:'fork',finScale:.55,cruise:1.15,beat:1.4,school:true,base:'#d79c88',spot:'#25384b',fin:'#d27d6c'},
    {id:'corydoras',name:'熊猫鼠鱼',note:'奶白甲背 · 熊猫眼斑',size:.58,width:10.5,length:55,peak:.24,tail:'fork',finScale:1.05,cruise:.7,beat:1,school:true,base:'#dbd4ba',spot:'#303b3b',fin:'#a5b7a7'},
    {id:'pearlgourami',name:'珍珠马甲鱼',note:'珍珠星点 · 墨色中线',size:.75,width:9,length:57,peak:.4,tail:'round',finScale:1.2,cruise:.7,beat:.85,base:'#b9b5a0',spot:'#f6edce',fin:'#d4bc87'},
    {id:'ram',name:'荷兰凤凰鱼',note:'金蓝幻彩 · 黑斑红眼',size:.6,width:10,length:50,peak:.43,tail:'round',finScale:.95,cruise:.85,beat:1.15,base:'#e6b25d',spot:'#42cbd0',fin:'#dfa94f'},
    {id:'rainbow',name:'彩虹鱼',note:'蓝金双色 · 银亮流线',size:.68,width:8.5,length:63,peak:.4,tail:'fork',finScale:.85,cruise:1.35,beat:1.4,school:true,base:'#408daa',spot:'#eda139',fin:'#e7b75f'},
    {id:'bluetang',name:'蓝吊鱼',note:'宝蓝鱼身 · 墨纹黄尾',size:.8,width:9.8,length:52,peak:.43,tail:'fork',finScale:1.05,cruise:1.1,beat:1.2,base:'#2865d4',spot:'#172f56',fin:'#f6cb39'},
    {id:'yellowtang',name:'黄吊鱼',note:'柠檬黄身 · 尖吻月尾',size:.75,width:8.8,length:49,peak:.5,tail:'lyre',finScale:1.15,cruise:1.05,beat:1.1,base:'#efd52c',spot:'#fff29b',fin:'#e9c928'},
    {id:'royalgramma',name:'皇家草莓鱼',note:'紫罗兰头 · 金黄尾身',size:.58,width:6.9,length:60,peak:.38,tail:'round',finScale:.8,cruise:.85,beat:1.05,base:'#874cc3',spot:'#f1c039',fin:'#e9b936'},
    {"id":"cardinal","name":"宝莲灯","note":"贯体红腹 · 电蓝光带","size":0.48,"width":5.5,"length":67,"peak":0.36,"tail":"fork","finScale":0.55,"cruise":1.3,"beat":1.5,"base":"#586c77","spot":"#1cd6e8","fin":"#cbd4cb","school":true,"defaultCount":1,"realistic":true},
    {"id":"rummynose","name":"红鼻剪刀","note":"红色头罩 · 黑白剪尾","size":0.49,"width":5.6,"length":68,"peak":0.35,"tail":"fork","finScale":0.55,"cruise":1.3,"beat":1.5,"base":"#b8c8be","spot":"#c73632","fin":"#ebefdf","school":true,"defaultCount":1,"realistic":true},
    {"id":"blackskirt","name":"黑裙鱼","note":"银灰深身 · 墨色裙鳍","size":0.62,"width":9.5,"length":49,"peak":0.46,"tail":"fork","finScale":0.95,"cruise":1,"beat":1.2,"base":"#abb8b5","spot":"#263537","fin":"#566567","school":true,"defaultCount":1,"realistic":true},
    {"id":"ember","name":"火焰灯","note":"琥珀透体 · 橙红虹膜","size":0.45,"width":5.6,"length":59,"peak":0.4,"tail":"fork","finScale":0.5,"cruise":1.2,"beat":1.45,"base":"#e98633","spot":"#ffc76c","fin":"#e8a05c","school":true,"defaultCount":1,"realistic":true},
    {"id":"whitecloud","name":"白云金丝","note":"银金侧线 · 红缘鳍尾","size":0.48,"width":5.4,"length":69,"peak":0.34,"tail":"fork","finScale":0.6,"cruise":1.35,"beat":1.5,"base":"#72877e","spot":"#e5dcad","fin":"#c84438","school":true,"defaultCount":1,"realistic":true},
    {"id":"cherrybarb","name":"樱桃灯","note":"樱桃红身 · 深色侧线","size":0.52,"width":6.5,"length":61,"peak":0.38,"tail":"fork","finScale":0.65,"cruise":1.15,"beat":1.3,"base":"#bd3a36","spot":"#661e2c","fin":"#cf6050","school":true,"defaultCount":1,"realistic":true},
    {"id":"denison","name":"一眉道人","note":"红眉黑线 · 黄黑尾斑","size":0.76,"width":6.3,"length":77,"peak":0.34,"tail":"fork","finScale":0.8,"cruise":1.4,"beat":1.5,"base":"#bdc5ae","spot":"#ce3531","fin":"#dfcf65","school":true,"defaultCount":1,"realistic":true},
    {"id":"dwarfgourami","name":"丽丽鱼","note":"红蓝交错 · 丝状腹鳍","size":0.7,"width":9.2,"length":52,"peak":0.44,"tail":"round","finScale":1.2,"cruise":0.7,"beat":0.9,"base":"#d1593b","spot":"#40b8d0","fin":"#b79e83","school":false,"defaultCount":1,"realistic":true},
    {"id":"honeygourami","name":"蜜蜂丽丽","note":"蜜金鱼身 · 墨色喉腹","size":0.57,"width":8.2,"length":53,"peak":0.42,"tail":"round","finScale":1.05,"cruise":0.7,"beat":0.9,"base":"#dfb149","spot":"#384841","fin":"#e0b964","school":false,"defaultCount":1,"realistic":true},
    {"id":"oscar","name":"地图鱼","note":"绒黑鳞底 · 橙红地图纹","size":1.05,"width":11.5,"length":57,"peak":0.42,"tail":"round","finScale":1.2,"cruise":0.65,"beat":0.9,"base":"#303b37","spot":"#d76a35","fin":"#555b48","school":false,"defaultCount":1,"realistic":true},
    {"id":"arowana","name":"银龙鱼","note":"大鳞银甲 · 上翘双须","size":1.15,"width":6.7,"length":81,"peak":0.24,"tail":"round","finScale":1.15,"cruise":0.75,"beat":0.85,"base":"#aebfb7","spot":"#e2dfc1","fin":"#acb8aa","school":false,"defaultCount":1,"realistic":true},
    {"id":"bristlenose","name":"胡子异型","note":"骨甲斑点 · 吸盘触须","size":0.7,"width":11.4,"length":62,"peak":0.23,"tail":"fork","finScale":1.3,"cruise":0.55,"beat":0.9,"base":"#575343","spot":"#c4b88b","fin":"#8f8a6b","school":false,"defaultCount":1,"realistic":true},
    {"id":"clownloach","name":"三间鼠","note":"橙黄圆背 · 三道黑带","size":0.7,"width":8.1,"length":64,"peak":0.34,"tail":"fork","finScale":1.05,"cruise":0.95,"beat":1.3,"base":"#e9a342","spot":"#263b3d","fin":"#cf5633","school":true,"defaultCount":1,"realistic":true},
    {"id":"glasscat","name":"玻璃猫","note":"半透明鱼体 · 银骨长须","size":0.7,"width":5.6,"length":74,"peak":0.24,"tail":"fork","finScale":0.65,"cruise":0.85,"beat":1.1,"base":"#bacdc6","spot":"#edf3dc","fin":"#c3d7cc","school":true,"defaultCount":1,"realistic":true},
    {"id":"emperor","name":"皇帝神仙","note":"蓝黄细纹 · 墨色眼罩","size":0.92,"width":10.3,"length":53,"peak":0.45,"tail":"round","finScale":1.15,"cruise":0.85,"beat":1,"base":"#2754a4","spot":"#e9cc44","fin":"#e8c94c","school":false,"defaultCount":1,"realistic":true},
    {"id":"copperband","name":"铜带蝶","note":"细长尖吻 · 铜橙竖带","size":0.82,"width":8.7,"length":50,"peak":0.55,"tail":"round","finScale":1.15,"cruise":0.8,"beat":1,"base":"#dedfd0","spot":"#d69b45","fin":"#d6c78b","school":false,"defaultCount":1,"realistic":true},
    {"id":"banggai","name":"泗水玫瑰","note":"银身黑带 · 星点长鳍","size":0.68,"width":8.4,"length":50,"peak":0.4,"tail":"lyre","finScale":1.45,"cruise":0.7,"beat":0.85,"base":"#cacfc0","spot":"#233437","fin":"#c6c9b4","school":true,"defaultCount":1,"realistic":true},
    {"id":"mandarin","name":"青蛙鱼","note":"蓝橙迷宫纹 · 扇形胸鳍","size":0.66,"width":8.5,"length":57,"peak":0.3,"tail":"round","finScale":1.6,"cruise":0.55,"beat":0.9,"base":"#21879b","spot":"#de8935","fin":"#3e9c9f","school":false,"defaultCount":1,"realistic":true},
    {"id":"chromis","name":"蓝绿雀鲷","note":"青蓝珠光 · 细鳞燕尾","size":0.58,"width":7.4,"length":58,"peak":0.42,"tail":"fork","finScale":0.8,"cruise":1.2,"beat":1.4,"base":"#6bb8b0","spot":"#85d4da","fin":"#90bfc2","school":true,"defaultCount":1,"realistic":true},
    {"id":"firefish","name":"雷达鱼","note":"珍珠白头 · 朱红尾身","size":0.6,"width":5.9,"length":68,"peak":0.35,"tail":"lyre","finScale":0.8,"cruise":0.9,"beat":1.2,"base":"#eee5ce","spot":"#c94a42","fin":"#c9564b","school":false,"defaultCount":1,"realistic":true}
  ].map((s,index)=>Object.freeze({...s,defaultCount:index<6?1:0}));
  const MAX_FISH = 90;
  const speciesByID=new Map(SPECIES.map(s=>[s.id,s]));
  const speciesInfo = id => speciesByID.get(id) || SPECIES[0];
  const validFishColor = color => typeof color==='string' && /^#[0-9a-f]{6}$/i.test(color);
  const fishPalette = f => {
    if(f.species==='silvercarp')return SILVER_CARP;
    const info=speciesInfo(f.species);
    const pal=info.id==='koi' ? PALETTES[f.palette] || PALETTES[0] : {...info,kind:info.id};
    return validFishColor(f.color)?{...pal,fin:f.color}:pal;
  };
  // Fish body in local units: nose at +34, tail tip at -58; sprites span x -60..36, y -14..14.
  const BODY = { nose: 34, tail: -58, length: 92, segments: 16, rigid: 5, left: -60, width: 96, half: 14 };
  const TAU = Math.PI * 2;
  function randomSeed(seed) { let s = seed >>> 0; return () => { s = (1664525 * s + 1013904223) >>> 0; return s / 4294967296; }; }
  function weatherFromCode(code) { if ([71,73,75,77,85,86].includes(code)) return 'snow'; if (code >= 51) return 'rain'; if (code >= 2) return 'cloudy'; return 'sunny'; }
  const clamp = (x,a,b) => Math.max(a,Math.min(b,x));
  const wrap = a => Math.atan2(Math.sin(a), Math.cos(a));
  function createFish(index, random = Math.random) {
    const names = ['锦时','小满','丹朱','听雨','白露','金盏','青禾','望舒','知秋','浮玉','映月','点绛','云游','春水','琥珀','松墨','桃夭','长安','涟漪','拾光','朝露','小暑','如意','团团'];
    return { id: `koi-${Date.now()}-${index}`, name: names[index % names.length], palette: index % PALETTES.length, size: .62 + random() * .4, seed: Math.floor(random()*100000), eaten: 0, x: .17 + random()*.66, y: .18+random()*.62, angle: random()*TAU, phase: random()*10, speed: .85+random()*.3, target: null };
  }
  let fishSerial=0;
  function createSpeciesFish(species,index,random=Math.random){
    const info=speciesInfo(species),f=createFish(index,random);
    return {...f,id:`${info.id}-${Date.now()}-${++fishSerial}`,species:info.id,
      name:info.id==='koi'?f.name:`${info.name}${index+1}`,size:info.size,marks:[]};
  }
  function createDefaultSchool(){
    return SPECIES.flatMap((info,j)=>Array.from({length:info.defaultCount},(_,i)=>({
      ...createSpeciesFish(info.id,i,randomSeed(j*101+i*7+3)),id:`${info.id}-${i+1}`
    })));
  }
  // Validate the entire plan before changing live fish. Keep identities and meal records of retained fish.
  function configureSchool(fish,plans,random=Math.random){
    if(!Array.isArray(plans)||plans.length!==SPECIES.length)throw Error(localize('请为每种鱼填写数量'));
    const bySpecies=new Map();
    for(const p of plans){
      if(!SPECIES.some(s=>s.id===p.species)||bySpecies.has(p.species)||!Number.isInteger(p.count)||p.count<0||p.count>MAX_FISH||!Number.isFinite(p.size)||p.size<Math.min(.45,speciesInfo(p.species).size*.5)||p.size>Math.max(1.5,speciesInfo(p.species).size*5))throw Error(localize('数量需为 0–{0} 的整数，大小需在该品种默认体型的 50%–500% 之间', MAX_FISH));
      if(p.color!=null&&!validFishColor(p.color))throw Error(localize('请选择有效的鱼身颜色'));
      bySpecies.set(p.species,p);
    }
    const total=plans.reduce((n,p)=>n+p.count,0);
    if(total>MAX_FISH)throw Error(localize('自选鱼群最多容纳 {0} 尾，请减少数量', MAX_FISH));
    const counts=new Map(),next=[],removed=[];
    for(const f of fish){const id=speciesInfo(f.species).id,p=bySpecies.get(id),n=counts.get(id)||0;
      if(n<p.count){next.push(f);counts.set(id,n+1);}else removed.push(f);
    }
    const added=[];
    for(const info of SPECIES){const p=bySpecies.get(info.id);for(let i=counts.get(info.id)||0;i<p.count;i++){const f=createSpeciesFish(info.id,i,random);next.push(f);added.push(f);}}
    for(const f of next){const p=bySpecies.get(speciesInfo(f.species).id);if(p.resize!==false||added.includes(f))f.size=p.size;
      if(p.recolor===true||added.includes(f)){if(validFishColor(p.color))f.color=p.color.toLowerCase();else delete f.color;f.spriteReady=false;}}
    return {fish:next,added,removed};
  }
  // Resident shoal is separate from the saved collection and its MAX_FISH limit.
  function createSilverCarpShoal(random = Math.random) {
    return Array.from({ length: 4 }, (_, i) => ({
      ...createFish(i, random), id: `silvercarp-${i}`, species: 'silvercarp', name: `青鲢${i + 1}`,
      size: .88 + random() * .24, x: .36 + i * .075, y: .43 + random() * .12, angle: -.25, speed: 1.12
    }));
  }
  // Runtime-only swimming state; never persisted.
  function wake(f, random) {
    if (f.v !== undefined) return;
    f.v = 0; f.turn = 0; f.thrust = 0; f.amp = .25; f.beating = false;
    f.depth = f.species === 'silvercarp' ? .23 + random() * .2 : .25 + random() * .55; f.depthGoal = f.depth;
    f.goal = null; f.goalTime = 0; f.rest = 0; f.flee = 0; f.fleeAngle = 0;
    f.cruise = (.3 + random() * .22) * clamp(Number(f.speed) || 1, .5, 1.5) * (speciesInfo(f.species).cruise || 1);
    f.react = .15 + random() * .9; f.appetite = .55 + random() * .45;
    f.spine = null; f.spineSeg = 0;
  }
  // Head-led chain: the front of the body is rigid, the rest follows the path the head swam.
  function updateSpine(f, s, w, h) {
    const rigid = f.species === 'silvercarp' ? 4 : BODY.rigid;
    const n = BODY.segments, seg = BODY.length / n * s, x = f.x * w, y = f.y * h, c = Math.cos(f.angle), si = Math.sin(f.angle);
    const nx = x + c * BODY.nose * s, ny = y + si * BODY.nose * s;
    let p = f.spine;
    if (!p || Math.abs(f.spineSeg - seg) > seg * .3 || Math.hypot(p[0] - nx, p[1] - ny) > seg * 3) {
      p = f.spine = new Float32Array((n + 1) * 2);
      for (let i = 0; i <= n; i++) { p[i*2] = nx - c * seg * i; p[i*2+1] = ny - si * seg * i; }
    }
    f.spineSeg = seg;
    for (let i = 0; i <= rigid; i++) { p[i*2] = nx - c * seg * i; p[i*2+1] = ny - si * seg * i; }
    let prev = f.angle;
    for (let i = rigid + 1; i <= n; i++) {
      const px = p[(i-1)*2], py = p[(i-1)*2+1], lim = f.species === 'silvercarp' ? .13 + .22 * i / n : .1 + .16 * i / n;
      const a = prev + clamp(wrap(Math.atan2(py - p[i*2+1], px - p[i*2]) - prev), -lim, lim);
      p[i*2] = px - Math.cos(a) * seg; p[i*2+1] = py - Math.sin(a) * seg; prev = a;
    }
  }
  // Spine points with the travelling tail-beat wave; out holds x, y, normalX, normalY per point.
  function fishPose(f, s, out = new Float32Array((BODY.segments + 1) * 4)) {
    const silver = f.species === 'silvercarp';
    const n = BODY.segments, p = f.spine, amp = (f.amp || 0) * (silver ? 4.8 : 6.4) * s;
    for (let i = 0; i <= n; i++) {
      const a = Math.max(0, i - 1), b = Math.min(n, i + 1);
      let tx = p[a*2] - p[b*2], ty = p[a*2+1] - p[b*2+1]; const l = Math.hypot(tx, ty) || 1; tx /= l; ty /= l;
      const u = i / n, env = .05 + .95 * Math.pow(Math.max(0, (u - .2) / .8), 1.5), lat = amp * env * Math.sin(f.phase - u * (silver ? 6.4 : 5.4));
      out[i*4] = p[i*2] - ty * lat; out[i*4+1] = p[i*2+1] + tx * lat;
    }
    for (let i = 0; i <= n; i++) {
      const a = Math.max(0, i - 1), b = Math.min(n, i + 1);
      let tx = out[a*4] - out[b*4], ty = out[a*4+1] - out[b*4+1]; const l = Math.hypot(tx, ty) || 1;
      out[i*4+2] = -ty / l; out[i*4+3] = tx / l;
    }
    return out;
  }
  const smooth = t => { t=clamp(t,0,1); return t*t*(3-2*t); };
  // A short tail-powered launch, ballistic flight, head-first entry and a submerged recovery.
  function leapPose(f,w,h) {
    const j=f.jump,t=j.age,L=BODY.length*f.size*j.scale;
    let phase,q,z,pitch,bend,fin,integral;
    const speed=j.distance/(j.gather*.5+j.flight+j.entry*.625+j.recover*.425);
    const launchPitch=Math.atan2(4*j.height*h/j.flight,speed);
    if(t<j.gather){
      phase='gather';q=t/j.gather;z=-L*.16*(1-smooth(q));pitch=launchPitch*smooth(q);bend=.55;fin=1-.65*smooth(q);integral=.5*j.gather*q*q;
    }else if(t<j.gather+j.flight){
      phase='flight';q=(t-j.gather)/j.flight;z=4*j.height*h*q*(1-q);
      pitch=Math.atan2(4*j.height*h*(1-2*q)/j.flight,speed);
      bend=.13+.18*Math.sin(Math.PI*q);fin=.35+.18*Math.sin(Math.PI*q);integral=.5*j.gather+q*j.flight;
    }else if(t<j.gather+j.flight+j.entry){
      phase='entry';q=(t-j.gather-j.flight)/j.entry;z=-(4*j.height*h/j.flight)*j.entry*(q-.5*q*q);pitch=-launchPitch*(1-.25*smooth(q));bend=.2;fin=.25;integral=.5*j.gather+j.flight+j.entry*(q-.375*q*q);
    }else{
      phase='recover';q=clamp((t-j.gather-j.flight-j.entry)/j.recover,0,1);const dive=2*j.height*h*j.entry/j.flight;z=-dive+(dive-L*.16)*smooth(q);pitch=-launchPitch*.75*(1-smooth(q));bend=.2;fin=.25+.75*smooth(q);integral=.5*j.gather+j.flight+j.entry*.625+j.recover*(.25*q+.175*q*q);
    }
    const distance=speed*integral,ratio=distance/j.distance;
    return {x:(j.fromX+(j.toX-j.fromX)*ratio)*w,y:(j.fromY+(j.toY-j.fromY)*ratio)*h,
      elevation:z,pitch,angle:j.angle,progress:clamp(t/j.duration,0,1),
      phase,phaseProgress:q,bend,fin,scale:1,roll:1,headHeight:z+Math.sin(pitch)*BODY.nose*f.size*j.scale};
  }
  // Integrate a constant-length 3D spine, then project above/below-water parts independently.
  function leapSpine(f,w,h) {
    const j=f.jump,p=leapPose(f,w,h),s=f.size*j.scale,n=BODY.segments,seg=BODY.length*s/n;
    const mesh=j.mesh||(j.mesh={xyz:new Float32Array((n+1)*3),projected:new Float32Array((n+1)*2),ground:new Float32Array((n+1)*2),air:new Float32Array(n+1),under:new Float32Array(n+1)});
    const yaw=p.angle,cp=Math.cos(p.pitch),sp=Math.sin(p.pitch);
    let x=p.x+Math.cos(yaw)*cp*BODY.nose*s,y=p.y+Math.sin(yaw)*cp*BODY.nose*s,z=p.elevation+sp*BODY.nose*s;
    for(let i=0;i<=n;i++){
      if(i){const u=(i-.5)/n,whip=p.bend*Math.pow(u,1.7)*Math.sin(j.tailPhase-u*4.8),lag=p.phase==='flight'?(2*p.phaseProgress-1)*.45*Math.pow(u,1.4):0;
        const a=yaw+whip,b=p.pitch+lag;x-=Math.cos(a)*Math.cos(b)*seg;y-=Math.sin(a)*Math.cos(b)*seg;z-=Math.sin(b)*seg;}
      mesh.xyz.set([x,y,z],i*3);mesh.ground.set([x,y],i*2);
      mesh.projected.set([x,y-(z>0?z:z*.12)],i*2);
      const air=smooth((z+3*s)/(6*s));mesh.air[i]=air;mesh.under[i]=1-air;
    }
    // Blend the launch into the actual incoming swim spine; never snap to a straight sticker.
    if(p.phase==='gather'&&j.incoming){const blend=smooth(p.phaseProgress),dx=p.x-j.fromX*w,dy=p.y-j.fromY*h;
      for(let i=0;i<=n;i++){mesh.projected[i*2]=(j.incoming[i*2]+dx)*(1-blend)+mesh.projected[i*2]*blend;mesh.projected[i*2+1]=(j.incoming[i*2+1]+dy)*(1-blend)+mesh.projected[i*2+1]*blend;}}
    return mesh;
  }
  class PondSimulation {
    constructor(fish,width,height,random=Math.random,residents=[],residentsOn=true) { this.fish=fish; this.residents=residents; this.residentsOn=residentsOn; this.width=width; this.height=height; this.random=random; this.food=[]; this.totalEaten=0; this.scale=1; this.time=0; this.obstacles=[]; this.events=[]; }
    get allFish() { return this.residentsOn?this.fish.concat(this.residents):this.fish; }
    jumpAt(x,y,reducedMotion=false) {
      if(!Number.isFinite(x)||!Number.isFinite(y)||this.allFish.filter(f=>f.jump).length>=3)return false;
      const f=this.allFish.filter(f=>!f.jump&&!(f.jumpCooldown>0)).sort((a,b)=>Math.hypot(a.x*this.width-x,a.y*this.height-y)-Math.hypot(b.x*this.width-x,b.y*this.height-y))[0];
      if(!f)return false;
      wake(f,this.random);
      // The tap only picks a fish. Its current swimming heading determines the entire leap.
      const w=this.width,h=this.height,angle=f.angle,L=BODY.length*f.size*this.scale,c=Math.cos(angle),si=Math.sin(angle);
      const marginX=Math.min(.23,L*.7/w),marginY=Math.min(.23,L*.7/h);
      const aheadX=Math.abs(c)<1e-8?Infinity:((c>0?1-marginX:marginX)-f.x)*w/c;
      const aheadY=Math.abs(si)<1e-8?Infinity:((si>0?1-marginY:marginY)-f.y)*h/si;
      // Shorten the same ray near a wall; clamping X and Y separately would turn the trajectory.
      const distance=Math.max(0,Math.min(L*1.35*(reducedMotion?.65:1),aheadX,aheadY));
      if(distance<4*this.scale)return false;
      const toX=f.x+c*distance/w,toY=f.y+si*distance/h;
      const height=Math.max(8*this.scale,Math.min(L*.85*(reducedMotion?.35:1),Math.min(f.y,toY)*h-45*this.scale));
      const flight=clamp(Math.sqrt(8*height/(1100*this.scale)),.45,1.15),gather=.22,entry=.28,recover=.26;
      updateSpine(f,f.size*this.scale,w,h);
      f.jump={age:0,duration:gather+flight+entry+recover,gather,flight,entry,recover,fromX:f.x,fromY:f.y,toX,toY,
        distance,height:height/h,angle,depth:f.depth,scale:this.scale,
        incoming:Float32Array.from(f.spine),tailPhase:f.phase,launched:false,landed:false};
      return true;
    }
    feed(x,y,count=9) {
      if(this.food.length >= 180) return false;
      for(let i=0;i<count && this.food.length<180;i++){const a=this.random()*TAU,r=Math.sqrt(this.random())*24;this.food.push({x:clamp(x+Math.cos(a)*r,15,this.width-15),y:clamp(y+Math.sin(a)*r,15,this.height-15),life:25,age:0,drift:this.random()*6,vx:Math.cos(a)*r*.8,vy:Math.sin(a)*r*.8,eaten:false});}
      return true;
    }
    // A tap without food startles nearby fish into a short dash away from it.
    scare(x,y,radius=170) {
      for(const f of this.allFish){wake(f,this.random);const dx=f.x*this.width-x,dy=f.y*this.height-y,d=Math.hypot(dx,dy);if(d<radius){f.flee=.45+(1-d/radius)*.7;f.fleeAngle=Math.atan2(dy,dx)+(this.random()-.5)*.9;f.beating=true;f.v=Math.max(f.v,BODY.length*f.size*this.scale*.8);f.depthGoal=Math.min(.95,f.depth+.35);}}
    }
    pickGoal(f) {
      const r=this.random,w=this.width,h=this.height,m=.15,span=Math.min(w,h);let best=null,score=-Infinity;
      for(let i=0;i<8;i++){const gx=m+r()*(1-2*m),gy=m+r()*(1-2*m),dx=(gx-f.x)*w,dy=(gy-f.y)*h,d=Math.hypot(dx,dy);if(this.obstacles.some(o=>Math.hypot(gx*w-o.x,gy*h-o.y)<o.r+40))continue;const sc=-Math.abs(wrap(Math.atan2(dy,dx)-f.angle))*1.2+Math.min(d,span*.6)/span*2+r()*.6;if(sc>score){score=sc;best={x:gx,y:gy};}}
      f.goal=best||{x:.5,y:.5};f.goalTime=7+r()*12;
    }
    step(dt,speedFactor=1) {
      dt=clamp(dt,0,.05);this.time+=dt;const w=this.width,h=this.height;
      for(const p of this.food){p.life-=dt;p.age+=dt;const k=Math.exp(-dt*1.8);p.vx*=k;p.vy*=k;p.x=clamp(p.x+(p.vx+Math.sin(this.time*.35+p.drift)*1.2)*dt,8,w-8);p.y=clamp(p.y+(p.vy+Math.cos(this.time*.29+p.drift*1.3)*1.2)*dt,8,h-8);}
      this.food=this.food.filter(p=>p.life>0&&!p.eaten);
      const sdt=dt*clamp(speedFactor,.1,3);
      const neighbours=this.allFish;
      for(const f of neighbours)wake(f,this.random);
      for(const f of neighbours){
        f.jumpCooldown=Math.max(0,(f.jumpCooldown||0)-dt);
        if(f.jump){
          const j=f.jump;j.age=Math.min(j.duration,j.age+dt);const p=leapPose(f,w,h);
          f.x=p.x/w;f.y=p.y/h;
          j.tailPhase+=dt*(p.phase==='gather'?24:p.phase==='flight'?5:9);f.phase=j.tailPhase;
          f.depth=p.phase==='gather'?j.depth*(1-smooth(p.phaseProgress)):p.phase==='flight'?.03:p.phase==='entry'?.03+.65*smooth(p.phaseProgress):.68+(j.depth-.68)*smooth(p.phaseProgress);
          if(!j.launched&&j.age>=j.gather){j.launched=true;this.events.push({type:'jumpLaunch',x:f.x*w,y:f.y*h,strength:f.size});}
          if(j.launched&&!j.landed&&p.headHeight<=0&&j.age>j.gather+j.flight*.5){j.landed=true;this.events.push({type:'jumpLand',x:p.x+Math.cos(p.angle)*Math.cos(p.pitch)*BODY.nose*f.size*j.scale,y:p.y+Math.sin(p.angle)*Math.cos(p.pitch)*BODY.nose*f.size*j.scale,strength:f.size});}
          if(j.landed&&!j.tailSettled){const mesh=leapSpine(f,w,h),i=BODY.segments*3;if(mesh.xyz[i+2]<=0){j.tailSettled=true;this.events.push({type:'jumpTail',x:mesh.xyz[i],y:mesh.xyz[i+1],strength:f.size});}}
          if(j.age>=j.duration){const spine=Float32Array.from(leapSpine(f,w,h).projected);f.angle=j.angle;f.depth=j.depth;f.goal=null;f.jump=null;f.jumpCooldown=1.5;f.v=BODY.length*f.size*this.scale*.6;f.amp=.22;f.spine=spine;f.spineSeg=BODY.length*f.size*j.scale/BODY.segments;}

        }else this.swim(f,sdt,neighbours);
      }
      if(this.food.some(p=>p.eaten))this.food=this.food.filter(p=>!p.eaten);
    }
    swim(f,dt,neighbours=this.allFish) {
      const w=this.width,h=this.height,s=f.size*this.scale,L=BODY.length*s,random=this.random,silver=f.species==='silvercarp';
      let x=f.x*w,y=f.y*h;const cos=Math.cos(f.angle),sin=Math.sin(f.angle),mx=x+cos*BODY.nose*s,my=y+sin*BODY.nose*s;
      let food=null,fd=Infinity;const reach=Math.max(w,h)*f.appetite;
      for(const p of (f.species === 'silvercarp' ? [] : this.food)){if(p.eaten)continue;const d=Math.hypot(p.x-mx,p.y-my);if(d<fd&&d<reach&&p.age>f.react+d/650){fd=d;food=p;}}
      let gx,gy,want,turnGain=silver?3.5:2,maxTurn=silver?2.4:1.3,sepW=2.4,boundW=3;
      f.flee=Math.max(0,f.flee-dt);
      // Startle: a fast C-turn away, then a dash.
      if(f.flee>0){gx=Math.cos(f.fleeAngle);gy=Math.sin(f.fleeAngle);want=2.6*L;turnGain=9;maxTurn=7;}
      else if(food){
        const dx=food.x-x,dy=food.y-y,d=Math.hypot(dx,dy)||1,err=Math.abs(wrap(Math.atan2(dy,dx)-f.angle));
        gx=dx/d;gy=dy/d;want=clamp(fd/L*1.3,.25,2.2)*L*Math.max(.12,Math.cos(Math.min(err,Math.PI/2))**2);
        // Food under the body can't be reached by pivoting; swim on to open a gap, then come back around.
        if(d<BODY.nose*s*1.15&&err>.6){gx=cos;gy=sin;want=.7*L;}
        turnGain=4.5;maxTurn=3.4;sepW=1.1;boundW=.8;f.depthGoal=.04;
        if(fd<Math.max(6,7*s)){food.eaten=true;f.eaten++;this.totalEaten++;this.events.push({type:'eat',x:food.x,y:food.y,fish:f});}
      } else {
        f.goalTime-=dt;
        if(!f.goal||f.goalTime<=0||Math.hypot(f.goal.x*w-x,f.goal.y*h-y)<L*1.3)this.pickGoal(f);
        const a=Math.atan2(f.goal.y*h-y,f.goal.x*w-x)+Math.sin(this.time*.21+f.seed)*.45+Math.sin(this.time*.53+f.seed*1.7)*.2;
        gx=Math.cos(a);gy=Math.sin(a);
        f.rest=Math.max(0,f.rest-dt);if(f.rest<=0&&random()<dt*.02)f.rest=silver?.6+random()*1.2:2+random()*4;
        want=f.cruise*L*(f.rest>0?.12:1);
        if(random()<dt*.015)f.depthGoal=silver?.18+random()*.4:.15+random()*.75;
      }
      // Neighbours: keep personal space, sidestep head-on meetings, loosely match heading.
      let sx=0,sy=0,ax=0,ay=0,cx=0,cy=0,companions=0;
      for(const o of neighbours){
        if(o===f)continue;const ox=o.x*w-x,oy=o.y*h-y,d=Math.hypot(ox,oy);if(d<1e-6)continue;
        const R=(L+BODY.length*o.size*this.scale)*.52,near=1-Math.min(1,Math.abs(o.depth-f.depth)*1.6);
        if(d<R){const k=(1-d/R)**2*near;sx-=ox/d*k;sy-=oy/d*k;}
        if((ox*cos+oy*sin)/d>.8&&d<L*1.6&&near>.3){const side=(oy*cos-ox*sin)>0?-1:1,k=.35*(1-d/(L*1.6));sx-=sin*side*k;sy+=cos*side*k;}
        if(!food&&d<L*2.5&&(o.species||'koi')===(f.species||'koi')){ax+=Math.cos(o.angle);ay+=Math.sin(o.angle);}
        if((f.species==='silvercarp'||speciesInfo(f.species).school)&&(o.species||'koi')===(f.species||'koi')&&d<L*5){cx+=ox;cy+=oy;companions++;}
      }
      if(companions&&f.flee<=0){const d=Math.hypot(cx,cy);if(d>L){gx+=cx/d*.65;gy+=cy/d*.65;}}
      const al=Math.hypot(ax,ay);if(al>0){ax/=al;ay/=al;}
      // Look ahead and turn back before the pond edge or a lily-pad cluster.
      const mX=Math.min(w*.1+L*.3,w*.3),mY=Math.min(h*.1+L*.3,h*.3),lx=x+cos*L*1.2,ly=y+sin*L*1.2;let bx=0,by=0;
      if(lx<mX)bx=(mX-lx)/mX;else if(lx>w-mX)bx=(w-mX-lx)/mX;
      if(ly<mY)by=(mY-ly)/mY;else if(ly>h-mY)by=(h-mY-ly)/mY;
      for(const ob of this.obstacles)for(const [px,py,R] of [[lx,ly,ob.r+L*.4],[x,y,ob.r+L*.2]]){const dx=px-ob.x,dy=py-ob.y,d=Math.hypot(dx,dy)||1;if(d<R){const k=(1-d/R)*2.5;bx+=dx/d*k;by+=dy/d*k;}}
      const desired=Math.atan2(gy+sy*sepW+ay*.15+by*boundW,gx+sx*sepW+ax*.15+bx*boundW);
      f.turn+=(clamp(wrap(desired-f.angle)*turnGain,-maxTurn,maxTurn)-f.turn)*Math.min(1,dt*(f.flee>0?14:silver?7:4));
      f.angle=wrap(f.angle+f.turn*dt);
      // Beat-and-glide: a few tail strokes to speed up, then coast.
      if(f.v<want*.8)f.beating=true;else if(f.v>want*1.15)f.beating=false;
      f.thrust+=((f.beating?1:0)-f.thrust)*Math.min(1,dt*6);
      if(f.beating)f.v+=(want*1.25-f.v)*(1-Math.exp(-dt*(silver?3.4:2.4)*f.thrust));
      else f.v*=Math.exp(-dt*(f.v>want*1.6?1.6:.5));
      f.v*=Math.exp(-dt*Math.abs(f.turn)*(silver?.17:.25));
      const bl=f.v/L;
      f.phase=(f.phase+dt*TAU*(silver?1.22:speciesInfo(f.species).beat)*(.45+f.thrust*(1.1+1.3*Math.min(2.5,bl))+Math.abs(f.turn)*.35))%(TAU*1000);
      f.amp+=((.14+.86*f.thrust*Math.min(1,.5+bl*.6)+Math.min(.4,Math.abs(f.turn)*.25))-f.amp)*Math.min(1,dt*3);
      x+=Math.cos(f.angle)*f.v*dt;y+=Math.sin(f.angle)*f.v*dt;
      f.x=clamp(x/w,.03,.97);f.y=clamp(y/h,.035,.965);
      f.depth+=(f.depthGoal-f.depth)*Math.min(1,dt*(food?1.2:.35));
      updateSpine(f,s,w,h);
    }
  }
  function sanitizeSave(data) {
    if(!data||!Array.isArray(data.fish)) return null;
    const fish=data.fish.slice(0,MAX_FISH).filter(f=>f&&typeof f.name==='string').map((f,i)=>{
      const defaults=createFish(i,randomSeed(i+8));
      return {...defaults,...(validFishColor(f.color)?{color:f.color.toLowerCase()}:{}),species:speciesInfo(f.species).id,id:typeof f.id==='string'?f.id.slice(0,80):defaults.id,name:f.name.trim().slice(0,12)||defaults.name,palette:Number.isInteger(f.palette)?clamp(f.palette,0,PALETTES.length-1):0,size:clamp(Number(f.size)||.8,Math.min(.45,speciesInfo(f.species).size*.5),Math.max(1.5,speciesInfo(f.species).size*5)),seed:Number.isFinite(f.seed)?f.seed:defaults.seed,eaten:clamp(Math.floor(Number(f.eaten)||0),0,9999999),marks:Array.isArray(f.marks)?f.marks.slice(0,400).filter(m=>m&&Number.isFinite(m.x)&&Number.isFinite(m.y)&&Number.isFinite(m.r)&&/^#[0-9a-f]{6}$/i.test(m.color)).map(m=>({x:clamp(m.x,-32,32),y:clamp(m.y,-16,16),r:clamp(m.r,1,8),color:m.color})):[]};
    });
    return (fish.length||data.fish.length===0)?{fish,settings:data.settings&&typeof data.settings==='object'?data.settings:{},daily:data.daily}:null;
  }
  const api={PALETTES,SILVER_CARP,SPECIES,MAX_FISH,speciesInfo,validFishColor,createSpeciesFish,createDefaultSchool,configureSchool,fishPalette,createSilverCarpShoal,BODY,randomSeed,weatherFromCode,clamp,wrap,createFish,updateSpine,fishPose,leapPose,leapSpine,PondSimulation,sanitizeSave};
  if(typeof module!=='undefined'&&module.exports)module.exports=api;
  else root.PondCore=api;
})(typeof window!=='undefined'?window:globalThis);
