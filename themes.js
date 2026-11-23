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
    {id:'starlight',name:'星砂秘境',note:'幽光水草 · 幻想水境',water:[.14,.2,.39],caustic:.2},
    {id:'dutch',name:'荷兰花园',note:'红绿水草 · 层叠花境',water:[.4,.5,.33],caustic:.45},
    {id:'bonsai',name:'莫斯树庭',note:'沉木树冠 · 细砂留白',water:[.32,.49,.38],caustic:.5},
    {id:'dragonstone',name:'龙石峡谷',note:'蜂窝龙石 · 白沙曲径',water:[.44,.51,.35],caustic:.55},
    {id:'mangrove',name:'红树浅湾',note:'交错树根 · 热带浅湾',water:[.33,.62,.57],caustic:.6},
    {id:'cenote',name:'蓝洞秘潭',note:'青蓝清泉 · 石灰岩湾',water:[.21,.57,.66],caustic:.5},
    {id:'tidepool',name:'潮汐岩湾',note:'海岸卵石 · 绯红海藻',water:[.4,.58,.54],caustic:.55},
    {id:'volcanic',name:'火山黑沙',note:'墨色熔岩 · 荧绿水草',water:[.16,.24,.23],caustic:.3},
    {id:'ruins',name:'失落古城',note:'水下遗迹 · 岁月沉砂',water:[.28,.51,.52],caustic:.45},
    {id:'sakura',name:'樱影浅池',note:'浅粉落樱 · 清澈石池',water:[.52,.58,.51],caustic:.45},
    {id:'autumn',name:'秋色溪湾',note:'红枫暖石 · 琥珀秋水',water:[.55,.44,.27],caustic:.5}
  ].map(t=>Object.freeze({...t,image:t.image||`assets/backgrounds/${t.id}.jpg`,thumbnail:t.id==='lotus'?'assets/pond.jpg':`assets/backgrounds/thumbs/${t.id}.jpg`,pond:!!t.pond}));
  const DEFAULT_ID='coral';
  const byId=new Map(THEMES.map(t=>[t.id,t]));
  const get=id=>byId.get(id)||byId.get(DEFAULT_ID);
  const valid=id=>byId.has(id);
  // Preserve the user's pond preferences while hiding incompatible shore animals and weather underwater.
  const options=settings=>get(settings.background).pond?settings:{...settings,weather:'sunny',rainAmount:0,snowAmount:0,turtles:false,crabs:false,butterflies:false};
  const api={THEMES,DEFAULT_ID,get,valid,options};
  root.PondThemes=api;if(typeof module!=='undefined'&&module.exports)module.exports=api;
})(typeof window!=='undefined'?window:globalThis);
