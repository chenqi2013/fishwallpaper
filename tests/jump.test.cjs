const test=require('node:test');
const assert=require('node:assert/strict');
const fs=require('node:fs');
const vm=require('node:vm');
const core=require('../core.js');
function pond(n=1){const random=core.randomSeed(12),fish=Array.from({length:n},(_,i)=>({...core.createSpeciesFish('koi',i,random),x:.35+i*.1,y:.65}));return new core.PondSimulation(fish,1200,700,random);}
test('点击位置不改变鱼跃方向，所有朝向都沿原游动方向前进，落水后保持朝向',()=>{
  for(const angle of [0,.7,Math.PI/2,2.4,Math.PI,-2,-Math.PI/2,-.6]){
    const sim=pond(),f=sim.fish[0];f.x=.5;f.y=.6;f.angle=angle;
    const x=f.x*1200,y=f.y*700,c=Math.cos(angle),s=Math.sin(angle);
    assert.ok(sim.jumpAt(x-c*250,y-s*250),'在鱼身后点击也只触发向前鱼跃');
    for(let frame=0;frame<160&&f.jump;frame++){
      sim.step(1/60);
      if(f.jump){const p=core.leapPose(f,1200,700);assert.equal(p.angle,angle);}
      const dx=f.x*1200-x,dy=f.y*700-y;
      assert.ok(Math.abs(dx*s-dy*c)<1e-6,'水平投影不偏离原航向');
      assert.ok(dx*c+dy*s>=-1e-6,'只向前移动');
    }
    assert.equal(f.jump,null);assert.equal(f.angle,angle);
  }
});
test('贴近边缘时只缩短前进距离，不朝侧面拐弯或把鱼拉回边界',()=>{
  const sim=pond(),f=sim.fish[0];f.x=.92;f.y=.78;f.angle=.7;
  const x=f.x*1200,y=f.y*700;assert.ok(sim.jumpAt(100,100));
  const dx=(f.jump.toX-f.x)*1200,dy=(f.jump.toY-f.y)*700;
  assert.ok(Math.abs(dx*Math.sin(f.angle)-dy*Math.cos(f.angle))<1e-6);
  assert.ok(Math.hypot(dx,dy)<core.BODY.length*f.size*1.35);
  const edge=pond(),out=edge.fish[0];out.x=.99;out.angle=0;
  assert.equal(edge.jumpAt(100,100),false);assert.equal(out.x,.99);assert.equal(out.jump,undefined);
});
test('鱼跃选择附近的鱼，弧线离水、单次落水，随后恢复游动且不增加投喂',()=>{
  const sim=pond(2),fish=sim.fish[1],id=fish.id;
  assert.ok(sim.jumpAt(fish.x*1200,fish.y*700));assert.ok(fish.jump);assert.equal(sim.fish[0].jump,undefined);
  assert.equal(sim.events.filter(e=>e.type==='jumpLaunch').length,0);
  const launch=core.leapPose(fish,1200,700);assert.ok(launch.elevation<0);assert.equal(launch.phase,'gather');
  for(let i=0;i<38;i++)sim.step(1/60);
  const apex=core.leapPose(fish,1200,700);assert.ok(apex.elevation>50);assert.equal(apex.scale,1);assert.equal(sim.events.filter(e=>e.type==='jumpLaunch').length,1);
  for(let i=0;i<160;i++)sim.step(1/60);
  assert.equal(fish.jump,null);assert.equal(sim.events.filter(e=>e.type==='jumpLand').length,1);
  assert.equal(fish.id,id);assert.equal(sim.food.length,0);assert.equal(sim.totalEaten,0);
  assert.ok([...fish.spine].every(Number.isFinite));assert.ok(fish.x>0&&fish.x<1&&fish.y>0&&fish.y<1);
});
test('空水景、连击上限和冷却有效，减少动态效果会降低跃起高度',()=>{
  assert.equal(pond(0).jumpAt(500,300),false);
  const sim=pond(6);for(let i=0;i<3;i++)assert.ok(sim.jumpAt(500,400));assert.equal(sim.jumpAt(500,400),false);
  const single=pond();single.jumpAt(500,400);assert.equal(single.jumpAt(500,400),false);
  for(let i=0;i<80;i++)single.step(1/60);assert.equal(single.jumpAt(500,400),false);
  for(let i=0;i<100;i++)single.step(1/60);assert.ok(single.jumpAt(500,400));
  const normal=pond(),reduced=pond();normal.jumpAt(500,400);reduced.jumpAt(500,400,true);
  assert.ok(reduced.fish[0].jump.height<normal.fish[0].jump.height);
});
test('3D脊柱保持体长，头先出水和入水；落水事件先于尾巴没入，动作无放大',()=>{
  const sim=pond(),f=sim.fish[0];f.angle=0;sim.jumpAt(f.x*1200+100,f.y*700);
  let emerging=false,entering=false,headEntry=false,maxJump=0;
  for(let frame=0;frame<150;frame++){
    sim.step(1/120);
    if(!f.jump)break;
    const pose=core.leapPose(f,1200,700),mesh=core.leapSpine(f,1200,700);
    assert.equal(pose.scale,1);maxJump=Math.max(maxJump,pose.elevation);
    const head=mesh.xyz[2],tail=mesh.xyz[core.BODY.segments*3+2];
    if(head>4&&tail<0)emerging=true;
    if(head<0&&tail>4){entering=true;headEntry ||= sim.events.some(e=>e.type==='jumpLand');}
    for(let i=1;i<=core.BODY.segments;i++){
      const a=(i-1)*3,b=i*3,d=Math.hypot(mesh.xyz[b]-mesh.xyz[a],mesh.xyz[b+1]-mesh.xyz[a+1],mesh.xyz[b+2]-mesh.xyz[a+2]);
      assert.ok(Math.abs(d-core.BODY.length*f.size/16)<.001,'三维鱼身各段不拉长或缩短');
    }
    mesh.air.forEach((a,i)=>assert.ok(Math.abs(a+mesh.under[i]-1)<1e-6));
  }
  assert.ok(emerging&&entering&&headEntry);assert.ok(maxJump<core.BODY.length*f.size);
});
function gestures(enabled=true){
  const source=fs.readFileSync(require.resolve('../app.js'),'utf8');
  const chunk=source.slice(source.indexOf('let waterTap=null;'),source.indexOf('function bindCanvas()'));
  const timers=new Map(),ctx={settings:{jumpOn:enabled},scene:{scale:1,startle(){},drop(){}},simulation:{jumpAt(){ctx.jumps++;return true;}},jumps:0,singles:0,prefersReduced:false,
    performance:{now:()=>ctx.now},now:0,feedAt(){ctx.singles++;},document:{hidden:false},dialog:{open:false},Math,
    setTimeout(fn){const id=++ctx.serial;timers.set(id,fn);return id;},clearTimeout(id){timers.delete(id);},serial:0};
  vm.createContext(ctx);vm.runInContext(chunk,ctx);ctx.flush=()=>{for(const [id,fn] of [...timers]){timers.delete(id);fn();}};return ctx;
}
test('开启后双击只鱼跃，单击保留原动作，关闭后点击立即生效',()=>{
  const on=gestures();on.handleWaterTap(400,400);on.now=180;on.handleWaterTap(410,405);on.flush();
  assert.equal(on.jumps,1);assert.equal(on.singles,0);
  on.now=600;on.handleWaterTap(400,400);on.flush();assert.equal(on.singles,1);
  const off=gestures(false);off.handleWaterTap(400,400);off.handleWaterTap(400,400);assert.equal(off.singles,2);assert.equal(off.jumps,0);
  const far=gestures();far.handleWaterTap(100,100);far.now=100;far.handleWaterTap(600,400);far.flush();assert.equal(far.jumps,0);assert.equal(far.singles,2);
});
test('鱼跃开关可从存档恢复，取消待定点击不会意外投喂',()=>{
  const source=fs.readFileSync(require.resolve('../app.js'),'utf8');
  const config=source.slice(source.indexOf('const defaults='),source.indexOf('if(saved)readSettings(saved.settings);'));
  const ctx={PondThemes:require('../themes.js'),PondAudio:{MUSIC:[],WATERS:[]},clamp:core.clamp};
  assert.equal(vm.runInNewContext(config+';readSettings({jumpOn:true});settings.jumpOn',ctx),true);
  const tap=gestures();tap.handleWaterTap(100,100);tap.cancelWaterTap();tap.flush();assert.equal(tap.singles,0);
});
test('鱼体按水线分段绘制，水花有数量上限并会消失',()=>{
  const context={window:{PondCore:core},ImageData:class{constructor(w,h){this.data=new Uint8ClampedArray(w*h*4);this.width=w;this.height=h;}}};
  vm.runInNewContext(fs.readFileSync(require.resolve('../art.js'),'utf8'),context);
  vm.runInNewContext(fs.readFileSync(require.resolve('../scene.js'),'utf8'),context);
  const calls=[],R={sprites:{fin:{},finMoto:{},dot:{},ring:{}},imageToScreen:(x,y)=>[x,y],drop(){},sprite(){},fish(layer,cell,pose){calls.push(layer);assert.ok([...pose].every(Number.isFinite));}};
  const sim=pond(),scene=new context.window.PondScene.PondScene(R,sim,core.randomSeed(7));scene.layout(1200,700);sim.step(1/60);
  scene.koi(sim.fish[0],0);assert.ok(calls.includes('under'));calls.length=0;
  sim.jumpAt(600,400);sim.step(1/60);scene.koi(sim.fish[0],0);assert.ok(calls.includes('air'));assert.ok(calls.includes('under'));
  for(let i=0;i<100;i++)scene.fishSplash(600,400,1,true);
  assert.ok(scene.splashes.length<=270);
  for(let i=0;i<80;i++)scene.update(1/60,{weather:'sunny',turtles:false,crabs:false,butterflies:false,night:false});
  assert.equal(scene.splashes.length,0);
});
