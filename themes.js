// Series describe the scenery; pond marks the original artwork with precise surface-object annotations.
(function(root){
  'use strict';
  const CATEGORIES=Object.freeze([{id:'pond',name:'池塘'},{id:'ocean',name:'海底'},{id:'aquarium',name:'鱼缸'}].map(Object.freeze));
  const THEMES=[
    {id:'lotus',category:'pond',name:'碧荷清池',note:'荷叶轻摇 · 原版池塘',image:'assets/pond.jpg',pond:true,water:[.34,.47,.4],caustic:1},
    {id:'coral',category:'ocean',name:'珊瑚浅海',note:'缤纷珊瑚 · 碧蓝浅海',water:[.16,.58,.66],caustic:.8},
    {id:'lagoon',category:'ocean',name:'玻璃海湾',note:'白沙细纹 · 通透海水',water:[.38,.7,.73],caustic:.55},
    {id:'kelp',category:'ocean',name:'海藻森林',note:'翡翠海水 · 海藻秘境',water:[.12,.4,.34],caustic:.6},
    {id:'stream',category:'pond',name:'山涧卵石',note:'清溪卵石 · 山间静谧',water:[.38,.52,.49],caustic:.8},
    {id:'amazon',category:'aquarium',fullTank:true,name:'雨林沉木',note:'正面全景 · 沉木水草',water:[.44,.36,.21],caustic:.45},
    {id:'aquascape',category:'aquarium',fullTank:true,name:'青山草缸',note:'正面全景 · 白沙小径',water:[.28,.49,.34],caustic:.45},
    {id:'zen',category:'pond',name:'禅意岩池',note:'玄石浅砂 · 极简留白',water:[.32,.4,.42],caustic:.5},
    {id:'deep',category:'ocean',name:'深蓝海沟',note:'深蓝岩床 · 静谧深水',water:[.06,.16,.35],caustic:.12},
    {id:'starlight',category:'ocean',name:'星砂秘境',note:'幽光水草 · 幻想水境',water:[.14,.2,.39],caustic:.2},
    {id:'dutch',category:'aquarium',fullTank:true,name:'荷兰花园',note:'正面全景 · 层叠花境',water:[.4,.5,.33],caustic:.45},
    {id:'bonsai',category:'aquarium',fullTank:true,name:'莫斯树庭',note:'正面全景 · 细砂留白',water:[.32,.49,.38],caustic:.5},
    {id:'dragonstone',category:'aquarium',fullTank:true,name:'龙石峡谷',note:'正面全景 · 白沙曲径',water:[.44,.51,.35],caustic:.55},
    {id:'mangrove',category:'ocean',name:'红树浅湾',note:'交错树根 · 热带浅湾',water:[.33,.62,.57],caustic:.6},
    {id:'cenote',category:'pond',name:'蓝洞秘潭',note:'青蓝清泉 · 石灰岩湾',water:[.21,.57,.66],caustic:.5},
    {id:'tidepool',category:'ocean',name:'潮汐岩湾',note:'海岸卵石 · 绯红海藻',water:[.4,.58,.54],caustic:.55},
    {id:'volcanic',category:'ocean',name:'火山黑沙',note:'墨色熔岩 · 荧绿水草',water:[.16,.24,.23],caustic:.3},
    {id:'ruins',category:'ocean',name:'失落古城',note:'水下遗迹 · 岁月沉砂',water:[.28,.51,.52],caustic:.45},
    {id:'sakura',category:'pond',name:'樱影浅池',note:'浅粉落樱 · 清澈石池',water:[.52,.58,.51],caustic:.45},
    {id:'autumn',category:'pond',name:'秋色溪湾',note:'红枫暖石 · 琥珀秋水',water:[.55,.44,.27],caustic:.5},
    {id:'pearl',category:'aquarium',fullTank:true,name:'珍珠白沙缸',note:'正面全景 · 清雅石景',water:[.48,.67,.65],caustic:.4},
    {id:'shipwreck',category:'aquarium',fullTank:true,name:'沉船探秘缸',note:'正面全景 · 绿意探秘',water:[.3,.47,.4],caustic:.4},
    {id:'crystal',category:'aquarium',fullTank:true,name:'琉璃蓝晶缸',note:'正面全景 · 通透蓝光',water:[.22,.57,.72],caustic:.45},
    {id:'pottery',category:'aquarium',fullTank:true,name:'陶罐古韵缸',note:'正面全景 · 自然水草',water:[.48,.47,.33],caustic:.35},
    {id:'seashell',category:'aquarium',fullTank:true,name:'贝壳海景缸',note:'正面全景 · 浅海微光',water:[.43,.67,.7],caustic:.5},
    {id:'glassgarden',category:'aquarium',fullTank:true,name:'全景水草缸',note:'正面全景 · 通透草缸',water:[.34,.52,.43],caustic:.15},
    {id:'reefroom',category:'aquarium',fullTank:true,name:'海洋珊瑚缸',note:'正面全景 · 缤纷珊瑚',water:[.16,.46,.65],caustic:.2},
    {id:'foresttank',category:'aquarium',fullTank:true,name:'沉木生态缸',note:'正面全景 · 雨林沉木',water:[.38,.38,.25],caustic:.1},
    {id:'neontank',category:'aquarium',fullTank:true,name:'霓虹观赏缸',note:'正面全景 · 蓝紫灯光',water:[.21,.22,.49],caustic:.08},
    {id:'rocktank',category:'aquarium',fullTank:true,name:'极简岩景缸',note:'正面全景 · 日式岩景',water:[.4,.58,.55],caustic:.12},
    {id:'bamboo',category:'pond',name:'竹影幽池',note:'竹影青石 · 翠水清幽',water:[0.34,0.5,0.41],caustic:0.45},
    {id:'iris',category:'pond',name:'鸢尾花池',note:'鸢尾临水 · 紫韵清波',water:[0.34,0.5,0.41],caustic:0.45},
    {id:'waterlily',category:'pond',name:'睡莲静湾',note:'白莲浮叶 · 静水微澜',water:[0.34,0.5,0.41],caustic:0.45},
    {id:'willow',category:'pond',name:'柳岸春池',note:'柳丝拂水 · 春日澄波',water:[0.34,0.5,0.41],caustic:0.45},
    {id:'maplepond',category:'pond',name:'青枫石潭',note:'青枫映水 · 山石清潭',water:[0.34,0.5,0.41],caustic:0.45},
    {id:'pebblepond',category:'pond',name:'五彩石池',note:'彩石铺底 · 清水见石',water:[0.34,0.5,0.41],caustic:0.45},
    {id:'fernpond',category:'pond',name:'蕨影苔池',note:'蕨叶青苔 · 林间浅池',water:[0.34,0.5,0.41],caustic:0.45},
    {id:'lotusbud',category:'pond',name:'粉荷初绽',note:'新荷粉蕊 · 夏日清池',water:[0.34,0.5,0.41],caustic:0.45},
    {id:'goldenpond',category:'pond',name:'金叶暖池',note:'金叶暖石 · 秋水柔光',water:[0.34,0.5,0.41],caustic:0.45},
    {id:'moonpond',category:'pond',name:'月色澄池',note:'蓝月银砂 · 夜池静谧',water:[0.34,0.5,0.41],caustic:0.45},
    {id:'springpond',category:'pond',name:'泉眼清池',note:'细砂泉石 · 澄碧见底',water:[0.34,0.5,0.41],caustic:0.45},
    {id:'reedpond',category:'pond',name:'芦苇浅塘',note:'细苇轻摇 · 碧水浅塘',water:[0.34,0.5,0.41],caustic:0.45},
    {id:'plumpond',category:'pond',name:'梅影寒池',note:'白梅映水 · 冬日清波',water:[0.34,0.5,0.41],caustic:0.45},
    {id:'copperpond',category:'pond',name:'红岩暖潭',note:'赭岩细砂 · 暖色山潭',water:[0.34,0.5,0.41],caustic:0.45},
    {id:'anemone',category:'ocean',name:'海葵花园',note:'柔彩海葵 · 浅海花境',water:[0.2,0.5,0.65],caustic:0.45},
    {id:'seagrass',category:'ocean',name:'海草原野',note:'海草成丛 · 碧海细砂',water:[0.2,0.5,0.65],caustic:0.45},
    {id:'bluecoral',category:'ocean',name:'蓝珊瑚湾',note:'蓝枝珊瑚 · 银砂浅湾',water:[0.2,0.5,0.65],caustic:0.45},
    {id:'pinkreef',category:'ocean',name:'玫瑰珊瑚礁',note:'玫瑰软珊瑚 · 柔粉海境',water:[0.2,0.5,0.65],caustic:0.45},
    {id:'seacave',category:'ocean',name:'海蚀岩洞',note:'岩洞蓝光 · 幽蓝秘境',water:[0.2,0.5,0.65],caustic:0.45},
    {id:'atoll',category:'ocean',name:'环礁白沙',note:'白沙环礁 · 青碧海水',water:[0.2,0.5,0.65],caustic:0.45},
    {id:'lavareef',category:'ocean',name:'熔岩海床',note:'黑岩蓝海 · 火山礁床',water:[0.2,0.5,0.65],caustic:0.45},
    {id:'sponge',category:'ocean',name:'海绵秘园',note:'金色海绵 · 斑斓海床',water:[0.2,0.5,0.65],caustic:0.45},
    {id:'fanreef',category:'ocean',name:'海扇幽谷',note:'紫扇轻展 · 深海幽谷',water:[0.2,0.5,0.65],caustic:0.45},
    {id:'ambersea',category:'ocean',name:'琥珀浅海',note:'金砂碧浪 · 暖阳浅海',water:[0.2,0.5,0.65],caustic:0.45},
    {id:'arcticsea',category:'ocean',name:'冰蓝海域',note:'冰蓝清水 · 冷色岩床',water:[0.2,0.5,0.65],caustic:0.45},
    {id:'paludarium',category:'aquarium',fullTank:true,name:'雨林瀑景缸',note:'正面全景 · 蕨林湿景',water:[0.32,0.49,0.43],caustic:0.15},
    {id:'pagodatank',category:'aquarium',fullTank:true,name:'禅塔庭院缸',note:'正面全景 · 禅意庭院',water:[0.32,0.49,0.43],caustic:0.15},
    {id:'redplanttank',category:'aquarium',fullTank:true,name:'红草花境缸',note:'正面全景 · 红草花境',water:[0.32,0.49,0.43],caustic:0.15},
    {id:'rivertank',category:'aquarium',fullTank:true,name:'溪流卵石缸',note:'正面全景 · 溪流石景',water:[0.32,0.49,0.43],caustic:0.15},
    {id:'terracetank',category:'aquarium',fullTank:true,name:'梯田山水缸',note:'正面全景 · 层叠山水',water:[0.32,0.49,0.43],caustic:0.15}
  ].map(t=>Object.freeze({...t,image:t.image||`assets/backgrounds/${t.id}.jpg`,thumbnail:t.id==='lotus'?'assets/pond.jpg':`assets/backgrounds/thumbs/${t.id}.jpg`,pond:!!t.pond}));
  const DEFAULT_ID='crystal';
  const byId=new Map(THEMES.map(t=>[t.id,t]));
  const get=id=>byId.get(id)||byId.get(DEFAULT_ID);
  const valid=id=>byId.has(id);
  // Preserve the user's pond preferences while hiding incompatible shore animals and weather underwater.
  const options=settings=>get(settings.background).pond?settings:{...settings,weather:'sunny',rainAmount:0,snowAmount:0,turtles:false,crabs:false,butterflies:false};
  const api={CATEGORIES,THEMES,DEFAULT_ID,get,valid,options};
  root.PondThemes=api;if(typeof module!=='undefined'&&module.exports)module.exports=api;
})(typeof window!=='undefined'?window:globalThis);
