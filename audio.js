// Pond soundscape, all synthesised with Web Audio: looping ambience, sparse zen instruments and water sounds
// for interactions. Nothing is downloaded; buffers are rendered in plain JS the first time they are needed.
(function (root) {
  'use strict';
  const TAU = Math.PI * 2;
  const rand = (a, b) => a + Math.random() * (b - a);
  const MUSIC_PRESETS = Object.freeze([
    {id:'guqin',name:'古琴'}, {id:'bowl',name:'颂钵'}, {id:'chimes',name:'风铃'},
    {id:'piano',name:'空灵钢琴'}, {id:'kalimba',name:'拇指琴'}, {id:'handpan',name:'手碟'},
    {id:'flute',name:'竹笛'}, {id:'pad',name:'氛围长音'}
  ].map(p=>Object.freeze(p)));
  const WATER_PRESETS = Object.freeze([
    {id:'stream',name:'溪流潺潺'}, {id:'spring',name:'山泉叮咚'}, {id:'cascade',name:'叠水瀑声'},
    {id:'lapping',name:'池水轻漾'}, {id:'bamboo',name:'竹筒惊鹿'}, {id:'ocean',name:'海浪轻涌'},
    {id:'bubbles',name:'水族气泡'}, {id:'fountain',name:'庭院喷泉'}, {id:'cave',name:'岩洞滴水'},
    {id:'underwater',name:'深水回响'}
  ].map(p=>Object.freeze(p)));
  const MUSIC = Object.freeze(MUSIC_PRESETS.map(p=>p.id));

  // ---------- Offline synthesis ----------
  const noise = n => { const d = new Float32Array(n); for (let i = 0; i < n; i++) d[i] = Math.random() * 2 - 1; return d; };
  // One-pole filter run over the buffer twice, so the loop point continues the filter state and has no seam.
  function onePole(data, cutoff, sr, high = false) {
    const a = Math.exp(-TAU * cutoff / sr); let y = 0;
    for (let pass = 0; pass < 2; pass++) for (let i = 0; i < data.length; i++) { const x = data[i]; y = (1 - a) * x + a * y; if (pass) data[i] = high ? x - y : y; }
    return data;
  }
  const band = (d, lo, hi, sr) => onePole(onePole(d, hi, sr), lo, sr, true);
  // A small air bubble closing at the surface: a sine whose pitch rises as it shrinks. Wraps around the loop.
  function bubble(L, R, sr, t0, f0, dur, amp, pan, rise) {
    const n = Math.floor(dur * sr * 3), start = Math.floor(t0 * sr), len = L.length, gl = Math.cos((pan + 1) * Math.PI / 4) * amp, gr = Math.sin((pan + 1) * Math.PI / 4) * amp;
    let ph = 0;
    for (let i = 0; i < n; i++) {
      const t = i / sr, f = f0 * (1 + rise * Math.min(1, t / dur)); ph += TAU * f / sr;
      const v = Math.sin(ph) * Math.min(1, t / .0012) * Math.exp(-t / (dur * .35)), k = (start + i) % len;
      L[k] += v * gl; R[k] += v * gr;
    }
  }
  function normalize(L, R, peak) { let m = 1e-6; for (let i = 0; i < L.length; i++) m = Math.max(m, Math.abs(L[i]), Math.abs(R[i])); const k = peak / m; for (let i = 0; i < L.length; i++) { L[i] *= k; R[i] *= k; } }
  const AMBIENT_SYNTH = {
    stream(sr) {
      const n = sr * 12, L = new Float32Array(n), R = new Float32Array(n);
      // Clear water droplets only: a continuous noise bed sounds like speaker hiss.
      for (let t = 0; t < 12; t += rand(.004, .045)) {
        const f0 = 320 * Math.pow(2, rand(0, 2.3)), gurgle = Math.random() < .05;
        const count = gurgle ? 4 + Math.floor(rand(0, 6)) : 1;
        for (let k = 0; k < count; k++) bubble(L, R, sr, t + k * rand(.015, .04), f0 * rand(.85, 1.2), 14 / f0 + rand(.004, .014), .22 * Math.pow(Math.random(), 2.2), rand(-.8, .8), rand(.25, 1.1));
      }
      normalize(L, R, .8); return [L, R];
    },
    // Rain on the pond: individual drops only; density sets light or heavy.
    rain(sr, density) {
      const n = sr * 10, L = new Float32Array(n), R = new Float32Array(n);
      const gap = .025 - .021 * density;
      for (let t = 0; t < 10; t += rand(gap * .2, gap)) {
        const f0 = 900 * Math.pow(2, rand(0, 2.2));
        bubble(L, R, sr, t, f0, rand(.003, .008), .09 * Math.pow(Math.random(), 1.6), rand(-.9, .9), rand(0, .3));
        if (Math.random() < .08) { const f1 = 500 * Math.pow(2, rand(0, 1.6)); bubble(L, R, sr, t, f1, 12 / f1 + .01, .14 * Math.random(), rand(-.8, .8), rand(.5, 1.2)); }
      }
      normalize(L, R, .45 + .3 * density); return [L, R];
    },
    night(sr) {
      const n = sr * 8, L = new Float32Array(n), R = new Float32Array(n);
      // Crickets: pulses of a pure tone grouped in chirps, each insect with its own pitch, rhythm and place.
      for (let c = 0; c < 4; c++) {
        const f = rand(3900, 5100), per = 8 / Math.round(8 / rand(.5, .95)), pulses = 3 + (c % 2), amp = rand(.05, .11), pan = rand(-.85, .85), off = rand(0, per);
        const gl = Math.cos((pan + 1) * Math.PI / 4) * amp, gr = Math.sin((pan + 1) * Math.PI / 4) * amp;
        for (let t0 = off; t0 < 8 + per; t0 += per) for (let p = 0; p < pulses; p++) {
          const s = Math.floor((t0 + p * .03) * sr), m = Math.floor(.016 * sr);
          for (let i = 0; i < m; i++) { const env = Math.sin(Math.PI * i / m) ** 2, v = Math.sin(TAU * f * (s + i) / sr) * env, k = (s + i) % n; L[k] += v * gl; R[k] += v * gr; }
        }
      }
      normalize(L, R, .7); return [L, R];
    },
    // A mountain spring: clear drops ringing in a rocky basin without a noise bed.
    spring(sr) {
      const n = sr * 10, L = new Float32Array(n), R = new Float32Array(n);
      for (let t = 0; t < 10; t += rand(.07, .45)) {
        const f0 = 850 * Math.pow(2, rand(0, 1.5)), amp = rand(.12, .3), pan = rand(-.6, .6), dur = 14 / f0 + .02;
        bubble(L, R, sr, t, f0, dur, amp, pan, rand(.6, 1.4)); bubble(L, R, sr, t + .09, f0, dur, amp * .3, -pan, rand(.6, 1.4));
      }
      normalize(L, R, .7); return [L, R];
    },
    // Water tumbling over a little ledge of stones: fuller, brighter and busy with bubbles.
    cascade(sr) {
      const n = sr * 12, L = new Float32Array(n), R = new Float32Array(n);
      for (let t = 0; t < 12; t += rand(.002, .012)) { const f0 = 380 * Math.pow(2, rand(0, 2.4)); bubble(L, R, sr, t, f0, 12 / f0 + .005, .1 * Math.pow(Math.random(), 1.8), rand(-.9, .9), rand(.3, 1)); }
      normalize(L, R, .75); return [L, R];
    },
    // Still pond water lapping at the stones: slow swells with a soft plop at each.
    lapping(sr) {
      const n = sr * 12, L = new Float32Array(n), R = new Float32Array(n), laps = [];
      for (let t = rand(0, .5); t < 12; t += rand(1.5, 3)) laps.push([t, rand(.6, 1), rand(-.6, .6)]);
      for (const [t0, a, pan] of laps) for (let k = 0; k < 3; k++) { const f0 = rand(260, 620); bubble(L, R, sr, t0 + .25 + k * rand(.05, .2), f0, 14 / f0 + .03, .18 * a * rand(.4, 1), pan, rand(.3, .8)); }
      normalize(L, R, .6); return [L, R];
    },
    // Low bubbling swells that rise and retreat without broadband surf hiss.
    ocean(sr) {
      const n=sr*16,L=new Float32Array(n),R=new Float32Array(n);
      // Swelling clusters of low water bubbles instead of a continuous surf-noise bed.
      for (const pan of [-.7, .7]) for (let t = 0; t < 16; t += rand(.045, .14)) {
        const swell = .04 + .96 * (.5 + .5 * Math.sin(TAU * 2 * t / 16 + pan)) ** 3;
        bubble(L, R, sr, t, rand(90, 320), rand(.08, .18), .12 * swell, pan, rand(.2, .6));
      }
      normalize(L,R,.65);return [L,R];
    },
    // Rounded air bubbles rising in small clusters through an aquarium.
    bubbles(sr) {
      const n=sr*12,L=new Float32Array(n),R=new Float32Array(n);
      for(let t=0;t<12;t+=rand(.3,.85)){
        const pan=rand(-.7,.7),f=rand(170,500);
        for(let k=0;k<3+Math.floor(rand(0,5));k++)bubble(L,R,sr,t+k*.065,f*rand(.85,1.4),rand(.06,.14),rand(.1,.26),pan,rand(.8,2.2));
      }
      normalize(L,R,.65);return [L,R];
    },
    // Water droplets falling into a basin, with separate large splashes.
    fountain(sr) {
      const n=sr*12,L=new Float32Array(n),R=new Float32Array(n);
      for(let t=0;t<12;t+=rand(.025,.085))bubble(L,R,sr,t,rand(550,1800),rand(.018,.045),rand(.06,.15),rand(-.8,.8),rand(.4,1.3));
      for(let t=.4;t<12;t+=rand(.5,1))bubble(L,R,sr,t,rand(200,400),.09,.13,rand(-.6,.6),.6);
      normalize(L,R,.65);return [L,R];
    },
    // Sparse drips and increasingly distant reflections in a stone cave.
    cave(sr) {
      const n=sr*14,L=new Float32Array(n),R=new Float32Array(n);
      for(let t=.2;t<14;t+=rand(.7,1.8)){
        const f=rand(550,1200),pan=rand(-.5,.5),amp=rand(.18,.3);
        for(const [delay,gain] of [[0,1],[.18,.36],[.46,.17],[.84,.07]])bubble(L,R,sr,t+delay,f,.055,amp*gain,delay?-pan:pan,.8);
      }
      normalize(L,R,.6);return [L,R];
    },
    // Soft, low-pitched distant bubbles with quiet water between them.
    underwater(sr) {
      const n=sr*16,L=new Float32Array(n),R=new Float32Array(n);
      for(let t=1;t<16;t+=rand(1.4,3.2))bubble(L,R,sr,t,rand(130,300),.14,.06,rand(-.8,.8),.3);
      normalize(L,R,.55);return [L,R];
    },
    // The thin stream feeding a bamboo spout (竹筒惊鹿), punctuated by live knocks.
    trickle(sr) {
      const n = sr * 10, L = new Float32Array(n), R = new Float32Array(n);
      for (let t = 0; t < 10; t += rand(.02, .09)) { const f0 = 1200 * Math.pow(2, rand(0, 1.3)); bubble(L, R, sr, t, f0, 10 / f0 + .004, .08 * Math.random(), rand(-.4, .1), rand(.4, 1)); }
      normalize(L, R, .5); return [L, R];
    }
  };
  const WATERS = Object.freeze(WATER_PRESETS.map(p=>p.id));
  // Keep the body of flowing water in the low/mid band. Four low-pass stages
  // remove the bright noise tail that reads as hiss on a phone speaker.
  const WATER_MIX = {
    stream:     {flow:[130,1050,.085], cycles:3, floor:.5, cutoff:2300, rms:.14, drops:.65},
    spring:     {flow:[240,1200,.045], cycles:7, floor:.1, cutoff:2800, rms:.11, drops:.85},
    cascade:    {flow:[100,1450,.13], cycles:2, floor:.65, cutoff:2200, rms:.17, drops:.5},
    lapping:    {flow:[100,680,.11], cycles:6, floor:.03, cutoff:1600, rms:.12, drops:.65},
    ocean:      {flow:[80,950,.18], cycles:2, floor:.02, cutoff:1600, rms:.16, drops:.4},
    bubbles:    {flow:[130,460,.025], cycles:4, floor:.3, cutoff:1900, rms:.10, drops:.8},
    fountain:   {flow:[230,1400,.10], cycles:4, floor:.5, cutoff:2500, rms:.15, drops:.65},
    cave:       {flow:null, cycles:1, floor:0, cutoff:2800, rms:.07, drops:1},
    underwater: {flow:[80,450,.11], cycles:2, floor:.6, cutoff:1100, rms:.12, drops:.5},
    bamboo:     {flow:[260,1000,.055], cycles:11, floor:.12, cutoff:2400, rms:.11, drops:.8}
  };
  function renderWater(id,sr=22050){
    const kind=WATERS.includes(id)?id:'bubbles',profile=WATER_MIX[kind];
    const [L,R]=AMBIENT_SYNTH[kind==='bamboo'?'trickle':kind](sr),n=L.length;
    for(let i=0;i<n;i++){L[i]*=profile.drops;R[i]*=profile.drops;}
    if(profile.flow){
      const [lo,hi,level]=profile.flow;
      for(const pan of [-.6,.6]){
        const flow=band(noise(n),lo,hi,sr);
        for(let pass=0;pass<3;pass++)onePole(flow,hi,sr);
        let energy=0;for(const value of flow)energy+=value*value;
        const gain=level/Math.max(1e-6,Math.sqrt(energy/n));
        const gl=Math.cos((pan+1)*Math.PI/4)*gain,gr=Math.sin((pan+1)*Math.PI/4)*gain;
        for(let i=0;i<n;i++){
          const wave=(.5+.5*Math.sin(TAU*profile.cycles*i/n+pan))**2;
          const value=flow[i]*(profile.floor+(1-profile.floor)*wave);
          L[i]+=value*gl;R[i]+=value*gr;
        }
      }
    }
    const cutoff=Math.min(profile.cutoff,sr*.4);
    for(const channel of [L,R])for(let pass=0;pass<3;pass++)onePole(channel,cutoff,sr);
    let energy=0;
    for(let i=0;i<n;i++)energy+=L[i]*L[i]+R[i]*R[i];
    // Sparse peaks must not force the whole water track down to near silence.
    // Smooth saturation retains the quiet gaps and leaves headroom for music/SFX.
    const gain=profile.rms/Math.max(1e-6,Math.sqrt(energy/(2*n)));
    for(const channel of [L,R]){
      for(let i=0;i<n;i++)channel[i]=.8*Math.tanh(channel[i]*gain/.8);
      onePole(channel,cutoff,sr);
    }
    return [L,R];
  }
  // Loops for the weather of the moment; birds, frogs, drops and thunder are added as live events.
  // Weather loops carry no water or wind (those belong to the water setting): rain on the pond, or insects at night.
  function weatherLayers({ weather, night, rain }) {
    if (weather === 'rain') return { rainLight: .95 - .6 * rain, rainHeavy: .15 + .85 * rain };
    return night && weather !== 'snow' ? { night: .9 } : {};
  }

  // Plucked string (Karplus–Strong) with a soft, woody excitation: our guqin.
  function pluck(sr, freq, dur) {
    const n = Math.floor(sr * dur), out = new Float32Array(n), N = Math.max(2, Math.round(sr / freq)), buf = new Float32Array(N);
    let lp = 0; for (let i = 0; i < N; i++) { lp += (Math.random() * 2 - 1 - lp) * .45; buf[i] = lp * (1 - i / N * .3); }
    const decay = Math.pow(.001, 1 / (Math.max(3, 9 - freq / 60) * freq));
    let idx = 0, body = 0;
    for (let i = 0; i < n; i++) {
      const k = (idx + 1) % N, v = buf[idx];
      buf[idx] = decay * (buf[idx] * .52 + buf[k] * .48); idx = k;
      body += (v - body) * .35;
      out[i] = (v * .55 + body * .6) * Math.min(1, i / (sr * .003)) * Math.min(1, (n - i) / (sr * .3));
    }
    return out;
  }
  // Inharmonic partials, each split in two so the pair beats slowly: a struck bowl or a chime tube.
  function struck(sr, f0, dur, partials, strike) {
    const n = Math.floor(sr * dur), out = new Float32Array(n);
    for (const [ratio, amp, decay, beat] of partials) {
      const f = f0 * ratio; if (f > sr * .45) continue;
      for (const s of [-1, 1]) { const w = TAU * (f + s * beat / 2) / sr, ph = Math.random() * TAU; for (let i = 0; i < n; i++) out[i] += Math.sin(w * i + ph) * amp * .5 * Math.exp(-i / sr / decay); }
    }
    const m = Math.floor(sr * .02), hit = band(noise(m), f0, f0 * 6, sr);
    for (let i = 0; i < m; i++) out[i] += hit[i] * strike * (1 - i / m);
    let peak = 1e-6; for (let i = 0; i < n; i++) { out[i] *= Math.min(1, i / (sr * .004)) * Math.min(1, (n - i) / (sr * .5)); peak = Math.max(peak, Math.abs(out[i])); }
    for (let i = 0; i < n; i++) out[i] *= .8 / peak;
    return out;
  }
  const GUQIN = [130.81, 146.83, 174.61, 196, 220, 261.63, 293.66, 349.23, 392, 440];
  const BOWLS = [146.83, 196, 261.63];
  const TUBES = [523.25, 587.33, 659.25, 783.99, 880];
  const VOICES = {
    piano:{duration:6,gain:.58,phrase:[3,6],gap:[1,2],pause:[4,8],octave:1},
    kalimba:{duration:4,gain:.48,phrase:[4,8],gap:[.4,.9],pause:[3,7],octave:2},
    handpan:{duration:7,gain:.52,phrase:[3,6],gap:[.8,1.7],pause:[4,9],octave:1},
    flute:{duration:4.5,gain:.38,phrase:[2,4],gap:[2.2,3.8],pause:[5,10],octave:2},
    pad:{duration:12,gain:.3,phrase:[1,2],gap:[8,12],pause:[8,13],octave:.5}
  };
  function renderMusicNote(kind,sr,freq) {
    const profile=VOICES[kind];if(!profile)throw Error('Unknown music voice: '+kind);
    let out;
    if(kind==='piano')out=struck(sr,freq,profile.duration,[[1,1,2.8,0],[2.002,.38,1.5,.2],[3.01,.16,.9,.3],[4.02,.06,.5,.5]],.04);
    else if(kind==='kalimba'){
      out=struck(sr,freq,profile.duration,[[1,1,1.8,.1],[2.76,.32,.6,.4],[5.4,.1,.25,.7]],.08);
      const wood=pluck(sr,freq,profile.duration);for(let i=0;i<out.length;i++)out[i]=out[i]*.8+wood[i]*.25;
    }else if(kind==='handpan')out=struck(sr,freq,profile.duration,[[1,1,3.5,.2],[2,.5,2.4,.35],[3,.28,1.6,.6],[4.06,.08,.7,1]],.06);
    else {
      const n=Math.floor(sr*profile.duration);out=new Float32Array(n);
      const breath=kind==='flute'?band(noise(n),800,Math.min(4500,sr*.44),sr):null;
      for(let i=0;i<n;i++){
        const t=i/sr;
        if(kind==='flute'){
          const phase=TAU*freq*t+.13*Math.sin(TAU*5.1*t)*Math.min(1,t/.8);
          const env=Math.min(1,t/.22)*Math.min(1,(profile.duration-t)/.7)*Math.exp(-t/7);
          out[i]=(Math.sin(phase)+.2*Math.sin(phase*2)+.06*Math.sin(phase*3)+breath[i]*.12)*env;
        }else {
          const env=Math.sin(Math.PI*t/profile.duration)**2;
          out[i]=(Math.sin(TAU*freq*t)*.65+Math.sin(TAU*(freq*1.5+.25)*t)*.23+Math.sin(TAU*(freq*2-.18)*t)*.12)*env;
        }
      }
    }
    let peak=1e-6;for(const sample of out)peak=Math.max(peak,Math.abs(sample));
    const gain=.72/peak;for(let i=0;i<out.length;i++)out[i]*=gain;
    return out;
  }

  const unit = v => Math.max(0, Math.min(1, Number(v)));
  class PondAudio {
    constructor() {
      this.active = false; this.context = null; this.layers = {}; this.buffers = {}; this.timer = 0; this.next = 0; this.events = {};
      this.musicVoices = new Set();
      this.opts = { water: true, waterType: 'bubbles', waterVol: .6, weatherSound: true, weatherVol: .6, music: 'guqin', musicVol: .5, sfx: true, volume: .7 };
      this.scene = { weather: 'sunny', night: false, rain: .5 };
    }
    configure(settings) {
      const vol = (v, d) => Number.isFinite(Number(v)) ? unit(v) : d;
      const previousMusic=this.opts.music;
      this.opts = { water: settings.water !== false, waterType: WATERS.includes(settings.waterType) ? settings.waterType : 'bubbles', waterVol: vol(settings.waterVol, .6), weatherSound: settings.weatherSound !== false, weatherVol: vol(settings.weatherVol, .6), music: MUSIC.includes(settings.music) ? settings.music : 'guqin', musicVol: vol(settings.musicVol, .5), sfx: settings.sfx !== false, volume: vol(settings.volume, .7) };
      this.scene = { weather: settings.weather, night: !!settings.night, rain: vol(settings.rainAmount, .5) };
      if (!this.context) return;
      const now = this.context.currentTime, o = this.opts;
      this.master.gain.setTargetAtTime(this.active?o.volume:0, now, .1);
      this.waterBus.gain.setTargetAtTime(o.water ? o.waterVol * .7 : 0, now, .3);
      this.weatherBus.gain.setTargetAtTime(o.weatherSound ? o.weatherVol * .75 : 0, now, .3);
      this.musicBus.gain.setTargetAtTime(o.musicVol * .9, now, .3);
      if(previousMusic!==o.music){this.fadeMusic(now);this.next=now+.25;this.phrase=0;}
      if (this.active) this.refresh();
    }
    setup() {
      const ctx = this.context = new (window.AudioContext || window.webkitAudioContext)();
      this.master = ctx.createGain(); this.master.gain.value = this.opts.volume;
      const comp = ctx.createDynamicsCompressor(); comp.threshold.value = -14; comp.ratio.value = 3;
      this.master.connect(comp).connect(ctx.destination);
      // A soft hall for the instruments: decaying stereo noise, darker as it fades.
      const len = Math.floor(ctx.sampleRate * 3.6), ir = ctx.createBuffer(2, len, ctx.sampleRate);
      for (let ch = 0; ch < 2; ch++) { const d = ir.getChannelData(ch); let y = 0; for (let i = 0; i < len; i++) { const t = i / len, a = .2 + .75 * t; y = (1 - a) * (Math.random() * 2 - 1) + a * y; d[i] = y * Math.pow(1 - t, 2.2) * (i < 200 ? i / 200 : 1); } }
      this.reverb = ctx.createConvolver(); this.reverb.buffer = ir;
      const wet = ctx.createGain(); wet.gain.value = .55; this.reverb.connect(wet).connect(this.master);
      const bus = (verb) => { const g = ctx.createGain(); g.gain.value = 0; g.connect(this.master); if (verb) { const v = ctx.createGain(); v.gain.value = verb; g.connect(v).connect(this.reverb); } return g; };
      this.waterBus = bus(0); this.weatherBus = bus(.18); this.musicBus = bus(1); this.sfxBus = bus(.12); this.sfxBus.gain.value = .8;
      this.configure({ ...this.opts, ...this.scene, rainAmount: this.scene.rain });
    }
    buffer(name, make) {
      if (!this.buffers[name]) { const [sr, chans] = make(), b = this.context.createBuffer(chans.length, chans[0].length, sr); chans.forEach((d, i) => b.copyToChannel(d, i)); this.buffers[name] = b; }
      return this.buffers[name];
    }
    loopBuffer(name) {
      const sr = name.startsWith('rain') ? 32000 : 22050;
      return this.buffer(name, () => [sr, name === 'rainLight' ? AMBIENT_SYNTH.rain(sr, .25) : name === 'rainHeavy' ? AMBIENT_SYNTH.rain(sr, 1) : name === 'night' ? AMBIENT_SYNTH.night(sr) : renderWater(name === 'trickle' ? 'bamboo' : name, sr)]);
    }
    // Fade each loop toward its target level; loops that fall silent are stopped.
    refresh() {
      const ctx = this.context, now = ctx.currentTime, want = {};
      if (this.active) { want[this.opts.waterType === 'bamboo' ? 'trickle' : this.opts.waterType] = { level: 1, bus: this.waterBus }; for (const [k, v] of Object.entries(weatherLayers(this.scene))) want[k] = { level: v, bus: this.weatherBus }; }
      for (const name of new Set([...Object.keys(this.layers), ...Object.keys(want)])) {
        let layer = this.layers[name];
        if (!layer && want[name]) {
          const src = ctx.createBufferSource(), gain = ctx.createGain(); src.buffer = this.loopBuffer(name); src.loop = true; gain.gain.value = 0;
          src.connect(gain).connect(want[name].bus); src.start(now, Math.random() * src.buffer.duration); layer = this.layers[name] = { src, gain };
        }
        if (!layer) continue;
        const level = want[name] ? want[name].level : 0; layer.gain.gain.cancelScheduledValues(now); layer.gain.gain.setTargetAtTime(level, now, 1.2);
        if (!level) { const l = layer; delete this.layers[name]; setTimeout(() => { try { l.src.stop(); } catch {} }, 6000); }
      }
      clearInterval(this.timer); this.timer = 0;
      if (this.active) { this.next = Math.max(this.next, now + .25); this.phrase = 0; this.timer = setInterval(() => { this.schedule(); this.weatherEvents(); this.waterEvents(); }, 250);this.schedule(); }
    }
    trackMusic(src,gain,pan) {
      const voice={src,gain};this.musicVoices.add(voice);
      src.onended=()=>{this.musicVoices.delete(voice);src.disconnect();gain.disconnect();if(pan)pan.disconnect();};
    }
    fadeMusic(now) {
      for(const {src,gain} of this.musicVoices){gain.gain.cancelScheduledValues(now);gain.gain.setTargetAtTime(0,now,.1);try{src.stop(now+.5);}catch{}}
      this.musicVoices.clear();
    }
    play(buf, when, gain, rate = 1, pan = 0, bus = this.musicBus) {
      const ctx = this.context, src = ctx.createBufferSource(), g = ctx.createGain(), p = ctx.createStereoPanner ? ctx.createStereoPanner() : null;
      src.buffer = buf; src.playbackRate.value = rate; g.gain.value = gain;
      if (p) { p.pan.value = pan; src.connect(g).connect(p).connect(bus); } else src.connect(g).connect(bus);
      if(bus===this.musicBus)this.trackMusic(src,g,p);
      src.start(when); return src;
    }
    // Look-ahead scheduler for the sparse instrument lines.
    schedule() {
      const ctx = this.context; if (!this.active || !ctx || ctx.state !== 'running' || this.opts.musicVol<=0) return;
      if (this.next < ctx.currentTime - .5) this.next = ctx.currentTime + rand(.5, 2);
      while (this.next < ctx.currentTime + 1.2) {
        const t = this.next, m = this.opts.music;
        if (m === 'guqin') this.guqin(t);
        else if (m === 'bowl') { const i = Math.floor(rand(0, BOWLS.length)); this.play(this.buffer(`bowl${i}`, () => [44100, [struck(44100, BOWLS[i], 16, [[1, 1, 9, .9], [2.71, .45, 5.5, 1.6], [5.2, .2, 3, 2.3], [8.4, .08, 1.8, 3]], .15)]]), t, rand(.7, .95), 1, rand(-.3, .3)); this.next = t + rand(13, 24); }
        else if(m==='chimes') { const strikes = 2 + Math.floor(rand(0, 6)); let s = t; for (let k = 0; k < strikes; k++) { const i = Math.floor(rand(0, TUBES.length)); this.play(this.buffer(`tube${i}`, () => [44100, [struck(44100, TUBES[i], 6, [[1, .9, 3.2, .4], [2.756, .5, 1.8, .9], [5.404, .25, .9, 1.4]], .35)]]), s, rand(.18, .45), 1, rand(-.7, .7)); s += rand(.08, .45); } this.next = s + rand(6, 16); }
        else this.instrument(t,m);
      }
    }
    instrument(t,kind) {
      const p=VOICES[kind];
      if(!this.phrase){this.phrase=Math.floor(rand(...p.phrase));this.degree=Math.floor(rand(1,7));}
      this.degree=Math.max(0,Math.min(GUQIN.length-1,this.degree+[-1,0,1,2][Math.floor(rand(0,4))]));
      const i=this.degree,freq=GUQIN[i]*p.octave;
      this.play(this.buffer(`${kind}${i}`,()=>[44100,[renderMusicNote(kind,44100,freq)]]),t,p.gain*rand(.8,1),1,rand(-.35,.35));
      this.phrase--;this.next=t+rand(...(this.phrase?p.gap:p.pause));
    }
    // Pentatonic phrases wandering by small steps, with the odd slide, vibrato or harmonic.
    guqin(t) {
      if (!this.phrase) { this.phrase = 3 + Math.floor(rand(0, 5)); this.degree = Math.floor(rand(2, 8)); }
      this.degree = Math.max(0, Math.min(GUQIN.length - 1, this.degree + [-2, -1, -1, 0, 1, 1, 2][Math.floor(rand(0, 7))]));
      const i = this.degree, note = this.buffer(`qin${i}`, () => [44100, [pluck(44100, GUQIN[i], 5)]]), roll = Math.random();
      if (roll < .12) {
        // Harmonic (泛音): a clear bell tone an octave or two above.
        const ctx = this.context, o = ctx.createOscillator(), g = ctx.createGain(); o.frequency.value = GUQIN[i] * (Math.random() < .5 ? 2 : 4); g.gain.setValueAtTime(0, t); g.gain.linearRampToValueAtTime(.16, t + .01); g.gain.exponentialRampToValueAtTime(.001, t + 2.6);
        o.connect(g).connect(this.musicBus);this.trackMusic(o,g); o.start(t); o.stop(t + 2.7);
      } else {
        const src = this.play(note, t, rand(.5, .85), 1, rand(-.25, .25));
        if (roll > .8 && i > 0) { src.playbackRate.setValueAtTime(GUQIN[i - 1] / GUQIN[i], t); src.playbackRate.linearRampToValueAtTime(1, t + .28); }
        else if (roll > .65) { for (let k = 0; k < 6; k++) src.playbackRate.setValueAtTime(1 + (k % 2 ? .006 : -.006), t + .35 + k * .16); src.playbackRate.setValueAtTime(1, t + 1.3); }
      }
      this.phrase--;
      this.next = t + (this.phrase ? (Math.random() < .15 ? .18 : rand(.5, 1.4)) : rand(4.5, 10));
    }
    // Live sounds of the weather: raindrops falling into the pond, birds by day, frogs by night.
    // Thunder is not scheduled here: it follows the lightning the pond draws (see thunderAfter).
    weatherEvents() {
      const ctx = this.context; if (!ctx || ctx.state !== 'running' || !this.opts.weatherSound) return;
      const now = ctx.currentTime, { weather, night, rain } = this.scene, e = this.events, due = (k, gap) => { if (!(e[k] > now - 1)) e[k] = now + gap(); return e[k] < now + .5; };
      if (weather === 'rain') {
        while (due('drop', () => rand(0, .3))) { this.raindrop(e.drop); e.drop += -Math.log(1 - Math.random()) / (2 + 14 * rain); }
      } else if (weather === 'snow') {
        if (due('crow', () => rand(6, 18))) { this.crow(e.crow); e.crow += rand(25, 60); }
      } else if (night) {
        if (due('frog', () => rand(1, 5))) { this.frog(e.frog); e.frog += rand(3, 11); }
      } else {
        if (due('bird', () => rand(1, 4))) { this.bird(e.bird); e.bird += weather === 'sunny' ? rand(3, 9) : rand(9, 22); }
        if (weather === 'sunny' && due('dove', () => rand(8, 20))) { this.dove(e.dove); e.dove += rand(22, 45); }
        if (weather === 'cloudy' && due('cuckoo', () => rand(6, 16))) { this.cuckoo(e.cuckoo); e.cuckoo += rand(20, 40); }
      }
    }
    // The bamboo spout fills, tips and knocks on its stone (shishi-odoshi), spilling its water.
    waterEvents() {
      const ctx = this.context; if (!ctx || ctx.state !== 'running' || !this.opts.water || this.opts.waterType !== 'bamboo') return;
      const now = ctx.currentTime, e = this.events;
      if (!(e.knock > now - 1)) e.knock = now + rand(3, 8);
      if (e.knock < now + .5) { this.knock(e.knock); e.knock += rand(16, 30); }
    }
    knock(t) {
      this.tone(t, 520, 470, .16, .32, .15, this.waterBus, 'sine', .001); this.tone(t, 1380, 1250, .06, .12, .15, this.waterBus, 'triangle', .001);
      this.tone(t + .55, 560, 500, .1, .1, .15, this.waterBus, 'sine', .001);
      for (let k = 0; k < 5; k++) { const f0 = rand(500, 1100); this.tone(t + .1 + k * rand(.05, .12), f0, f0 * 1.8, .06, .1, rand(-.2, .4), this.waterBus, 'sine', .002); }
    }
    // A cuckoo far off on a grey day: 布谷, 布谷.
    cuckoo(t) { const f = rand(620, 700), pan = rand(-.8, .8); for (let k = 0; k < 2 + Math.floor(rand(0, 2)); k++) { this.tone(t + k * .9, f, f * .97, .28, .06, pan, this.weatherBus, 'sine', .03); this.tone(t + k * .9 + .32, f * .8, f * .77, .36, .055, pan, this.weatherBus, 'sine', .03); } }
    // Crows calling across a snowy field.
    crow(t) {
      const ctx = this.context, pan = rand(-.8, .8);
      for (let k = 0; k < 2 + Math.floor(rand(0, 2)); k++) {
        const s = t + k * rand(.45, .7), o = ctx.createOscillator(), bp = ctx.createBiquadFilter(), g = ctx.createGain(), p = ctx.createStereoPanner(), f = rand(420, 520);
        o.type = 'sawtooth'; o.frequency.setValueAtTime(f, s); o.frequency.linearRampToValueAtTime(f * .8, s + .3); bp.type = 'bandpass'; bp.frequency.value = 1300; bp.Q.value = 1.6; p.pan.value = pan;
        g.gain.setValueAtTime(0, s); g.gain.linearRampToValueAtTime(.05, s + .04); g.gain.exponentialRampToValueAtTime(.001, s + .34);
        o.connect(bp).connect(g).connect(p).connect(this.weatherBus); o.start(s); o.stop(s + .36);
      }
    }
    tone(t, f0, f1, dur, gain, pan, bus = this.weatherBus, type = 'sine', attack = .008) {
      const ctx = this.context, o = ctx.createOscillator(), g = ctx.createGain(), p = ctx.createStereoPanner();
      o.type = type; o.frequency.setValueAtTime(f0, t); o.frequency.exponentialRampToValueAtTime(f1, t + dur);
      g.gain.setValueAtTime(0, t); g.gain.linearRampToValueAtTime(gain, t + attack); g.gain.exponentialRampToValueAtTime(.0003, t + dur);
      p.pan.value = pan; o.connect(g).connect(p).connect(bus); o.start(t); o.stop(t + dur + .02);
    }
    raindrop(t) { const f = rand(650, 1700); this.tone(t, f, f * rand(1.5, 2.3), rand(.035, .07), rand(.03, .09) * (.6 + .5 * this.scene.rain), rand(-.9, .9), this.weatherBus, 'sine', .002); }
    // Thunder rolling in `delay` seconds after a flash of lightning seen over the pond.
    thunderAfter(delay, strength = 1) {
      const ctx = this.context; if (!ctx || ctx.state !== 'running' || !this.active || !this.opts.weatherSound) return;
      this.thunder(ctx.currentTime + delay, strength);
    }
    thunder(t, strength = 1) {
      const ctx = this.context, src = ctx.createBufferSource(), f = ctx.createBiquadFilter(), g = ctx.createGain();
      src.buffer = this.buffer('rumble', () => { const sr = 11025, d = noise(sr * 7); let y = 0; for (let i = 0; i < d.length; i++) { y = y * .985 + d[i] * .15; d[i] = y; } return [sr, [d]]; });
      f.type = 'lowpass'; f.frequency.value = 160; g.gain.setValueAtTime(0, t); g.gain.linearRampToValueAtTime(.55 * (.6 + .4 * strength), t + rand(.8, 2)); g.gain.exponentialRampToValueAtTime(.001, t + 6.5);
      src.connect(f).connect(g).connect(this.weatherBus); src.start(t); src.stop(t + 7);
    }
    // Songbirds: a run of rising chirps, a two-note whistle or a quick trill, somewhere in the trees.
    bird(t) {
      const kind = Math.floor(rand(0, 3)), pan = rand(-.85, .85), gain = rand(.03, .07);
      if (kind === 0) { const f = rand(3200, 4300); let s = t; for (let k = 3 + Math.floor(rand(0, 4)); k > 0; k--) { this.tone(s, f * rand(.92, 1.06), f * rand(1.2, 1.38), rand(.05, .08), gain, pan); s += rand(.09, .15); } }
      else if (kind === 1) { const f = rand(1700, 2300); this.tone(t, f, f * 1.12, .22, gain * 1.2, pan); this.tone(t + .29, f * 1.22, f * .95, .3, gain * 1.2, pan); }
      else { const f = rand(4300, 5300); for (let k = 0; k < 10; k++) this.tone(t + k * .045, f, f * .84, .035, gain * .8, pan); }
    }
    // A turtle dove somewhere off: coo, COO, coo-coo.
    dove(t) { const f = rand(390, 450), pan = rand(-.7, .7); for (const [dt, len, amp] of [[0, .32, .6], [.44, .5, 1], [1.05, .33, .6], [1.46, .36, .5]]) this.tone(t + dt, f * 1.05, f * .86, len, .05 * amp, pan, this.weatherBus, 'sine', .07); }
    // A frog: a burst of buzzy pulses through a throat-like resonance, sometimes answered twice.
    frog(t) {
      const ctx = this.context, f = rand(170, 300), rate = rand(18, 28), pan = rand(-.85, .85), gain = rand(.05, .09);
      for (let rep = 0, s = t; rep < 1 + Math.floor(rand(0, 3)); rep++, s += rand(.5, .9)) {
        const o = ctx.createOscillator(), bp = ctx.createBiquadFilter(), g = ctx.createGain(), p = ctx.createStereoPanner(), pulses = 5 + Math.floor(rand(0, 6));
        o.type = 'sawtooth'; o.frequency.value = f; bp.type = 'bandpass'; bp.frequency.value = f * 3.2; bp.Q.value = 3; p.pan.value = pan; g.gain.value = 0;
        for (let k = 0; k < pulses; k++) { const a = s + k / rate; g.gain.setValueAtTime(0, a); g.gain.linearRampToValueAtTime(gain, a + .006); g.gain.linearRampToValueAtTime(0, a + .75 / rate); }
        o.connect(bp).connect(g).connect(p).connect(this.weatherBus); o.start(s); o.stop(s + pulses / rate + .05);
      }
    }
    // Switch the sound to a known state rather than flipping it, so pages can follow one shared setting.
    async setActive(on) {
      const next = !!on;
      if (next) { if (!this.context) this.setup(); }
      else if (!this.context) { this.active = false; return this.active; }
      this.active = next;
      if (this.active) await this.context.resume();
      const now=this.context.currentTime;
      this.master.gain.cancelScheduledValues(now);this.master.gain.setTargetAtTime(this.active?this.opts.volume:0,now,.08);
      if(this.active){this.next=now+.25;this.phrase=0;}else this.fadeMusic(now);
      this.refresh();
      if (!this.active) setTimeout(() => { if (!this.active) this.context.suspend(); }, 2500);
      return this.active;
    }
    async toggle() {
      return this.setActive(!this.active);
    }
    ok() { return this.context && this.context.state === 'running' && this.active && this.opts.sfx; }
    // Food scattering on the surface: a few small drops with a hiss of spray.
    plop() {
      if (!this.ok()) return;
      const ctx = this.context, now = ctx.currentTime;
      for (let k = 0; k < 4; k++) this.drop(now + k * rand(.015, .05), rand(700, 1300), rand(.12, .22), rand(-.4, .4));
      const n = ctx.createBufferSource(), g = ctx.createGain(), f = ctx.createBiquadFilter();
      n.buffer = this.buffer('spray', () => [22050, [band(noise(4410), 1800, 6000, 22050)]]); f.type = 'highpass'; f.frequency.value = 1500;
      g.gain.setValueAtTime(.05, now); g.gain.exponentialRampToValueAtTime(.001, now + .15); n.connect(f).connect(g).connect(this.sfxBus); n.start(now); n.stop(now + .2);
    }
    // A koi taking a pellet: a low, round pop.
    gulp() { if (this.ok()) this.drop(this.context.currentTime, rand(260, 380), .16, rand(-.3, .3), .5); }
    // A fingertip touching the water.
    tap() { if (this.ok()) this.drop(this.context.currentTime, rand(520, 700), .2, 0, 1.2); }
    drop(t, f, gain, pan, rise = .9) { this.tone(t, f, f * (1 + rise), Math.min(.12, 22 / f + .02) * 1.6, gain, pan, this.sfxBus, 'sine', .002); }
  }
  root.PondAudio = { PondAudio, MUSIC, WATERS, MUSIC_PRESETS, WATER_PRESETS, renderWater, renderMusicNote };
})(window);
