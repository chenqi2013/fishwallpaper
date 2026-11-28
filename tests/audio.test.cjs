const test=require('node:test');
const assert=require('node:assert/strict');
const fs=require('node:fs');
const path=require('node:path');
const vm=require('node:vm');
const {randomSeed}=require('../core.js');
const math=Object.create(Math);math.random=randomSeed(73);
const context={window:{},Math:math,setTimeout:()=>1,setInterval:()=>1,clearInterval(){}};
vm.runInNewContext(fs.readFileSync(path.join(__dirname,'../audio.js'),'utf8'),context);
const audio=context.window.PondAudio;
const ids=presets=>Array.from(presets,p=>p.id);
const rms=data=>Math.sqrt(data.reduce((s,x)=>s+x*x,0)/data.length);
const peak=data=>data.reduce((m,x)=>Math.max(m,Math.abs(x)),0);
const roughness=data=>{let a=0,b=0;for(let i=1;i<data.length;i++){a+=(data[i]-data[i-1])**2;b+=data[i]**2;}return a/b;};
const waters=new Map();
test('10种水声、8种音乐与实际下拉菜单数据一致，没有关闭项',()=>{
  assert.equal(audio.WATER_PRESETS.length,10);assert.equal(audio.MUSIC_PRESETS.length,8);
  for(const [presets,list] of [[audio.WATER_PRESETS,audio.WATERS],[audio.MUSIC_PRESETS,audio.MUSIC]]){
    assert.deepEqual(ids(presets),Array.from(list));assert.equal(new Set(list).size,list.length);
    assert.ok(presets.every(p=>p.name&&p.id!=='off'&&p.name!=='关闭'));
  }
  const project=JSON.parse(fs.readFileSync(path.join(__dirname,'../project.json'),'utf8'));
  assert.deepEqual(project.general.properties.watertype.options.map(o=>o.value),Array.from(audio.WATERS));
  assert.deepEqual(project.general.properties.music.options.map(o=>o.value),Array.from(audio.MUSIC));
  const engine=new audio.PondAudio();engine.configure({music:'off',waterType:'off'});
  assert.equal(engine.opts.music,'guqin');assert.equal(engine.opts.waterType,'bubbles');
});
test('全部水声生成有限、非静音且不削波的双声道循环',()=>{
  for(const id of audio.WATERS){
    const channels=audio.renderWater(id,8000);waters.set(id,channels);
    assert.equal(channels.length,2);assert.equal(channels[0].length,channels[1].length);
    assert.ok(channels[0].length>=8000*8);
    for(const data of channels){assert.ok(data.every(Number.isFinite),id);assert.ok(peak(data)<1,id);assert.ok(rms(data)>.001,id);}
  }
});
test('海浪有起伏，洞穴有稀疏回声，深水音色比喷泉柔和',()=>{
  const ocean=waters.get('ocean')[0],cave=waters.get('cave')[0],fountain=waters.get('fountain')[0],deep=waters.get('underwater')[0];
  const windows=Array.from({length:16},(_,i)=>rms(ocean.subarray(i*8000,(i+1)*8000)));
  assert.ok(Math.max(...windows)>Math.min(...windows)*1.8);
  assert.ok(peak(cave)/rms(cave)>peak(fountain)/rms(fountain)*1.3);
  assert.ok(roughness(deep)<roughness(fountain)*.5);
});
test('洞穴水滴保留安静间隙，不被连续水流填满',()=>{
  for(const id of ['cave']){
    for(const data of waters.get(id)){
      const quiet=data.reduce((count,value)=>count+(Math.abs(value)<1e-6),0)/data.length;
      assert.ok(quiet>.1,`${id}水滴之间应安静，而非持续播放底噪`);
    }
  }
});
// A windowed frequency-energy measurement at the real playback sample rate.
function highBandShare(data,sr){
  const n=2048,offset=Math.floor(sr*.37);
  const frame=Float64Array.from(data.subarray(offset,offset+n),(v,i)=>v*(.5-.5*Math.cos(2*Math.PI*i/(n-1))));
  let total=0,high=0;
  for(let k=1;k<n/2;k++){
    const coefficient=2*Math.cos(2*Math.PI*k/n);let a=0,b=0;
    for(const value of frame){const next=value+coefficient*a-b;b=a;a=next;}
    const energy=Math.max(0,a*a+b*b-coefficient*a*b);
    total+=energy;if(k*sr/n>=4000)high+=energy;
  }
  return high/Math.max(total,1e-20);
}
test('实际播放的十种水声都有足够响度，同时限制4kHz以上的刺耳高频',()=>{
  const engine=new audio.PondAudio();engine.buffer=(_,make)=>make();
  for(const id of audio.WATERS){
    const [sr,channels]=engine.loopBuffer(id==='bamboo'?'trickle':id);
    assert.equal(sr,22050);
    for(const channel of channels){
      assert.ok(rms(channel)>(id==='cave'?.03:.075),`${id}不能只剩下微弱水滴`);
      assert.ok(peak(channel)<.81,id);
      assert.ok(highBandShare(channel,sr)<.001,`${id}高频沙声能量应低于0.1%`);
    }
  }
});
test('新增五种音乐音符有可见音量与平滑起止，生成结果各不相同',()=>{
  const hashes=new Set();
  for(const id of ['piano','kalimba','handpan','flute','pad']){
    const note=audio.renderMusicNote(id,8000,220);
    assert.ok(note.every(Number.isFinite));assert.ok(note.length>=24000&&note.length<=128000);
    assert.ok(rms(note)>.01&&peak(note)<=.73,id);assert.ok(Math.abs(note[0])<.001&&Math.abs(note[note.length-1])<.01,id);
    hashes.add(require('node:crypto').createHash('sha256').update(new Uint8Array(note.buffer)).digest('hex'));
  }
  assert.equal(hashes.size,5);
});
test('八种音乐都能调度音符，静音或总开关关闭时不再调度',()=>{
  for(const id of audio.MUSIC){
    const engine=new audio.PondAudio(),played=[];engine.context={currentTime:0,state:'running'};engine.active=true;
    engine.opts.music=id;engine.next=.1;engine.buffer=(name)=>({name});
    engine.play=(buffer)=>played.push(buffer.name);engine.guqin=t=>{played.push('guqin');engine.next=t+4;};
    engine.schedule();assert.ok(played.length>0,id);assert.ok(Number.isFinite(engine.next)&&engine.next>=1.2,id);
    const count=played.length;engine.active=false;engine.next=.1;engine.schedule();assert.equal(played.length,count);
    engine.active=true;engine.opts.musicVol=0;engine.schedule();assert.equal(played.length,count);
  }
});
test('切换音色清理前一音色，总声音开关能淡出正在响的音符',async()=>{
  const param=()=>({value:0,targets:[],cancelScheduledValues(){},setTargetAtTime(value){this.targets.push(value);}});
  const gain=()=>({gain:param()});
  const engine=new audio.PondAudio();engine.context={currentTime:4,state:'running'};engine.active=true;engine.refresh=()=>{};
  engine.master=gain();engine.waterBus=gain();engine.weatherBus=gain();engine.musicBus=gain();
  const old={src:{stop(t){this.stopped=t;}},gain:gain()};engine.musicVoices.add(old);
  engine.configure({music:'handpan',waterType:'ocean'});
  assert.equal(old.src.stopped,4.5);assert.equal(old.gain.gain.targets.at(-1),0);assert.equal(engine.musicVoices.size,0);
  assert.ok(engine.next>4&&engine.next<5);assert.equal(engine.opts.music,'handpan');
  const current={src:{stop(t){this.stopped=t;}},gain:gain()};engine.musicVoices.add(current);
  assert.equal(await engine.setActive(false),false);assert.equal(engine.master.gain.targets.at(-1),0);assert.equal(current.src.stopped,4.5);
});
