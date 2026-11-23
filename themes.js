// Background scenes are all overhead underwater beds; only the original painting has surface-object annotations.
(function(root){
  'use strict';
  const THEMES=[
    {id:'lotus',name:'碧荷清池',note:'荷叶轻摇 · 原版池塘',image:'assets/pond.jpg',pond:true,water:[.34,.47,.4],caustic:1},
    {id:'coral',name:'珊瑚浅海',note:'缤纷珊瑚 · 碧蓝浅海',water:[.16,.58,.66],caustic:.8},
    {id:'lagoon',name:'玻璃海湾',note:'白沙细纹 · 通透海水',water:[.38,.7,.73],caustic:.55},
    {id:'kelp',name:'海藻森林',note:'翡翠海水 · 海藻秘境',water:[.12,.4,.34],caustic:.6},
    {id:'stream',name:'山涧卵石',note:'清溪卵石 · 山间静谧',water:[.38,.52,.49],caustic:.8},
    {id:'amazon',name:'雨林沉木',note:'琥珀水色 · 沉木水草',water:[.44,.36,.21],caustic:.45},
    {id:'aquascape',name:'青山草缸',note:'水草造景 · 白沙小径',water:[.28,.49,.34],caustic:.45},
    {id:'zen',name:'禅意岩池',note:'玄石浅砂 · 极简留白',water:[.32,.4,.42],caustic:.5},
    {id:'deep',name:'深蓝海沟',note:'深蓝岩床 · 静谧深水',water:[.06,.16,.35],caustic:.12},
    {id:'starlight',name:'星砂秘境',note:'幽光水草 · 幻想水境',water:[.14,.2,.39],caustic:.2}
  ].map(t=>Object.freeze({...t,image:t.image||`assets/backgrounds/${t.id}.jpg`,thumbnail:t.id==='lotus'?'assets/pond.jpg':`assets/backgrounds/thumbs/${t.id}.jpg`,pond:!!t.pond}));
  const byId=new Map(THEMES.map(t=>[t.id,t]));
  const get=id=>byId.get(id)||THEMES[0];
  const valid=id=>byId.has(id);
  // Preserve the user's pond preferences while hiding incompatible shore animals and weather underwater.
  const options=settings=>get(settings.background).pond?settings:{...settings,weather:'sunny',rainAmount:0,snowAmount:0,turtles:false,crabs:false,butterflies:false};
  const api={THEMES,get,valid,options};
  root.PondThemes=api;if(typeof module!=='undefined'&&module.exports)module.exports=api;
})(typeof window!=='undefined'?window:globalThis);
