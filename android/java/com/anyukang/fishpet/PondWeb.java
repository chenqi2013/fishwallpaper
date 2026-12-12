// 碧池观鱼 · the pond page in a WebView, shared by the app window and the live wallpaper.
// Every pond page in the process is registered here: when one saves, the save is handed to the others,
// so a koi named in the app is named on the home screen a moment later.
package com.anyukang.fishpet;

import android.app.WallpaperManager;
import android.app.Activity;
import android.app.AppOpsManager;
import android.os.Build;
import android.os.Process;
import android.provider.Settings;
import android.net.Uri;
import android.util.Log;
import android.content.ComponentName;
import android.content.Context;
import android.content.Intent;
import android.graphics.Color;
import android.os.Handler;
import android.os.Looper;
import android.webkit.JavascriptInterface;
import android.webkit.WebChromeClient;
import android.webkit.WebSettings;
import android.webkit.WebView;
import android.webkit.WebViewClient;
import android.widget.Toast;

import org.json.JSONObject;

import java.util.ArrayList;
import java.util.List;

final class PondWeb {
    static final String INDEX = "file:///android_asset/index.html";
    // The pond's own backdrop colour, shown instead of a white flash while the page loads.
    static final int POND = Color.rgb(0x10, 0x20, 0x34);
    private static final List<WebView> LIVE = new ArrayList<>();
    private static final Handler MAIN = new Handler(Looper.getMainLooper());

    private PondWeb() { }

    /** A WebView showing the pond. mode "wallpaper" hides the page's controls and runs it at a battery-friendly pace. */
    static WebView create(Context context, String mode, WebViewClient client) {
        WebView web = new WebView(context);
        web.setBackgroundColor(POND);
        WebSettings s = web.getSettings();
        s.setJavaScriptEnabled(true);
        s.setDomStorageEnabled(true);
        s.setAllowFileAccess(true);
        s.setMediaPlaybackRequiresUserGesture(false);
        s.setCacheMode(WebSettings.LOAD_DEFAULT);
        s.setTextZoom(100); // the layout is designed in px; a large system font size would break the dock
        web.setWebChromeClient(new WebChromeClient());
        web.setWebViewClient(client);
        web.addJavascriptInterface(new Host(context.getApplicationContext(), web), "PondHost");
        web.loadUrl(INDEX + "?lang=" + PondL.language() + (mode == null ? "" : "&mode=" + mode));
        LIVE.add(web);
        return web;
    }

    static void destroy(WebView web) {
        if (web == null) return;
        LIVE.remove(web);
        web.destroy();
    }

    static boolean membershipLimited(Context context) {
        if(!PondDistribution.WECHAT_MEMBERSHIP)return false;
        android.content.SharedPreferences prefs=PondMembership.prefs(context);
        return prefs.getString("token", "").isEmpty() || !prefs.getBoolean("member",false);
    }

    static void refreshMembership() {
        for(WebView web:new ArrayList<>(LIVE))web.evaluateJavascript("window.PondAccess&&PondAccess.refresh()",null);
    }

    static boolean isOurWallpaper(Context context) {
        android.app.WallpaperInfo info = WallpaperManager.getInstance(context).getWallpaperInfo();
        return info != null && context.getPackageName().equals(info.getPackageName());
    }

    static final int WALLPAPER_ACCESS_UNKNOWN=-1, WALLPAPER_ACCESS_ALLOWED=0, WALLPAPER_ACCESS_DENIED=1;
    static final int WALLPAPER_PREVIEW_REQUEST=701, WALLPAPER_PERMISSION_REQUEST=702;

    static boolean hasMiuiWallpaperPermission() {
        String maker=Build.MANUFACTURER.toLowerCase(java.util.Locale.ROOT);
        return maker.contains("xiaomi") || maker.contains("redmi") || maker.contains("poco");
    }

    /** Read this app's OEM authorization only. Permission changes stay in the system UI. */
    static int wallpaperAccess(Context context) {
        if(!hasMiuiWallpaperPermission())return WALLPAPER_ACCESS_UNKNOWN;
        try {
            AppOpsManager ops=(AppOpsManager)context.getSystemService(Context.APP_OPS_SERVICE);
            // HyperOS/MIUI's live-wallpaper picker checks operation 10045 for the wallpaper package.
            // It is not in the Android SDK. If unavailable/restricted, keep the state unknown.
            java.lang.reflect.Method check=AppOpsManager.class.getMethod("checkOpNoThrow",int.class,int.class,String.class);
            int mode=((Number)check.invoke(ops,10045,Process.myUid(),context.getPackageName())).intValue();
            Log.i("PondWallpaperPicker","Dynamic wallpaper service authorization mode="+mode);
            return mode==AppOpsManager.MODE_ALLOWED?WALLPAPER_ACCESS_ALLOWED:WALLPAPER_ACCESS_DENIED;
        } catch(ReflectiveOperationException | RuntimeException e) {
            Log.i("PondWallpaperPicker","OEM authorization cannot be queried; use system settings",e);
            return WALLPAPER_ACCESS_UNKNOWN;
        }
    }

