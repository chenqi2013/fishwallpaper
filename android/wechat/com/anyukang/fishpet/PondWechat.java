package com.anyukang.fishpet;
import android.app.Activity;
import android.content.Context;
import android.content.Intent;
import org.json.JSONObject;
import com.tencent.mm.opensdk.openapi.*;
import com.tencent.mm.opensdk.modelbase.*;
import com.tencent.mm.opensdk.modelmsg.SendAuth;
import com.tencent.mm.opensdk.modelpay.PayReq;
public final class PondWechat {
 public static final String APP_ID="wxef7b7da59e037e27";
 private static IWXAPI api(Context c){IWXAPI a=WXAPIFactory.createWXAPI(c,APP_ID,true);a.registerApp(APP_ID);return a;}
 public static boolean installed(Context c){return api(c).isWXAppInstalled();}
 public static boolean login(Activity c){String state=java.util.UUID.randomUUID().toString();PondMembership.prefs(c).edit().putString("auth_state",state).putLong("auth_time",System.currentTimeMillis()).apply();SendAuth.Req r=new SendAuth.Req();r.scope="snsapi_userinfo";r.state=state;return api(c).sendReq(r);}
 public static boolean pay(Activity c,JSONObject p){PayReq r=new PayReq();r.appId=p.optString("appid");r.partnerId=p.optString("partnerid");r.prepayId=p.optString("prepayid");r.packageValue=p.optString("package");r.nonceStr=p.optString("noncestr");r.timeStamp=p.optString("timestamp");r.sign=p.optString("sign");return APP_ID.equals(r.appId)&&r.checkArgs()&&api(c).sendReq(r);}
 public static void handle(Activity c,Intent intent){api(c).handleIntent(intent,new IWXAPIEventHandler(){public void onReq(BaseReq r){}public void onResp(BaseResp r){android.content.SharedPreferences p=PondMembership.prefs(c);if(r instanceof SendAuth.Resp){SendAuth.Resp a=(SendAuth.Resp)r;String expected=p.getString("auth_state","");if(!expected.isEmpty()&&expected.equals(a.state)&&System.currentTimeMillis()-p.getLong("auth_time",0)<180000){p.edit().remove("auth_state").putString("auth_code",r.errCode==0?a.code:"").putBoolean("auth_returned",true).apply();}}else if(r.getType()==5){p.edit().putBoolean("pay_returned",true).apply();}c.startActivity(new Intent(c,MainActivity.class).addFlags(Intent.FLAG_ACTIVITY_CLEAR_TOP|Intent.FLAG_ACTIVITY_SINGLE_TOP));}});}
}
