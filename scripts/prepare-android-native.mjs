// Bundle the exact data bridge used by SwiftUI; neither host owns a second save implementation.
import {readFileSync,writeFileSync} from 'node:fs';
import {fileURLToPath} from 'node:url';
const root=fileURLToPath(new URL('../',import.meta.url));
const source=readFileSync(root+'native/apple/iOS/PondNativeBridge.swift','utf8').split('#"""')[1]?.split('"""#')[0];
if(!source?.includes('window.pondNative'))throw Error('Missing shared native pond bridge');
writeFileSync(root+'android/assets/pond-native-bridge.js',source);
const index=root+'android/assets/index.html';
writeFileSync(index,readFileSync(index,'utf8').replace('<html lang="zh-CN">','<html lang="zh-CN" class="ios-app">').replace('</head>','<style>.ios-app #app-menu{display:none!important}</style></head>'));