    @SuppressWarnings("deprecation")
    static boolean openWallpaperPermissionSettings(Activity activity) {
        Intent[] routes={
            new Intent("miui.intent.action.APP_PERM_EDITOR").putExtra("extra_pkgname",activity.getPackageName()),
            new Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS,Uri.parse("package:"+activity.getPackageName()))
        };
        for(Intent route:routes)try {
            activity.startActivityForResult(route,WALLPAPER_PERMISSION_REQUEST);
            return true;
        } catch(android.content.ActivityNotFoundException | SecurityException e){
            Log.w("PondWallpaperPicker","Permission settings unavailable: "+route.getAction(),e);
        }
        return false;
    }

    /** Opens the system preview for the pond wallpaper, where one tap sets it (falls back to the wallpaper chooser). */
    @SuppressWarnings("deprecation")
    static boolean openWallpaperPicker(Context context) {
        if(wallpaperAccess(context)==WALLPAPER_ACCESS_DENIED){
            pickerError(context,PondL.t("请先在系统其他权限中开启「动态壁纸服务」。"),null);
            return false;
        }
        WallpaperManager manager=WallpaperManager.getInstance(context);
        if(!manager.isWallpaperSupported() || !manager.isSetWallpaperAllowed()) {
            pickerError(context,PondL.t("系统当前不允许更换壁纸，请检查设备的壁纸设置。"),null);
            return false;
        }
        ComponentName component=new ComponentName(context,PondWallpaperService.class);
        Intent[] routes={
            new Intent(WallpaperManager.ACTION_CHANGE_LIVE_WALLPAPER)
                    .putExtra(WallpaperManager.EXTRA_LIVE_WALLPAPER_COMPONENT,component),
            new Intent(WallpaperManager.ACTION_LIVE_WALLPAPER_CHOOSER),
            new Intent(Intent.ACTION_SET_WALLPAPER)
        };
        for(Intent route:routes){
            // Keep a foreground Activity's caller/task relationship for OEM wallpaper pickers.
            if(!(context instanceof Activity))route.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK);
            try {
                Log.i("PondWallpaperPicker","Opening "+route.getAction()+" from "+context.getClass().getSimpleName());
                if(context instanceof Activity)((Activity)context).startActivityForResult(route,WALLPAPER_PREVIEW_REQUEST);
                else context.startActivity(route);
                context.getSharedPreferences("pond",Context.MODE_PRIVATE).edit().remove("wallpaperPickerError").apply();
                return true;
            } catch(android.content.ActivityNotFoundException | SecurityException e){
                pickerError(context,PondL.t("无法打开系统壁纸预览：")+e.getMessage(),e);
            }
        }
        Toast.makeText(context,PondL.t("未能打开系统壁纸页面，请从系统壁纸设置中选择 LivingFish。"),Toast.LENGTH_LONG).show();
        return false;
    }
    private static void pickerError(Context context,String message,Exception error){
        Log.w("PondWallpaperPicker",message,error);
        context.getSharedPreferences("pond",Context.MODE_PRIVATE).edit().putString("wallpaperPickerError",message).apply();
    }

    /** window.PondHost in the page. Calls arrive on a WebView thread; everything is done on the main thread. */
    static final class Host {
        private final Context context;
        private final WebView owner;

        Host(Context context, WebView owner) { this.context = context; this.owner = owner; }

        @JavascriptInterface
        public boolean membershipLimited() { return PondWeb.membershipLimited(context); }

        @JavascriptInterface
        public void postMessage(String json) {
            try {
                JSONObject settings = new JSONObject(json).optJSONObject("settings");
                if (settings != null) {
                    String id = settings.optString("background", "crystal");
                    if (id.matches("[a-z]+")) context.getSharedPreferences("pond", Context.MODE_PRIVATE).edit().putString("background", id).apply();
                }
            } catch (org.json.JSONException ignored) { }
            final String call = "window.__pondSync&&__pondSync(" + JSONObject.quote(json) + ")";
            MAIN.post(() -> { for (WebView other : new ArrayList<>(LIVE)) if (other != owner) other.evaluateJavascript(call, null); });
        }

        @JavascriptInterface
        public boolean isWallpaperActive() { return isOurWallpaper(context); }

        /** What the live wallpaper last reported (running, or why it shows the still painting). */
        @JavascriptInterface
        public String wallpaperStatus() { return context.getSharedPreferences("pond", Context.MODE_PRIVATE).getString("wallpaperStatus", ""); }

        @JavascriptInterface
        public void setWallpaper() { MAIN.post(() -> { Context host=owner.getContext(); if(host instanceof MainActivity)((MainActivity)host).requestWallpaper(() -> openWallpaperPicker(host)); }); }
    }
}
