#!/bin/bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"
command -v xcodegen >/dev/null || { echo '请先安装 XcodeGen：brew install xcodegen'; exit 1; }
mkdir -p build/icon-module-cache
swift -module-cache-path build/icon-module-cache scripts/prepare-icons.swift
swift -module-cache-path build/icon-module-cache scripts/export-watch-fish.swift
node scripts/generate-localizations.mjs
node scripts/embed.mjs
mkdir -p native/apple/Web/assets
for file in index.html i18n.js style.css core.js themes.js art.js gl.js scene.js audio.js app.js; do
  cp "$file" native/apple/Web/
done
cp assets/pond.jpg assets/pond-data.js assets/themes-data.js assets/favicon.png native/apple/Web/assets/
mkdir -p native/apple/Web/assets/backgrounds
cp -R assets/backgrounds/. native/apple/Web/assets/backgrounds/
python3 - <<'PY'
import json, pathlib, subprocess, shutil
root = pathlib.Path('native/apple')
for platform in ['iOS', 'Watch']:
    catalog = root / (platform + 'Assets.xcassets')
    icon = catalog / 'AppIcon.appiconset'
    icon.mkdir(parents=True, exist_ok=True)
    (catalog / 'Contents.json').write_text(json.dumps({'info': {'author': 'xcode', 'version': 1}}))
    subprocess.run(['sips', '-s', 'format', 'png', '-z', '1024', '1024', 'assets/app-icon.png', '--out', str(icon / 'icon.png')], check=True, stdout=subprocess.DEVNULL)
    entry = {'filename':'icon.png','idiom':'universal','platform':'ios' if platform == 'iOS' else 'watchos','size':'1024x1024'}
    (icon / 'Contents.json').write_text(json.dumps({'images':[entry], 'info':{'author':'xcode','version':1}}))
background = root / 'WatchAssets.xcassets' / 'PondBackground.imageset'
background.mkdir(parents=True, exist_ok=True)
shutil.copyfile('assets/pond.jpg', background / 'pond.jpg')
(background / 'Contents.json').write_text(json.dumps({'images':[{'filename':'pond.jpg','idiom':'universal'}], 'info':{'author':'xcode','version':1}}))
catalog = root / 'WidgetAssets.xcassets'
background = catalog / 'PondBackground.imageset'
background.mkdir(parents=True, exist_ok=True)
(catalog / 'Contents.json').write_text(json.dumps({'info': {'author':'xcode','version':1}}))
subprocess.run(['sips','-z','512','768','assets/pond.jpg','--out',str(background / 'pond.jpg')], check=True, stdout=subprocess.DEVNULL)
(background / 'Contents.json').write_text(json.dumps({'images':[{'filename':'pond.jpg','idiom':'universal'}], 'info':{'author':'xcode','version':1}}))
# Use the same catalog of themes for native widgets, with smaller textures.
shutil.copytree(background, root / 'iOSAssets.xcassets' / 'PondBackground.imageset', dirs_exist_ok=True)
themes = json.loads(subprocess.check_output(['node','-e',"process.stdout.write(JSON.stringify(require('./themes.js').THEMES))"]))
for theme in themes:
    if theme['pond']: continue
    imageset = catalog / ('Backdrop-' + theme['id'] + '.imageset')
    imageset.mkdir(parents=True, exist_ok=True)
    subprocess.run(['sips','--resampleWidth','768',theme['image'],'--out',str(imageset / 'background.jpg')], check=True, stdout=subprocess.DEVNULL)
    (imageset / 'Contents.json').write_text(json.dumps({'images':[{'filename':'background.jpg','idiom':'universal'}], 'info':{'author':'xcode','version':1}}))
    shutil.copytree(imageset, root / 'iOSAssets.xcassets' / imageset.name, dirs_exist_ok=True)
    watchset = root / 'WatchAssets.xcassets' / imageset.name
    watchset.mkdir(parents=True, exist_ok=True)
    subprocess.run(['sips','--resampleWidth','512',theme['image'],'--out',str(watchset / 'background.jpg')], check=True, stdout=subprocess.DEVNULL)
    shutil.copyfile(imageset / 'Contents.json', watchset / 'Contents.json')
PY
xcodegen generate --spec native/apple/project.yml
