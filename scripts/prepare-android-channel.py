#!/usr/bin/env python3
from pathlib import Path
import sys,xml.etree.ElementTree as ET
root=Path(__file__).resolve().parent.parent
channel=sys.argv[1];assert channel in ('play','domestic')
gen=root/'android/build/gen';gen.mkdir(parents=True,exist_ok=True)
(gen/'PondDistribution.java').write_text('package com.anyukang.fishpet; final class PondDistribution {static final boolean WECHAT_MEMBERSHIP='+str(channel=='domestic').lower()+';}\n')
ns='{http://schemas.android.com/apk/res/android}';ET.register_namespace('android',ns[1:-1]);tree=ET.parse(root/'android/AndroidManifest.xml');app=tree.getroot().find('application')
if channel=='domestic':
 q=tree.getroot().find('queries');ET.SubElement(q,'package',{ns+'name':'com.tencent.mm'})
 for name in ('WXEntryActivity','WXPayEntryActivity'):
  ET.SubElement(app,'activity',{ns+'name':'.wxapi.'+name,ns+'exported':'true',ns+'launchMode':'singleTask',ns+'theme':'@android:style/Theme.Translucent.NoTitleBar',ns+'taskAffinity':'com.anyukang.fishpet.wxcallback'})
else:
 (gen/'PondWechat.java').write_text('''package com.anyukang.fishpet; final class PondWechat {static final String APP_ID="";static boolean installed(android.content.Context c){return false;}static boolean login(android.app.Activity a){return false;}static boolean pay(android.app.Activity a,org.json.JSONObject p){return false;}}''')
if channel=='play':
 (gen/'PondMembership.java').write_text('package com.anyukang.fishpet; final class PondMembership {PondMembership(android.app.Activity a){}void request(Runnable action){action.run();}void resume(){}void destroy(){}void loginOnly(){}void openAccount(){}void refresh(){}static android.content.SharedPreferences prefs(android.content.Context c){return c.getSharedPreferences("livingfish_account",0);}}')
app.set(ns+'fullBackupContent','@xml/backup_rules');app.set(ns+'dataExtractionRules','@xml/data_extraction_rules')
tree.write(root/'android/build/AndroidManifest.xml',encoding='utf-8',xml_declaration=True)
