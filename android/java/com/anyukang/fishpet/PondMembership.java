package com.anyukang.fishpet;
import android.app.*;
import android.content.*;
import android.graphics.Color;
import android.graphics.Typeface;
import android.graphics.drawable.GradientDrawable;
import android.os.Handler;
import android.os.Looper;
import android.view.*;
import android.widget.*;
import org.json.JSONObject;
import java.net.*;
import java.io.*;
import java.nio.charset.StandardCharsets;
import java.util.concurrent.*;

final class PondMembership {
 static final String PRODUCT="com.anyukang.fishpet.lifetime.wechat";
 static final String API="https://www.anyukang.com/api/livingfish/wxpay";
 private final Activity host;
 private final ExecutorService worker=Executors.newSingleThreadExecutor();
 private final Handler main=new Handler(Looper.getMainLooper());
 private boolean busy,closed;
 private Dialog panel;
 private Runnable unlocked;
 static android.content.SharedPreferences prefs(Context c){return c.getSharedPreferences("livingfish_account",Context.MODE_PRIVATE);}
 PondMembership(Activity a){host=a;}
 void loginOnly(){if(busy||!alive())return;unlocked=null;if(!PondWechat.installed(host)){toast("请先安装微信");return;}prefs(host).edit().putBoolean("login_only",true).apply();if(!PondWechat.login(host))toast("无法打开微信，请重试");}
 void openAccount(){unlocked=null;if(!token().isEmpty()&&prefs(host).getBoolean("member",false))show();else request(null);}
 void refresh(){if(busy||!alive()||token().isEmpty())return;busy=true;worker.execute(()->{try{member();}catch(Exception ignored){}finally{main.post(()->busy=false);}});}
 private String token(){return prefs(host).getString("token","");}
 private boolean alive(){return !closed&&!host.isFinishing()&&!host.isDestroyed();}
 private void toast(String s){if(alive())Toast.makeText(host,PondL.t(s),Toast.LENGTH_LONG).show();}
 void destroy(){closed=true;worker.shutdownNow();main.removeCallbacksAndMessages(null);if(panel!=null)panel.dismiss();}
 void request(Runnable action){if(!PondDistribution.WECHAT_MEMBERSHIP){action.run();return;}unlocked=action;if(busy)return;if(!token().isEmpty()){run(()->member(),m->{if(m.optBoolean("isMember"))complete();else show();});}else show();}
 private void complete(){if(panel!=null)panel.dismiss();Runnable next=unlocked;unlocked=null;if(next!=null&&alive())next.run();}
 private boolean memberLogin(){prefs(host).edit().remove("login_only").apply();return PondWechat.login(host);}
 private int dp(int v){return Math.round(v*host.getResources().getDisplayMetrics().density);}
 private void show(){if(!alive())return;if(panel!=null&&panel.isShowing())return;Dialog d=new Dialog(host);panel=d;d.requestWindowFeature(Window.FEATURE_NO_TITLE);LinearLayout box=new LinearLayout(host);box.setOrientation(1);box.setPadding(dp(24),dp(22),dp(24),dp(18));GradientDrawable bg=new GradientDrawable();bg.setColor(Color.rgb(12,25,41));bg.setCornerRadius(dp(22));box.setBackground(bg);
  boolean active=!token().isEmpty()&&prefs(host).getBoolean("member",false);
  label(box,PondL.t("永久会员"),22,active?0xffffd78c:Color.WHITE);
  if(active){label(box,PondL.t("会员已开通"),24,0xffffd78c);label(box,PondL.t("无限制使用所有功能及后续更新"),14,0xffa3bccb);}
  else{label(box,PondL.t("特惠 · 仅需 ¥8"),32,0xff66d1e0);label(box,PondL.t("只需8元就可以开通永久会员，无限制使用所有功能及后续更新"),14,0xffa3bccb);label(box,PondL.t(token().isEmpty()?"开通会员前请先微信登录":"已登录，购买后即可设置壁纸"),13,0xffa3bccb);}
  if(!active){
  Button buy=new Button(host);buy.setAllCaps(false);buy.setText(PondL.t(token().isEmpty()?"微信登录":"微信支付 ¥8 开通永久会员"));buy.setTextColor(0xff0c1929);buy.setBackgroundTintList(android.content.res.ColorStateList.valueOf(0xff66d1e0));box.addView(buy,new LinearLayout.LayoutParams(-1,dp(52)));buy.setOnClickListener(v->{if(busy)return;if(!PondWechat.installed(host)){toast("请先安装微信");return;}d.dismiss();if(token().isEmpty()){if(!memberLogin())toast("无法打开微信，请重试");}else purchase();});
  Button restore=new Button(host);restore.setAllCaps(false);restore.setText(PondL.t("已购买？恢复会员"));box.addView(restore);restore.setOnClickListener(v->{if(busy)return;d.dismiss();if(token().isEmpty()){if(!PondWechat.installed(host)||!memberLogin())toast("请先安装微信");}else run(()->member(),r->{if(r.optBoolean("isMember"))complete();else{toast("该微信账号尚未开通会员");show();}});});
  }
  if(!token().isEmpty()){Button logout=new Button(host);logout.setText(PondL.t("退出登录"));box.addView(logout);logout.setOnClickListener(v->{prefs(host).edit().clear().apply();d.dismiss();show();});}
  Button cancel=new Button(host);cancel.setText(PondL.t(active?"关闭":"暂不开通"));box.addView(cancel);cancel.setOnClickListener(v->d.dismiss());ScrollView scroll=new ScrollView(host);scroll.setFillViewport(true);scroll.addView(box,new ScrollView.LayoutParams(-1,-2));d.setContentView(scroll);d.show();d.getWindow().setBackgroundDrawableResource(android.R.color.transparent);d.getWindow().setLayout(Math.min(dp(380),host.getResources().getDisplayMetrics().widthPixels-dp(32)),Math.min(dp(520),host.getResources().getDisplayMetrics().heightPixels-dp(24)));
 }
 private void label(LinearLayout b,String s,int size,int color){TextView t=new TextView(host);t.setText(s);t.setTextSize(size);t.setTextColor(color);t.setPadding(0,0,0,dp(16));b.addView(t);}
 interface Job {JSONObject work() throws Exception;}
 interface Done {void result(JSONObject r);}
 private void run(Job job,Done done){if(busy||!alive())return;busy=true;toast("正在处理，请稍候…");worker.execute(()->{try{JSONObject r=job.work();main.post(()->{busy=false;if(alive())done.result(r);});}catch(Exception e){main.post(()->{busy=false;if(alive()){toast(e instanceof SecurityException?"登录已过期，请重新登录":"操作未完成，请检查网络后重试");show();}});}});}
 private JSONObject http(String method,String route,JSONObject body) throws Exception{HttpURLConnection c=(HttpURLConnection)new URL(API+route).openConnection();try{c.setRequestMethod(method);c.setConnectTimeout(12000);c.setReadTimeout(12000);c.setRequestProperty("Accept","application/json");String t=token();if(!t.isEmpty())c.setRequestProperty("Authorization","Bearer "+t);if(body!=null){c.setDoOutput(true);c.setRequestProperty("Content-Type","application/json");try(OutputStream o=c.getOutputStream()){o.write(body.toString().getBytes(StandardCharsets.UTF_8));}}int status=c.getResponseCode();if(status==401){prefs(host).edit().clear().apply();throw new SecurityException();}if(status<200||status>=300)throw new IOException("Request rejected");try(InputStream in=c.getInputStream();ByteArrayOutputStream out=new ByteArrayOutputStream()){byte[] a=new byte[4096];int n;while((n=in.read(a))!=-1){out.write(a,0,n);if(out.size()>1000000)throw new IOException("Response too large");}return new JSONObject(out.toString("UTF-8"));}}finally{c.disconnect();}}
 private JSONObject member() throws Exception{String accountToken=token();JSONObject r=http("GET","/member",null);if(!accountToken.isEmpty()&&accountToken.equals(token()))prefs(host).edit().putBoolean("member",r.optBoolean("isMember")).apply();return r;}
 private void purchase(){run(()->{JSONObject b=new JSONObject();b.put("productId",PRODUCT);return http("POST","/app/prepay",b);},r->{try{if(r.optInt("amount")!=800||!PRODUCT.equals(r.optString("productId")))throw new Exception();JSONObject p=r.getJSONObject("appPayment");if(!PondWechat.APP_ID.equals(p.optString("appid")))throw new Exception();prefs(host).edit().putString("pending_order",r.getString("outTradeNo")).apply();if(!PondWechat.pay(host,p))throw new Exception();}catch(Exception e){toast("无法打开微信支付，请重试");show();}});}
 void resume(){if(!PondDistribution.WECHAT_MEMBERSHIP||busy)return;android.content.SharedPreferences p=prefs(host);
  if(p.getBoolean("auth_returned",false)){String code=p.getString("auth_code","");boolean loginOnly=p.getBoolean("login_only",false);p.edit().remove("auth_returned").remove("auth_code").remove("login_only").apply();if(code.isEmpty()){toast("微信登录未完成");return;}run(()->{JSONObject b=new JSONObject();b.put("code",code);JSONObject r=http("POST","/wechat/auth",b);String t=r.optString("paymentToken");if(t.isEmpty())throw new IOException();p.edit().putString("token",t).putString("nickname",r.optString("nickname","")).putString("avatarUrl",r.optString("avatarUrl","")).putBoolean("member",false).apply();return member();},r->{if(loginOnly){toast("微信登录成功");return;}if(r.optBoolean("isMember"))complete();else show();});}
  else if(p.getBoolean("pay_returned",false)&&!p.getString("pending_order","").isEmpty()){p.edit().remove("pay_returned").apply();String id=p.getString("pending_order","");run(()->{for(int i=0;i<12;i++){JSONObject r=http("GET","/orders/"+java.net.URLEncoder.encode(id,"UTF-8"),null);if("PAID".equals(r.optString("status")))return member();if(i<11)Thread.sleep(1500);}return member();},r->{if(r.optBoolean("isMember")){p.edit().remove("pending_order").apply();toast("永久会员已开通");complete();}else{toast("尚未确认付款，可稍后恢复会员");show();}});}
 }
}
