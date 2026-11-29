import {cp,mkdir,rm} from 'node:fs/promises';
import {fileURLToPath} from 'node:url';
const root=fileURLToPath(new URL('../',import.meta.url));
await import('./generate-localizations.mjs');
await import('./embed.mjs');
// Replace only the web files; dist/ also holds the macOS app, its disk image and the Android APK.
const files=['i18n.js','index.html','style.css','core.js','themes.js','art.js','gl.js','scene.js','audio.js','app.js','project.json','assets/pond.jpg','assets/pond-data.js','assets/themes-data.js','assets/backgrounds','assets/favicon.png','assets/ARTWORK.md'];
await rm(`${root}dist/assets/favicon.svg`,{force:true});
for(const file of files)await rm(`${root}dist/${file}`,{force:true,recursive:true});
await mkdir(`${root}dist/assets`,{recursive:true});
for(const file of files)await cp(`${root}${file}`,`${root}dist/${file}`,{recursive:true});
console.log('静态项目已构建至 dist/；可直接打开 index.html 或导入 Wallpaper Engine。');
