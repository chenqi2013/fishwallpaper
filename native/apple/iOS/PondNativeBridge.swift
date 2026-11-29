import Foundation

/// Only installed in the iOS host. The scene remains the authority for saves and fish identities.
enum PondNativeBridge {
    static let source = #"""
    (() => {
      const localize = (key, ...args) => window.PondI18n ? PondI18n.t(key, ...args) : key;
      const style = document.createElement('style');
      style.textContent = '.ios-app #app-menu{display:none!important}';
      document.head.appendChild(style);
      let queue = Promise.resolve();
      function snapshot(catalog = false) {
        const state = {settings: {...settings, soundOn: sound.active}, fishCount: simulation.fish.length};
        if (catalog) {
          state.maxFish = MAX_FISH;
          state.species = SPECIES.map(info => {
            const group = simulation.fish.filter(f => speciesInfo(f.species).id === info.id), first = group[0];
            const sample = first || createSpeciesFish(info.id, 0, randomSeed(42));
            const natural = {...sample, size: .85}; delete natural.color;
            const preview = thumbnail({...sample, size: .85}, 96, 48).toDataURL('image/png');
            return {id: info.id, name: localize(info.name), count: group.length,
              size: group.length ? clamp(Math.round(group.reduce((n,f) => n + f.size, 0) / group.length / info.size * 100) / 100, .5, 5) : 1,
              color: validFishColor(first?.color) ? first.color : null,
              base: info.id === 'koi' ? PALETTES[first?.palette || 0].spot : info.base,
              defaultSize: 1, defaultCount: info.defaultCount,
              preview, naturalPreview: sample.color ? thumbnail(natural, 96, 48).toDataURL('image/png') : preview};
          });
          state.themes = PondThemes.THEMES.map(({id,name,category}) => ({id,name:localize(name),category}));
          state.waterPresets = PondAudio.WATER_PRESETS.map(p => ({...p, name:localize(p.name)}));
          state.musicPresets = PondAudio.MUSIC_PRESETS.map(p => ({...p, name:localize(p.name)}));
        }
        return JSON.stringify(state);
      }
      async function request(command, payload) {
        for (let i = 0; i < 100 && (!window.pondControl || !renderer); i++) await new Promise(r => setTimeout(r, 100));
        if (!window.pondControl || !renderer) throw Error(localize('池塘尚未就绪，请稍后重试'));
        if (command === 'snapshot') return snapshot(true);
        if (command === 'preview') {
          if (!SPECIES.some(s => s.id === payload.species) || payload.color != null && !validFishColor(payload.color)) {
            throw Error(localize('请选择有效的品种和颜色'));
          }
          const original = simulation.fish.find(f => speciesInfo(f.species).id === payload.species)
            || createSpeciesFish(payload.species, 0, randomSeed(42));
          const sample = {...original, size: .85};
          if (payload.color) sample.color = payload.color; else delete sample.color;
          return JSON.stringify({preview: thumbnail(sample, 96, 48).toDataURL('image/png')});
        }
        if (command === 'panel') {
          cancelWaterTap();
          document.getElementById('world').style.pointerEvents = payload.open ? 'none' : '';
          return snapshot();
        }
        if (command === 'school') {
          if (!Array.isArray(payload.plans) || payload.plans.some(p => !Number.isFinite(p.size) || p.size < .5 || p.size > 5)) {
            throw Error(localize('大小需在 50%–500% 之间'));
          }
          // Native percentages are relative to each species' natural default size.
          const plans = payload.plans.map(p => ({...p, size: p.size * speciesInfo(p.species).size}));
          const result = configureSchool(simulation.fish, plans);
          for (const fish of result.removed) scene?.wakes.delete(fish);
          simulation.fish.splice(0, simulation.fish.length, ...result.fish);
          uploadSprites(); persist(); updateMeta();
          return snapshot(true);
        }
        if (command === 'settings') {
          const background = payload.background, previousQuality = settings.quality;
          const previousSound = sound.active;
          if (payload.waterType && payload.waterType !== settings.waterType) settings.water = true;
          // Merge before sanitizing so a patch cannot reset unrelated values.
          readSettings({...settings, ...payload, background: settings.background});
          cancelWaterTap(); setFeedMode(settings.feedOn, {save:false, notify:false});
          if (settings.quality !== previousQuality) resize();
          applyWeather();
          let error;
          try {
            if (settings.soundOn !== previousSound) await sound.setActive(settings.soundOn);
          } catch (_) {
            settings.soundOn = previousSound;
            error = localize('声音暂时无法播放，请重试');
          }
          updateSoundButton(sound.active);
          if (background && background !== settings.background) {
            if (!await selectBackground(background, {save:false, notify:false})) error = localize('背景载入失败，已保留当前画面');
          }
          persist();
          if (error) throw Error(error);
          return snapshot();
        }
        throw Error(localize('未知的池塘操作'));
      }
      window.pondNative = {request(command, payload = {}) {
        const next = queue.then(() => request(command, payload));
        queue = next.catch(() => {});
        return next;
      }};
    })();
    """#
}
