// Bundle the exact data bridge used by SwiftUI; neither host owns a second save implementation.
import {readFileSync,writeFileSync,copyFileSync} from 'node:fs';
import {fileURLToPath} from 'node:url';
const root=fileURLToPath(new URL('../',import.meta.url));
const source=readFileSync(root+'native/apple/iOS/PondNativeBridge.swift','utf8').split('#"""')[1]?.split('"""#')[0];
if(!source?.includes('window.pondNative'))throw Error('Missing shared native pond bridge');
const domestic=process.argv[2]==='domestic';
const gate=domestic?`\n(() => {
  const original = window.pondNative.request;
  window.pondNative.request = (command, payload = {}) => {
    try {
      if (command === 'school') PondAccess.validatePlans(payload.plans);
      if (command === 'settings') PondAccess.validateBackground(payload.background);
    } catch (error) { return Promise.reject(error); }
    return original(command, payload);
  };
})();`:'';
writeFileSync(root+'android/assets/pond-native-bridge.js',source+gate);
const index=root+'android/assets/index.html';
let html=readFileSync(index,'utf8').replace('<html lang="zh-CN">','<html lang="zh-CN" class="ios-app">').replace('</head>','<style>.ios-app #app-menu{display:none!important}</style></head>');
if(domestic){
  copyFileSync(root+'android/pond-access.js',root+'android/assets/pond-access.js');
  html=html.replace('<script src="app.js" defer>', '<script src="pond-access.js" defer></script>\n<script src="app.js" defer>');
  html=html.replace('const theme=PondThemes.get(id),root=document.documentElement;',`if(window.PondHost.membershipLimited()){
        const group=PondThemes.THEMES.filter(t=>t.category===PondThemes.get(id).category);
        if(group.findIndex(t=>t.id===id)>=3)id=group[0].id;
      }
      const theme=PondThemes.get(id),root=document.documentElement;`);
}
writeFileSync(index,html);
