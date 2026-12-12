// Domestic APK only. Native entitlement is authoritative; Play never bundles this policy.
(() => {
  'use strict';
  const SAVE = 'bichi-pond-v1', BACKUP = 'livingfish-member-configuration';
  const limited = () => window.PondHost.membershipLimited();
  const firstSpecies = new Set(PondCore.SPECIES.slice(0, 6).map(s => s.id));
  const freeThemes = new Set(), firstTheme = new Map(), categoryCounts = new Map();
  for (const theme of PondThemes.THEMES) {
    const count = categoryCounts.get(theme.category) || 0;
    if (!count) firstTheme.set(theme.category, theme.id);
    if (count < 3) freeThemes.add(theme.id);
    categoryCounts.set(theme.category, count + 1);
  }
  const localize = key => window.PondI18n ? PondI18n.t(key) : key;
  const read = key => { try { return JSON.parse(localStorage.getItem(key)); } catch { return null; } };
  const write = (key, value) => { try { localStorage.setItem(key, JSON.stringify(value)); } catch {} };
  const themeAllowed = id => !limited() || freeThemes.has(id);
  const restricted = data => data?.fish && (data.fish.length > 6 || data.fish.some(f => !firstSpecies.has(f.species)) || data.settings?.background && !freeThemes.has(data.settings.background));
  function remember(data) {
    if (restricted(data)) write(BACKUP, data);
  }
  function filter(data) {
    if (!data || !Array.isArray(data.fish)) return data;
    const settings = {...data.settings};
    if (!freeThemes.has(settings.background)) settings.background = firstTheme.get(PondThemes.get(settings.background).category);
    return {...data, settings, fish: data.fish.filter(f => firstSpecies.has(f.species)).slice(0, 6)};
  }
  function restore(current) {
    const backup = read(BACKUP);
    if (!backup || !Array.isArray(backup.fish)) return current;
    const live = new Map((current?.fish || []).map(f => [f.id, f]));
    const next = {...backup, ...current, fish: backup.fish.map(f => ({...f, ...live.get(f.id)})),
      settings: {...backup.settings, ...current?.settings, background: backup.settings?.background}};
    // Keep the member configuration until the restored save has been written successfully.
    try { localStorage.setItem(SAVE, JSON.stringify(next)); localStorage.removeItem(BACKUP); } catch {}
    return next;
  }
  let wasLimited = limited();
  // Default to the first free aquarium rather than the premium crystal aquarium.
  if (wasLimited) PondThemes.DEFAULT_ID = firstTheme.get('aquarium');
  else restore(read(SAVE));
  const sanitize = PondCore.sanitizeSave;
  PondCore.sanitizeSave = data => {
    const clean = sanitize(data);
    if (!clean || !limited()) return clean;
    remember({...data, ...clean});
    return filter(clean);
  };
  const configure = PondCore.configureSchool;
  function validatePlans(plans) {
    if (!limited() || !Array.isArray(plans)) return;
    if (plans.some(p => p.count > 0 && !firstSpecies.has(p.species))) throw Error(localize('该鱼种为会员专享，开通永久会员即可使用全部鱼种。'));
    if (plans.reduce((n, p) => n + p.count, 0) > 6) throw Error(localize('普通用户最多饲养 6 条鱼，开通永久会员可饲养更多鱼儿。'));
  }
  PondCore.configureSchool = (fish, plans, random) => { validatePlans(plans); return configure(fish, plans, random); };
  window.PondAccess = {
    limited, themeAllowed, validatePlans,
    validateBackground(id) {
      if (id && !themeAllowed(id)) throw Error(localize('该水景为会员专享，开通永久会员即可使用全部水景。'));
    },
    refresh() {
      const now = limited();
      if (now === wasLimited || typeof window.__pondSync !== 'function') return;
      wasLimited = now;
      // Capture the current scene, including unsaved feeding statistics, before changing access.
      persist();
      const current = read(SAVE);
      if (!current) return;
      if (now) remember(current);
      const next = now ? filter(current) : restore(current);
      next.rev = Math.max(Date.now(), Number(current.rev || 0) + 1);
      write(SAVE, next);
      window.__pondSync(JSON.stringify(next));
      persist();
    }
  };
})();
