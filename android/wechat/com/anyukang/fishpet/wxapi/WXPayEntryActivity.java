package com.anyukang.fishpet.wxapi;
public class WXPayEntryActivity extends android.app.Activity {
 @Override public void onCreate(android.os.Bundle b){super.onCreate(b);com.anyukang.fishpet.PondWechat.handle(this,getIntent());finish();}
 @Override public void onNewIntent(android.content.Intent i){super.onNewIntent(i);setIntent(i);com.anyukang.fishpet.PondWechat.handle(this,i);finish();}
}
