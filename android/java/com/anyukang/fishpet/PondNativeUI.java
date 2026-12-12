package com.anyukang.fishpet;

import android.app.Activity;
import android.app.Dialog;
import android.content.res.ColorStateList;
import android.graphics.Bitmap;
import android.graphics.BitmapFactory;
import android.graphics.Color;
import android.graphics.Typeface;
import android.graphics.drawable.ClipDrawable;
import android.graphics.drawable.LayerDrawable;
import android.graphics.drawable.RippleDrawable;
import android.graphics.drawable.GradientDrawable;
import android.os.Handler;
import android.os.Looper;
import android.util.Base64;
import android.view.Gravity;
import android.view.View;
import android.view.ViewGroup;
import android.view.Window;
import android.view.WindowManager;
import android.webkit.JavascriptInterface;
import android.webkit.WebView;
import android.widget.*;
import org.json.JSONArray;
import org.json.JSONObject;
import org.json.JSONException;
import java.io.InputStream;
import java.io.ByteArrayOutputStream;
import java.nio.charset.StandardCharsets;
import java.util.HashMap;
import java.util.Map;

/** Native Android controls over the same scene, command protocol and saves as SwiftUI. */
final class PondNativeUI {
    private static final int INK=Color.rgb(230,243,250), MUTED=Color.rgb(151,178,194), ACCENT=Color.rgb(102,209,224), NAVY=Color.rgb(12,25,41);
    private final Activity activity;
    private final WebView web;
    private final FrameLayout root;
    private final Handler main=new Handler(Looper.getMainLooper());
    private final Button menu;
    private final Map<Integer,Reply> pending=new HashMap<>();
    private final Map<String,ImageView> cards=new HashMap<>();
    private final Map<String,TextView> counts=new HashMap<>();
    private final Map<String,LinearLayout> tiles=new HashMap<>();
    private final Map<String,Button> themeTabs=new HashMap<>();
    private int sequence, settingsRevision, maxFish=90;
    private boolean destroyed, ready, fishPanel, dirty, saving, settingsDirty;
    private boolean resumeWallpaperAfterPermission;
    private JSONObject state, settings;
    private JSONArray rows;
    private Dialog dialog, colorDialog, auxiliaryDialog;
    private Button colorControl;
    private PopupWindow popup;
    private LinearLayout content, editor;
    private TextView totalLabel;
    private LinearLayout accountSection;
    private PondAvatar accountAvatars;
    private LinearLayout themeHolder;
    private String themeCategory;
    private final android.content.SharedPreferences.OnSharedPreferenceChangeListener accountChanged = (prefs, key) -> {
        if ("token".equals(key) || "member".equals(key) || "nickname".equals(key) || "avatarUrl".equals(key)) main.post(this::refreshMembershipUI);
    };
    private Button saveButton;
    private ImageView editorImage, colorImage;
    private LinearLayout fishFooter;
    private String colorSpecies;
    private String selected;
    private Runnable settingsWrite, previewWrite;
    private int[] insets=new int[4];
    interface Reply { void receive(JSONObject result, String error); }
    interface Changed { void value(double value); }

    PondNativeUI(Activity activity, WebView web, FrameLayout root) {
        this.activity=activity;this.web=web;this.root=root;
        if(PondDistribution.WECHAT_MEMBERSHIP)PondMembership.prefs(activity).registerOnSharedPreferenceChangeListener(accountChanged);
        web.addJavascriptInterface(this,"PondNative");
        menu=iconButton("more",PondL.t("更多操作"),()->showMenu());
        menu.setBackground(new RippleDrawable(ColorStateList.valueOf(0x3366d1e0),shape(0xe5142c40,17,0x556e9bb0),null));menu.setElevation(dp(8));
        root.addView(menu);setInsets(insets);menu.setEnabled(false);
    }
    private int dp(float n){return Math.round(n*activity.getResources().getDisplayMetrics().density);}
    void setInsets(int[] value){
        insets=value.clone();FrameLayout.LayoutParams p=new FrameLayout.LayoutParams(dp(48),dp(48),Gravity.TOP|Gravity.RIGHT);
        p.topMargin=dp(12+insets[0]);p.rightMargin=dp(16+insets[1]);menu.setLayoutParams(p);
    }
    void attach(){
        pending.clear();ready=false;menu.setEnabled(false);
        try(InputStream in=activity.getAssets().open("pond-native-bridge.js")){
            ByteArrayOutputStream bytes=new ByteArrayOutputStream();byte[] block=new byte[8192];int count;
            while((count=in.read(block))!=-1)bytes.write(block,0,count);
            String script=new String(bytes.toByteArray(),StandardCharsets.UTF_8);
            web.evaluateJavascript(script,ignored->request("snapshot",new JSONObject(),(result,error)->{
                if(error!=null){message(error);return;}accept(result);ready=true;menu.setEnabled(true);
            }));
        }catch(Exception e){message(PondL.t("无法读取原生界面资源：")+e.getMessage());}
    }
    @JavascriptInterface public void reply(int id,boolean success,String raw){
        main.post(()->{
            Reply callback=pending.remove(id);if(callback==null||destroyed)return;
            try{callback.receive(success?new JSONObject(raw):null,success?null:raw);}
            catch(JSONException e){callback.receive(null,PondL.t("池塘返回的数据无效"));}
        });
    }
    private void request(String command,JSONObject payload,Reply callback){
        if(destroyed)return;int id=++sequence;pending.put(id,callback);
        web.evaluateJavascript("(async()=>{try{const value=await pondNative.request("+JSONObject.quote(command)+","+payload+");PondNative.reply("+id+",true,value)}catch(e){PondNative.reply("+id+",false,String(e.message||e))}})()",null);
    }
    private void accept(JSONObject result){
        state=result;settings=result.optJSONObject("settings");maxFish=result.optInt("maxFish",maxFish);
    }
    private JSONObject object(String key,Object value){JSONObject o=new JSONObject();put(o,key,value);return o;}
    private void put(JSONObject o,String key,Object value){try{o.put(key,value==null?JSONObject.NULL:value);}catch(JSONException e){throw new IllegalArgumentException(e);}}
    private JSONObject copy(JSONObject o){try{return new JSONObject(o.toString());}catch(JSONException e){throw new IllegalArgumentException(e);}}
    private void message(String text){if(!destroyed)Toast.makeText(activity,text,Toast.LENGTH_LONG).show();}
    private boolean limited(){return PondWeb.membershipLimited(activity);}
    private int fishLimit(){return limited()?6:maxFish;}
    private int fishCount(){int total=0;for(int i=0;i<rows.length();i++)total+=row(i).optInt("count");return total;}
    private void upgrade(String detail){confirm(PondL.t("开通永久会员"),detail,PondL.t("仅需 ¥8，开通永久会员"),()->((MainActivity)activity).membership().openAccount());}
    private void fishUpgrade(){upgrade(PondL.t("该鱼种为会员专享，开通永久会员即可使用全部鱼种。"));}
    private void countUpgrade(){upgrade(PondL.t("普通用户最多饲养 6 条鱼，开通永久会员可饲养更多鱼儿。"));}
    private void themeUpgrade(){upgrade(PondL.t("该水景为会员专享，开通永久会员即可使用全部水景。"));}
    private void refreshMembershipUI(){
        if(destroyed)return;
        PondWeb.refreshMembership();refreshAccountSection();
        if(dialog==null||!dialog.isShowing())return;
        request("snapshot",new JSONObject(),(snapshot,error)->{
            if(error!=null||dialog==null)return;
            accept(snapshot);
            if(fishPanel){
                if(!dirty){try{rows=new JSONArray(snapshot.getJSONArray("species").toString());}catch(JSONException ignored){}
                    for(int i=0;i<rows.length();i++)showPreview(row(i));
                }
                refreshFishAccess();updateTotal();
                if(selected!=null)for(int i=0;i<rows.length();i++)if(selected.equals(row(i).optString("id"))){select(i);break;}
            }else if(themeHolder!=null)buildThemes(themeHolder,themeCategory);
        });
    }
    private boolean themeAllowed(String id){
        if(!limited())return true;
        JSONArray themes=state.optJSONArray("themes");Map<String,Integer> positions=new HashMap<>();
        for(int i=0;i<themes.length();i++){JSONObject theme=themes.optJSONObject(i);String category=theme.optString("category");int position=positions.containsKey(category)?positions.get(category):0;positions.put(category,position+1);if(id.equals(theme.optString("id")))return position<3;}
        return false;
    }
    private void refreshFishAccess(){
        if(rows==null)return;
        for(int i=0;i<rows.length();i++){JSONObject r=row(i);String id=r.optString("id");boolean locked=limited()&&i>=6;TextView count=counts.get(id);if(count!=null){count.setText(locked?PondL.t("会员专享"):PondL.t("{0} 条",r.optInt("count")));count.setTextColor(locked?0xffffd78c:MUTED);}ImageView image=cards.get(id);if(image!=null)image.setAlpha(locked?.55f:1f);}
        if(limited()&&selected!=null)for(int i=6;i<rows.length();i++)if(selected.equals(row(i).optString("id"))){selected=null;View details=content.findViewWithTag("editor");if(details!=null)details.setVisibility(View.GONE);break;}
    }
    private GradientDrawable shape(int color,int radius,int stroke){GradientDrawable d=new GradientDrawable();d.setColor(color);d.setCornerRadius(dp(radius));if(stroke!=0)d.setStroke(dp(1),stroke);return d;}
    private LinearLayout column(){LinearLayout l=new LinearLayout(activity);l.setOrientation(LinearLayout.VERTICAL);return l;}
    private LinearLayout horizontal(){LinearLayout l=new LinearLayout(activity);l.setOrientation(LinearLayout.HORIZONTAL);l.setGravity(Gravity.CENTER_VERTICAL);return l;}
    private TextView text(String value,int size,int color){TextView t=new TextView(activity);t.setText(value);t.setTextSize(size);t.setTextColor(color);t.setFontFeatureSettings("kern");t.setIncludeFontPadding(false);t.setTypeface(Typeface.create("sans-serif",Typeface.NORMAL));return t;}
    private Button button(String title,Runnable action){
        Button b=new Button(activity);b.setText(title);b.setTextColor(ACCENT);b.setTextSize(13);b.setAllCaps(false);
        b.setTypeface(Typeface.create("sans-serif-medium",Typeface.NORMAL));b.setIncludeFontPadding(false);
        b.setMinimumWidth(0);b.setMinWidth(0);b.setMinimumHeight(dp(40));b.setMinHeight(dp(40));b.setPadding(dp(14),dp(6),dp(14),dp(6));
        b.setBackground(new RippleDrawable(ColorStateList.valueOf(0x2266d1e0),shape(Color.TRANSPARENT,12,0),null));
        b.setOnClickListener(v->action.run());return b;
    }
    private Button iconButton(String icon,String label,Runnable action){
        Button b=button("",action);b.setPadding(dp(10),dp(10),dp(10),dp(10));b.setContentDescription(label);
        b.setForeground(PondDesign.icon(icon,INK,dp(20)));b.setForegroundGravity(Gravity.CENTER);
        b.setBackground(new RippleDrawable(ColorStateList.valueOf(0x3366d1e0),shape(0x122ba3be,12,0x224c8097),null));
        b.setLayoutParams(new LinearLayout.LayoutParams(dp(40),dp(40)));return b;
    }
    private void primary(Button b){b.setTextColor(NAVY);b.setBackground(new RippleDrawable(ColorStateList.valueOf(0x55ffffff),shape(ACCENT,12,0),null));}
    private GradientDrawable surface(){GradientDrawable d=new GradientDrawable(GradientDrawable.Orientation.TL_BR,new int[]{0xff142e43,0xff0b1c2e});d.setCornerRadius(dp(24));d.setStroke(dp(1),0x47668ca1);return d;}
    private LinearLayout modalShell(String title,String subtitle,String icon,Runnable close){
        LinearLayout shell=column();shell.setBackground(surface());shell.setClipToOutline(true);
        LinearLayout header=horizontal();header.setPadding(dp(20),dp(12),dp(14),dp(12));
        ImageView glyph=new ImageView(activity);glyph.setImageDrawable(PondDesign.icon(icon,ACCENT,dp(22)));glyph.setPadding(dp(9),dp(9),dp(9),dp(9));glyph.setBackground(shape(0x1629bac1,13,0x224aafc0));header.addView(glyph,new LinearLayout.LayoutParams(dp(40),dp(40)));
        LinearLayout titles=column();titles.setPadding(dp(12),0,0,0);TextView name=text(title,19,INK);name.setTypeface(Typeface.create("sans-serif-medium",0));titles.addView(name);
        if(!subtitle.isEmpty()){TextView note=text(subtitle,11,MUTED);note.setPadding(0,dp(4),0,0);titles.addView(note);}weight(header,titles);
        header.addView(iconButton("close",PondL.t("关闭"),close));shell.addView(header);divider(shell);return shell;
    }
    private void present(Dialog d,View view,int width,int height){
        d.requestWindowFeature(Window.FEATURE_NO_TITLE);d.setContentView(view);d.show();view.setAlpha(0);view.setTranslationY(dp(10));view.animate().alpha(1).translationY(0).setDuration(170).start();Window w=d.getWindow();if(w==null)return;
        w.setBackgroundDrawableResource(android.R.color.transparent);w.addFlags(WindowManager.LayoutParams.FLAG_DIM_BEHIND);
        WindowManager.LayoutParams p=w.getAttributes();p.dimAmount=.48f;p.gravity=Gravity.CENTER;w.setAttributes(p);
        w.setLayout(Math.max(dp(260),Math.min(dp(width),root.getWidth()-dp(40+insets[1]+insets[3]))),height<0?height:Math.min(dp(height),root.getHeight()-dp(32+insets[0]+insets[2])));
    }
    private void confirm(String title,String detail,String action,Runnable accepted){
        Dialog d=new Dialog(activity);auxiliaryDialog=d;LinearLayout shell=modalShell(title,"","reset",d::dismiss);
        TextView body=text(detail,14,MUTED);body.setLineSpacing(dp(4),1);body.setPadding(dp(22),dp(18),dp(22),dp(18));shell.addView(body);
        LinearLayout footer=horizontal();footer.setGravity(Gravity.RIGHT);footer.setPadding(dp(16),0,dp(18),dp(16));footer.addView(button(PondL.t("取消"),d::dismiss));Button yes=button(action,()->{d.dismiss();accepted.run();});primary(yes);if(action.startsWith(PondL.t("放弃"))){yes.setTextColor(0xfff2b2a6);yes.setBackground(new RippleDrawable(ColorStateList.valueOf(0x33f2b2a6),shape(0x22c9786a,12,0x44d58d7f),null));}footer.addView(yes);shell.addView(footer);present(d,shell,440,-2);
    }
    private void weight(LinearLayout parent,View child){parent.addView(child,new LinearLayout.LayoutParams(0,ViewGroup.LayoutParams.WRAP_CONTENT,1));}
    private ScrollView scroll(View child){ScrollView s=new ScrollView(activity);s.setFillViewport(false);s.addView(child);return s;}
    private void divider(LinearLayout parent){View line=new View(activity);line.setBackgroundColor(Color.argb(30,220,240,255));parent.addView(line,new LinearLayout.LayoutParams(-1,dp(1)));}
    private void showMenu(){
        if(!ready)return;LinearLayout actions=column();actions.setPadding(dp(8),dp(8),dp(8),dp(8));actions.setBackground(surface());
        menuEntry(actions,PondL.t("鱼群"),PondL.t("数量、大小与颜色"),"fish",()->{popup.dismiss();open(true);});
        divider(actions);menuEntry(actions,PondL.t("设置"),PondL.t("水景、声音与互动"),"settings",()->{popup.dismiss();open(false);});
        popup=new PopupWindow(actions,dp(236),-2,true);popup.setBackgroundDrawable(shape(NAVY,24,0));popup.setElevation(dp(20));popup.setOutsideTouchable(true);popup.showAsDropDown(menu,-dp(188),dp(10));
    }
    private void menuEntry(LinearLayout parent,String title,String detail,String icon,Runnable click){
        LinearLayout row=horizontal();row.setPadding(dp(12),dp(12),dp(12),dp(12));row.setBackground(new RippleDrawable(ColorStateList.valueOf(0x2266d1e0),shape(Color.TRANSPARENT,14,0),null));
        ImageView glyph=new ImageView(activity);glyph.setImageDrawable(PondDesign.icon(icon,ACCENT,dp(24)));row.addView(glyph,new LinearLayout.LayoutParams(dp(28),dp(28)));
        LinearLayout labels=column();labels.setPadding(dp(12),0,0,0);labels.addView(text(title,15,INK));TextView note=text(detail,11,MUTED);note.setPadding(0,dp(5),0,0);labels.addView(note);weight(row,labels);
        ImageView arrow=new ImageView(activity);arrow.setImageDrawable(PondDesign.icon("chevron",MUTED,dp(16)));row.addView(arrow,new LinearLayout.LayoutParams(dp(16),dp(16)));row.setOnClickListener(v->click.run());parent.addView(row);
    }
    private void open(boolean fish){
        menu.setEnabled(false);
        request("snapshot",new JSONObject(),(result,error)->{
            menu.setEnabled(true);if(error!=null){message(error);return;}accept(result);
            try{rows=new JSONArray(result.getJSONArray("species").toString());}catch(JSONException e){message(PondL.t("无法读取鱼群"));return;}
            fishPanel=fish;dirty=false;saving=false;selected=null;cards.clear();counts.clear();tiles.clear();editorImage=null;themeHolder=null;themeCategory=null;
            dialog=new Dialog(activity){@Override public void cancel(){requestClose();}};
            dialog.requestWindowFeature(Window.FEATURE_NO_TITLE);dialog.setCanceledOnTouchOutside(true);
            LinearLayout shell=modalShell(fish?PondL.t("我的鱼群"):PondL.t("水景设置"),fish?PondL.t("选择鱼儿，定制你的水族馆"):PondL.t("让画面与声音随心变化"),fish?"fish":"settings",this::requestClose);
            content=column();shell.addView(content,new LinearLayout.LayoutParams(-1,0,1));
            if(fish)buildFish(shell);else buildSettings();dialog.setContentView(shell);dialog.show();
            Window w=dialog.getWindow();if(w!=null){w.setBackgroundDrawableResource(android.R.color.transparent);w.addFlags(WindowManager.LayoutParams.FLAG_DIM_BEHIND);WindowManager.LayoutParams p=w.getAttributes();p.dimAmount=.42f;p.gravity=Gravity.CENTER;w.setAttributes(p);w.setLayout(Math.min(dp(900),root.getWidth()-dp(32+insets[1]+insets[3])),Math.min(dp(540),root.getHeight()-dp(28+insets[0]+insets[2])));}
            request("panel",object("open",true),(r,e)->{});
        });
    }
    boolean closePanel(){if(auxiliaryDialog!=null&&auxiliaryDialog.isShowing()){auxiliaryDialog.dismiss();return true;}if(colorDialog!=null&&colorDialog.isShowing()){colorDialog.dismiss();return true;}if(dialog!=null&&dialog.isShowing()){requestClose();return true;}return false;}
    private void requestClose(){
        if(saving)return;
        if(fishPanel&&dirty)confirm(PondL.t("放弃这些修改？"),PondL.t("鱼群调整还没有保存，关闭后将恢复原来的配置。"),PondL.t("放弃修改"),this::dismiss);
        else dismiss();
    }
    private void dismiss(){flushSettings();if(dialog!=null)dialog.dismiss();dialog=null;main.removeCallbacks(previewWrite==null?()->{}:previewWrite);request("panel",object("open",false),(r,e)->{});}
    private JSONObject row(int i){return rows.optJSONObject(i);}
    private void buildFish(LinearLayout shell){
        LinearLayout body=horizontal();body.setGravity(Gravity.TOP);body.setPadding(dp(14),dp(10),dp(14),dp(8));
        GridLayout grid=new GridLayout(activity);grid.setColumnCount(3);
        for(int i=0;i<rows.length();i++){
            final int index=i;JSONObject r=row(i);String id=r.optString("id");LinearLayout tile=column();tile.setGravity(Gravity.CENTER);tile.setPadding(dp(5),dp(7),dp(5),dp(7));
            ImageView image=new ImageView(activity);image.setScaleType(ImageView.ScaleType.FIT_CENTER);image.setImageBitmap(decode(r.optString("preview")));tile.addView(image,new LinearLayout.LayoutParams(-1,dp(44)));
            tile.addView(text(r.optString("name"),14,INK));TextView count=text(PondL.t("{0} 条",r.optInt("count")),12,MUTED);tile.addView(count);
            tile.setContentDescription(r.optString("name"));tile.setOnClickListener(v->select(index));
            GridLayout.LayoutParams p=new GridLayout.LayoutParams(GridLayout.spec(GridLayout.UNDEFINED),GridLayout.spec(GridLayout.UNDEFINED,1f));p.width=0;p.setMargins(dp(4),dp(4),dp(4),dp(4));grid.addView(tile,p);
            cards.put(id,image);counts.put(id,count);tiles.put(id,tile);tile.setBackground(shape(Color.argb(10,255,255,255),14,Color.argb(20,255,255,255)));
        }
        ScrollView gallery=scroll(grid);body.addView(gallery,new LinearLayout.LayoutParams(0,-1,.58f));
        editor=column();editor.setPadding(dp(12),dp(10),dp(12),dp(10));editor.setBackground(shape(Color.argb(10,255,255,255),14,0));ScrollView details=scroll(editor);editor.setLayoutParams(new FrameLayout.LayoutParams(-1,-2));details.setVisibility(View.GONE);details.setTag("editor");LinearLayout.LayoutParams detailLayout=new LinearLayout.LayoutParams(0,-1,.42f);detailLayout.leftMargin=dp(12);body.addView(details,detailLayout);content.addView(body,new LinearLayout.LayoutParams(-1,-1));
        divider(shell);LinearLayout footer=horizontal();fishFooter=footer;footer.setPadding(dp(18),dp(6),dp(12),dp(6));totalLabel=text("",13,MUTED);weight(footer,totalLabel);
        footer.addView(button(PondL.t("恢复默认"),()->confirm(PondL.t("恢复默认鱼群？"),PondL.t("前 6 个品种各 1 条、100% 大小和原色，点击保存后生效。"),PondL.t("恢复默认"),this::resetSchool)));
        saveButton=button(PondL.t("保存鱼群"),()->saveSchool());primary(saveButton);footer.addView(saveButton);shell.addView(footer);refreshFishAccess();updateTotal();
    }
    private Bitmap decode(String data){try{byte[] bytes=Base64.decode(data.substring(data.indexOf(',')+1),Base64.DEFAULT);return BitmapFactory.decodeByteArray(bytes,0,bytes.length);}catch(Exception e){return null;}}
    private void select(int index){
        if(limited()&&index>=6){fishUpgrade();return;}
        selected=row(index).optString("id");for(Map.Entry<String,LinearLayout> e:tiles.entrySet())e.getValue().setBackground(shape(e.getKey().equals(selected)?Color.argb(30,102,209,224):Color.argb(10,255,255,255),14,e.getKey().equals(selected)?ACCENT:Color.argb(20,255,255,255)));
        View details=content.findViewWithTag("editor");details.setVisibility(View.VISIBLE);editor.removeAllViews();JSONObject r=row(index);
        LinearLayout identity=horizontal();TextView name=text(r.optString("name"),18,INK);name.setTypeface(Typeface.create("sans-serif-medium",0));weight(identity,name);TextView badge=text(PondL.t("正在编辑"),10,ACCENT);identity.addView(badge);editor.addView(identity);
        editorImage=new ImageView(activity);editorImage.setScaleType(ImageView.ScaleType.FIT_CENTER);editorImage.setImageBitmap(decode(r.optString("preview")));editorImage.setBackground(shape(0x1828a5b4,16,0x173b829b));LinearLayout.LayoutParams imageLayout=new LinearLayout.LayoutParams(-1,dp(68));imageLayout.setMargins(0,dp(10),0,dp(12));editor.addView(editorImage,imageLayout);
        LinearLayout quantity=horizontal();weight(quantity,text(PondL.t("数量"),13,MUTED));LinearLayout stepper=horizontal();stepper.setPadding(dp(3),dp(3),dp(3),dp(3));stepper.setBackground(shape(0xff102a40,14,0x35578097));
        TextView number=text(String.valueOf(r.optInt("count")),18,INK);number.setGravity(Gravity.CENTER);number.setTypeface(Typeface.create("sans-serif-medium",0));number.setMinWidth(dp(42));
        Button minus=iconButton("minus",PondL.t("减少数量"),()->changeCount(r,-1,number));Button plus=iconButton("plus",PondL.t("增加数量"),()->changeCount(r,1,number));stepper.addView(minus);stepper.addView(number);stepper.addView(plus);quantity.addView(stepper);editor.addView(quantity);
        slider(editor,PondL.t("体型大小"),r.optDouble("size",1),.5,5,.01,true,value->{put(r,"size",value);put(r,"resize",true);dirty=true;});
        LinearLayout range=horizontal();weight(range,text("50%",10,MUTED));Button resetSize=button("100%",()->{put(r,"size",1);put(r,"resize",true);dirty=true;select(index);});resetSize.setCompoundDrawables(PondDesign.icon("reset",ACCENT,dp(15)),null,null,null);resetSize.setCompoundDrawablePadding(dp(6));range.addView(resetSize);TextView upper=text("500%",10,MUTED);upper.setGravity(Gravity.RIGHT);weight(range,upper);editor.addView(range);
        LinearLayout colorRow=horizontal();weight(colorRow,text(PondL.t("鱼身颜色"),13,MUTED));colorControl=button("",()->showColor(r));colorRow.addView(colorControl);editor.addView(colorRow);updateColorControl(r);
        Button resetColor=button(PondL.t("恢复原色"),()->{put(r,"color",null);put(r,"recolor",true);put(r,"preview",r.optString("naturalPreview"));dirty=true;showPreview(r);});resetColor.setCompoundDrawables(PondDesign.icon("reset",ACCENT,dp(15)),null,null,null);resetColor.setCompoundDrawablePadding(dp(6));editor.addView(resetColor);
        TextView note=text(PondL.t("100% 为默认体型 · 数量为 0 时移出"),10,MUTED);note.setPadding(0,dp(6),0,dp(6));editor.addView(note);
    }
    private void updateColorControl(JSONObject r){
        if(colorControl==null||!r.optString("id").equals(selected))return;String hex=r.isNull("color")?r.optString("base"):r.optString("color");
        colorControl.setText(r.isNull("color")?PondL.t("原色"):hex.toUpperCase(java.util.Locale.ROOT));colorControl.setGravity(Gravity.START|Gravity.CENTER_VERTICAL);colorControl.setTextSize(12);colorControl.setTypeface(Typeface.MONOSPACE);
        try{GradientDrawable dot=shape(Color.parseColor(hex),10,0x88ffffff);dot.setSize(dp(18),dp(18));dot.setBounds(0,0,dp(18),dp(18));colorControl.setCompoundDrawables(dot,null,PondDesign.icon("chevron",MUTED,dp(18)),null);colorControl.setCompoundDrawablePadding(dp(8));}catch(IllegalArgumentException ignored){}
    }
    private void changeCount(JSONObject r,int delta,TextView number){if(delta>0&&limited()&&fishCount()>=6){countUpgrade();return;}put(r,"count",Math.max(0,Math.min(maxFish,r.optInt("count")+delta)));number.setText(String.valueOf(r.optInt("count")));dirty=true;refreshFishAccess();updateTotal();}
    private void updateTotal(){int total=fishCount(),limit=fishLimit();totalLabel.setText(PondL.t("共 {0} / {1} 条",total,limit)+(total>limit?PondL.t(" · 请减少数量"):total==0?PondL.t(" · 保存后清空鱼群"):""));totalLabel.setTextColor(total>limit?Color.rgb(255,130,130):MUTED);saveButton.setEnabled((total<=limit||limited())&&!saving);}
    private void resetSchool(){for(int i=0;i<rows.length();i++){JSONObject r=row(i);put(r,"count",r.optInt("defaultCount"));put(r,"size",1);put(r,"color",null);put(r,"resize",true);put(r,"recolor",true);put(r,"preview",r.optString("naturalPreview"));showPreview(r);}dirty=true;refreshFishAccess();updateTotal();if(selected!=null)for(int i=0;i<rows.length();i++)if(row(i).optString("id").equals(selected)){select(i);break;}}
    private void saveSchool(){if(limited()){for(int i=6;i<rows.length();i++)if(row(i).optInt("count")>0){fishUpgrade();return;}if(fishCount()>6){countUpgrade();return;}}JSONArray plans=new JSONArray();for(int i=0;i<rows.length();i++){JSONObject r=row(i),p=object("species",r.optString("id"));for(String k:new String[]{"count","size","color"})put(p,k,r.opt(k));put(p,"resize",r.optBoolean("resize",false));put(p,"recolor",r.optBoolean("recolor",false));plans.put(p);}saving=true;enableTree(content,false);enableTree(fishFooter,false);saveButton.setText(PondL.t("保存中…"));updateTotal();request("school",object("plans",plans),(result,error)->{saving=false;enableTree(content,true);enableTree(fishFooter,true);if(error!=null){message(error);saveButton.setText(PondL.t("保存鱼群"));updateTotal();return;}accept(result);dirty=false;dismiss();});}
    private void enableTree(View view,boolean enabled){view.setEnabled(enabled);if(view instanceof ViewGroup){ViewGroup group=(ViewGroup)view;for(int i=0;i<group.getChildCount();i++)enableTree(group.getChildAt(i),enabled);}}
    private void showPreview(JSONObject r){updateColorControl(r);String id=r.optString("id");Bitmap bitmap=decode(r.optString("preview"));ImageView card=cards.get(id);if(card!=null)card.setImageBitmap(bitmap);if(id.equals(selected)&&editorImage!=null)editorImage.setImageBitmap(bitmap);if(id.equals(colorSpecies)&&colorImage!=null)colorImage.setImageBitmap(bitmap);}
    private void preview(JSONObject r){
        if(previewWrite!=null)main.removeCallbacks(previewWrite);String color=r.optString("color"),id=r.optString("id");
        previewWrite=()->request("preview",objectWithColor(id,color),(result,error)->{if(dialog==null||!color.equals(r.optString("color")))return;if(error!=null){message(error);return;}put(r,"preview",result.optString("preview"));showPreview(r);});main.postDelayed(previewWrite,80);
    }
    private JSONObject objectWithColor(String id,String color){JSONObject p=object("species",id);put(p,"color",color);return p;}
    private void showColor(JSONObject r){
        float[] hsv=new float[3];try{Color.colorToHSV(Color.parseColor(r.isNull("color")?r.optString("base"):r.optString("color")),hsv);}catch(IllegalArgumentException e){Color.colorToHSV(ACCENT,hsv);}
        Dialog d=new Dialog(activity);colorDialog=d;LinearLayout shell=modalShell(r.optString("name")+PondL.t("颜色"),PondL.t("实时预览 · 保存鱼群后生效"),"color",d::dismiss);
        LinearLayout controls=horizontal();controls.setGravity(Gravity.TOP);controls.setPadding(dp(20),dp(14),dp(20),dp(10));
        LinearLayout stage=column();stage.setPadding(dp(8),dp(8),dp(16),0);ImageView sample=new ImageView(activity);colorImage=sample;colorSpecies=r.optString("id");sample.setScaleType(ImageView.ScaleType.FIT_CENTER);sample.setImageBitmap(decode(r.optString("preview")));sample.setBackground(shape(0x2025a2ae,18,0x333b788b));stage.addView(sample,new LinearLayout.LayoutParams(-1,dp(88)));
        TextView hex=text("",13,INK);hex.setTypeface(Typeface.MONOSPACE);hex.setGravity(Gravity.CENTER);hex.setPadding(0,dp(10),0,dp(12));stage.addView(hex);
        GridLayout palette=new GridLayout(activity);palette.setColumnCount(4);stage.addView(palette);controls.addView(stage,new LinearLayout.LayoutParams(0,-2,.85f));LinearLayout sliders=column();controls.addView(sliders,new LinearLayout.LayoutParams(0,-2,1.15f));
        SeekBar[] bars=new SeekBar[3];Runnable refresh=()->{String value=String.format(java.util.Locale.ROOT,"#%06x",Color.HSVToColor(hsv)&0xffffff);put(r,"color",value);put(r,"recolor",true);dirty=true;hex.setText(value.toUpperCase(java.util.Locale.ROOT));updateColorControl(r);preview(r);};
        hex.setText(String.format(java.util.Locale.ROOT,"#%06X",Color.HSVToColor(hsv)&0xffffff));
        for(int i=0;i<3;i++){final int component=i;slider(sliders,new String[]{PondL.t("色相"),PondL.t("饱和度"),PondL.t("明度")}[i],hsv[i],0,i==0?360:1,i==0?1:.01,i!=0,value->{hsv[component]=(float)value;refresh.run();});LinearLayout block=(LinearLayout)sliders.getChildAt(sliders.getChildCount()-1);bars[i]=(SeekBar)block.getChildAt(1);}
        int[] hues={0xffe9795b,0xffe6b65a,0xffa6d9b5,0xff64c6d1,0xff457bdd,0xff9b8bda,0xffe5a9bf,0xffe5edf1};
        for(int color:hues){Button swatch=button("",()->{Color.colorToHSV(color,hsv);for(int j=0;j<3;j++)bars[j].setProgress(Math.round(hsv[j]*(j==0?1:100)));refresh.run();});swatch.setMinimumHeight(0);swatch.setMinHeight(0);swatch.setBackground(new RippleDrawable(ColorStateList.valueOf(0x66ffffff),shape(color,10,0x55ffffff),null));swatch.setContentDescription(String.format(java.util.Locale.ROOT,PondL.t("颜色 #%06X"),color&0xffffff));GridLayout.LayoutParams p=new GridLayout.LayoutParams();p.width=dp(30);p.height=dp(30);p.setMargins(dp(3),dp(3),dp(3),dp(3));palette.addView(swatch,p);}
        shell.addView(scroll(controls),new LinearLayout.LayoutParams(-1,0,1));LinearLayout footer=horizontal();footer.setGravity(Gravity.RIGHT);footer.setPadding(dp(18),dp(6),dp(18),dp(12));Button done=button(PondL.t("完成选择"),d::dismiss);primary(done);footer.addView(done);shell.addView(footer);present(d,shell,650,360);
    }
    private void heading(LinearLayout parent,String title){TextView t=text(title,15,ACCENT);t.setPadding(0,dp(16),0,dp(8));parent.addView(t);}
    private void refreshAccountSection(){
        if(destroyed || accountSection==null || fishPanel)return;
        accountSection.removeAllViews();
        android.content.SharedPreferences prefs=PondMembership.prefs(activity);
        boolean loggedIn=!prefs.getString("token","").isEmpty();
        boolean member=loggedIn&&prefs.getBoolean("member",false);
        LinearLayout card=column();card.setPadding(dp(16),dp(16),dp(16),dp(16));
        GradientDrawable bg=new GradientDrawable(GradientDrawable.Orientation.TL_BR, member?new int[]{0xff283746,0xff172a3c}:new int[]{0xff173f4c,0xff142a40});
        bg.setCornerRadius(dp(18));bg.setStroke(dp(1),member?0x777b673d:0x55438a9d);card.setBackground(bg);
        LinearLayout identity=horizontal();
        String nickname=prefs.getString("nickname","");
        FrameLayout avatar=new FrameLayout(activity);avatar.setBackground(shape(loggedIn?0x223ccfa5:0xff07c160,14,0));avatar.setClipToOutline(true);avatar.setImportantForAccessibility(View.IMPORTANT_FOR_ACCESSIBILITY_NO_HIDE_DESCENDANTS);
        if(loggedIn){TextView placeholder=text(!nickname.isEmpty()?nickname.substring(0,nickname.offsetByCodePoints(0,1)):"微",20,ACCENT);placeholder.setGravity(Gravity.CENTER);avatar.addView(placeholder,new FrameLayout.LayoutParams(-1,-1));}
        else{ImageView logo=new ImageView(activity);logo.setImageDrawable(PondDesign.icon("wechat",Color.WHITE,dp(28)));logo.setScaleType(ImageView.ScaleType.FIT_CENTER);logo.setPadding(dp(8),dp(8),dp(8),dp(8));avatar.addView(logo,new FrameLayout.LayoutParams(-1,-1));}
        ImageView portrait=new ImageView(activity);portrait.setScaleType(ImageView.ScaleType.CENTER_CROP);portrait.setImportantForAccessibility(View.IMPORTANT_FOR_ACCESSIBILITY_NO);avatar.addView(portrait,new FrameLayout.LayoutParams(-1,-1));identity.addView(avatar,new LinearLayout.LayoutParams(dp(44),dp(44)));
        if(accountAvatars==null)accountAvatars=new PondAvatar();accountAvatars.load(portrait,loggedIn?prefs.getString("avatarUrl",""):"");
        LinearLayout labels=column();labels.setPadding(dp(12),0,dp(8),0);
        if(loggedIn){TextView name=text(nickname.isEmpty()?PondL.t("已登录微信"):nickname,17,INK);
            name.setTypeface(Typeface.create("sans-serif-medium",0));name.setMaxLines(1);name.setEllipsize(android.text.TextUtils.TruncateAt.END);labels.addView(name);}
        TextView subtitle=text(PondL.t(member?"无限制使用所有功能及后续更新":"登录后可同步会员权益"),11,member?0xffdccaa5:MUTED);subtitle.setPadding(0,loggedIn?dp(5):0,0,0);labels.addView(subtitle);weight(identity,labels);
        if(member){TextView badge=text(PondL.t("永久会员"),11,0xffffd78c);badge.setPadding(dp(10),dp(6),dp(10),dp(6));badge.setBackground(shape(0x334c3d24,10,0x777b673d));identity.addView(badge);}
        if(loggedIn){identity.setOnClickListener(v->((MainActivity)activity).membership().openAccount());identity.setFocusable(true);identity.setBackground(new RippleDrawable(ColorStateList.valueOf(0x2266d1e0),shape(Color.TRANSPARENT,12,0),null));}
        else{Button login=button(PondL.t("微信登录"),()->((MainActivity)activity).membership().loginOnly());primary(login);identity.addView(login);}
        card.addView(identity,new LinearLayout.LayoutParams(-1,-2));
        if(!member){
            LinearLayout offer=horizontal();offer.setPadding(0,dp(16),0,dp(8));TextView badge=text(PondL.t("特惠"),11,0xffffd78c);badge.setPadding(dp(8),dp(4),dp(8),dp(4));badge.setBackground(shape(0x334c3d24,7,0));offer.addView(badge);
            TextView price=text(PondL.t("仅需 ¥8，开通永久会员"),18,INK);price.setPadding(dp(8),0,0,0);price.setTypeface(Typeface.create("sans-serif-medium",0));weight(offer,price);card.addView(offer,new LinearLayout.LayoutParams(-1,-2));
            TextView benefits=text(PondL.t("无限制使用所有功能及后续更新"),13,MUTED);benefits.setPadding(0,0,0,dp(12));card.addView(benefits,new LinearLayout.LayoutParams(-1,-2));
            Button upgrade=button(PondL.t(loggedIn?"立即开通":"登录并开通"),()->((MainActivity)activity).membership().openAccount());primary(upgrade);card.addView(upgrade,new LinearLayout.LayoutParams(-1,dp(44)));
        }
        accountSection.addView(card,new LinearLayout.LayoutParams(-1,-2));
    }
    private void buildSettings(){
        LinearLayout fields=column();fields.setPadding(dp(22),dp(2),dp(22),dp(20));content.addView(scroll(fields),new LinearLayout.LayoutParams(-1,-1));
        if(PondDistribution.WECHAT_MEMBERSHIP){accountSection=column();accountSection.setPadding(0,dp(12),0,dp(4));fields.addView(accountSection,new LinearLayout.LayoutParams(-1,-2));refreshAccountSection();((MainActivity)activity).membership().refresh();}
        heading(fields,PondL.t("互动"));toggle(fields,PondL.t("投喂"),"feedOn");toggle(fields,PondL.t("双击鱼跃"),"jumpOn");toggle(fields,PondL.t("声音"),"soundOn");
        heading(fields,PondL.t("水景背景"));LinearLayout categories=horizontal();fields.addView(categories);LinearLayout themes=column();fields.addView(themes);
        themeTabs.clear();for(String[] c:new String[][]{{"pond",PondL.t("池塘")},{"ocean",PondL.t("海底")},{"aquarium",PondL.t("鱼缸")}}){Button tab=button(c[1],()->buildThemes(themes,c[0]));themeTabs.put(c[0],tab);weight(categories,tab);}
        String category="aquarium";JSONArray all=state.optJSONArray("themes");for(int i=0;i<all.length();i++)if(all.optJSONObject(i).optString("id").equals(settings.optString("background")))category=all.optJSONObject(i).optString("category");buildThemes(themes,category);
        heading(fields,PondL.t("画面"));settingSlider(fields,PondL.t("游动速度"),"speed",.3,2,.1,false);choices(fields,PondL.t("画面品质"),"quality",new JSONArray().put(objectWithName("high",PondL.t("细腻 · 60 帧"))).put(objectWithName("eco",PondL.t("节能 · 30 帧"))));
        heading(fields,PondL.t("声音调节"));settingSlider(fields,PondL.t("总音量"),"volume",0,1,.05,true);choices(fields,PondL.t("水声"),"waterType",state.optJSONArray("waterPresets"));settingSlider(fields,PondL.t("水声音量"),"waterVol",0,1,.05,true);choices(fields,PondL.t("禅意音乐"),"music",state.optJSONArray("musicPresets"));settingSlider(fields,PondL.t("音乐音量"),"musicVol",0,1,.05,true);toggle(fields,PondL.t("互动水声"),"sfx");
        heading(fields,PondL.t("动态壁纸"));
        if(PondWeb.hasMiuiWallpaperPermission()){
            TextView note=text(PondWeb.wallpaperAccess(activity)==PondWeb.WALLPAPER_ACCESS_DENIED?PondL.t("首次设置前，请先允许系统的「动态壁纸服务」。"):PondL.t("如预览未打开，请检查其他权限中的「动态壁纸服务」。"),12,MUTED);note.setPadding(0,0,0,dp(8));fields.addView(note);
        }
        if(PondDistribution.WECHAT_MEMBERSHIP){ TextView memberNote=text(PondL.t("设置动态壁纸需开通永久会员，¥8 一次购买。开通前请先微信登录。"),12,MUTED); memberNote.setPadding(0,0,0,dp(10));fields.addView(memberNote); }
        fields.addView(button(PondWeb.isOurWallpaper(activity)?PondL.t("查看动态壁纸"):PondL.t("设为动态壁纸"),()->{dismiss();continueWallpaperFlow();}));
        if(PondWeb.hasMiuiWallpaperPermission())fields.addView(button(PondL.t("动态壁纸服务权限设置"),this::showWallpaperPermissionGuide));

    }
    private void continueWallpaperFlow(){
        if(destroyed)return;
        ((MainActivity)activity).requestWallpaper(this::openAuthorizedWallpaper);
    }
    private void openAuthorizedWallpaper(){
        if(destroyed)return;
        if(PondWeb.wallpaperAccess(activity)==PondWeb.WALLPAPER_ACCESS_DENIED){showWallpaperPermissionGuide();return;}
        if(!PondWeb.openWallpaperPicker(activity)){
            String error=activity.getSharedPreferences("pond",Activity.MODE_PRIVATE).getString("wallpaperPickerError",PondL.t("系统没有可用的动态壁纸设置页面。"));
            confirm(PondL.t("无法打开壁纸预览"),error,PondL.t("知道了"),()->{});
        }
    }
    private void showWallpaperPermissionGuide(){
        if(auxiliaryDialog!=null&&auxiliaryDialog.isShowing())return;
        boolean denied=PondWeb.wallpaperAccess(activity)==PondWeb.WALLPAPER_ACCESS_DENIED;
        confirm(denied?PondL.t("开启动态壁纸服务"):PondL.t("检查动态壁纸服务"), PondL.t("请在系统权限页面进入「其他权限」，将「动态壁纸服务」设为允许，再返回 LivingFish 继续设置壁纸。"), PondL.t("去开启"), ()->{
            if(!PondWeb.openWallpaperPermissionSettings(activity))message(PondL.t("请在系统设置 → 应用 → LivingFish → 其他权限中开启动态壁纸服务。"));
        });
    }
    void onWallpaperPermissionReturn(){resumeWallpaperAfterPermission=true;}
    void onHostResume(){
        if(!resumeWallpaperAfterPermission)return;resumeWallpaperAfterPermission=false;
        // Resume once after the user returns; do not repeatedly reopen system screens.
        main.post(this::continueWallpaperFlow);
    }
    void onWallpaperPreviewResult(int result){
        if(result==Activity.RESULT_CANCELED && PondWeb.hasMiuiWallpaperPermission()
                && PondWeb.wallpaperAccess(activity)!=PondWeb.WALLPAPER_ACCESS_ALLOWED){
            // Some OEM pickers finish without throwing when authorization is missing.
            resumeWallpaperAfterPermission=false;main.post(this::showWallpaperPermissionGuide);
        }
    }
    private JSONObject objectWithName(String id,String name){JSONObject p=object("id",id);put(p,"name",name);return p;}
    private void toggle(LinearLayout parent,String label,String key){Switch control=new Switch(activity);control.setText(label);control.setTextSize(15);control.setTextColor(INK);control.setPadding(0,dp(12),0,dp(12));control.setThumbTintList(new ColorStateList(new int[][]{new int[]{android.R.attr.state_checked},new int[]{}},new int[]{0xffbcf1ed,0xff91a7b5}));control.setTrackTintList(new ColorStateList(new int[][]{new int[]{android.R.attr.state_checked},new int[]{}},new int[]{0xff258c99,0xff284455}));control.setChecked(settings.optBoolean(key));control.setOnCheckedChangeListener((v,checked)->updateSetting(key,checked));parent.addView(control,new LinearLayout.LayoutParams(-1,-2));}
    private void slider(LinearLayout parent,String title,double value,double min,double max,double step,boolean percent,Changed changed){
        LinearLayout block=column();block.setPadding(0,dp(10),0,dp(2));LinearLayout caption=horizontal();weight(caption,text(title,13,MUTED));TextView label=text("",13,INK);label.setTypeface(Typeface.create("sans-serif-medium",0));caption.addView(label);block.addView(caption);
        SeekBar bar=new SeekBar(activity);bar.setContentDescription(title);bar.setMax((int)Math.round((max-min)/step));bar.setProgress((int)Math.round((Math.max(min,Math.min(max,value))-min)/step));bar.setPadding(dp(8),0,dp(8),0);bar.setSplitTrack(false);bar.setTickMark(null);
        GradientDrawable track=shape(0xff284458,3,0);track.setSize(dp(160),dp(4));GradientDrawable fill=shape(ACCENT,3,0);fill.setSize(dp(160),dp(4));LayerDrawable progress=new LayerDrawable(new android.graphics.drawable.Drawable[]{track,new ClipDrawable(fill,Gravity.LEFT,ClipDrawable.HORIZONTAL)});progress.setId(0,android.R.id.background);progress.setId(1,android.R.id.progress);progress.setLayerHeight(0,dp(4));progress.setLayerHeight(1,dp(4));progress.setLayerGravity(0,Gravity.CENTER_VERTICAL|Gravity.FILL_HORIZONTAL);progress.setLayerGravity(1,Gravity.CENTER_VERTICAL|Gravity.FILL_HORIZONTAL);bar.setProgressDrawable(progress);GradientDrawable thumb=shape(ACCENT,20,INK);thumb.setSize(dp(16),dp(16));bar.setThumb(thumb);
        java.util.function.DoubleConsumer show=v->label.setText(percent?Math.round(v*100)+"%":String.format(java.util.Locale.ROOT,title.equals(PondL.t("色相"))?"%.0f°":"%.1f×",v));show.accept(value);
        bar.setOnSeekBarChangeListener(new SeekBar.OnSeekBarChangeListener(){public void onStartTrackingTouch(SeekBar s){}public void onStopTrackingTouch(SeekBar s){}public void onProgressChanged(SeekBar s,int p,boolean user){double n=Math.round((min+p*step)*100)/100.0;show.accept(n);if(user)changed.value(n);}});block.addView(bar,new LinearLayout.LayoutParams(-1,dp(36)));parent.addView(block,new LinearLayout.LayoutParams(-1,-2));
    }
    private void settingSlider(LinearLayout parent,String title,String key,double min,double max,double step,boolean percent){slider(parent,title,settings.optDouble(key),min,max,step,percent,value->updateSetting(key,value));}
    private void choices(LinearLayout parent,String title,String key,JSONArray options){
        LinearLayout line=horizontal();weight(line,text(title,15,INK));Button choice=button("",()->{});line.addView(choice);parent.addView(line);
        int selectedIndex=0;String[] labels=new String[options.length()];for(int i=0;i<options.length();i++){JSONObject option=options.optJSONObject(i);labels[i]=option.optString("name");if(option.optString("id").equals(settings.optString(key)))selectedIndex=i;}
        choice.setText(labels[selectedIndex]);choice.setGravity(Gravity.START|Gravity.CENTER_VERTICAL);choice.setCompoundDrawables(null,null,PondDesign.icon("down",MUTED,dp(18)),null);choice.setCompoundDrawablePadding(dp(10));choice.setTextColor(INK);choice.setBackground(new RippleDrawable(ColorStateList.valueOf(0x2266d1e0),shape(0x082ba3be,12,0x255e91a5),null));
        choice.setOnClickListener(v->showChoices(title,key,options,choice));
    }
    private void showChoices(String title,String key,JSONArray options,Button selectedButton){
        Dialog d=new Dialog(activity);auxiliaryDialog=d;String icon=key.equals("music")?"music":key.equals("quality")?"display":"water";
        LinearLayout shell=modalShell(title,PondL.t("轻点选用，立即生效"),icon,d::dismiss);LinearLayout list=column();list.setPadding(dp(14),dp(8),dp(14),dp(14));View selectedRow=null;
        for(int i=0;i<options.length();i++){JSONObject option=options.optJSONObject(i);String id=option.optString("id");boolean checked=id.equals(settings.optString(key));LinearLayout row=horizontal();row.setPadding(dp(14),dp(13),dp(14),dp(13));row.setBackground(new RippleDrawable(ColorStateList.valueOf(0x2266d1e0),shape(checked?0x1837b8c6:Color.TRANSPARENT,14,checked?0x555dc2d0:0),null));LinearLayout labels=column();labels.addView(text(option.optString("name"),15,checked?ACCENT:INK));String note=choiceNote(id);if(!note.isEmpty()){TextView description=text(note,11,MUTED);description.setPadding(0,dp(5),0,0);labels.addView(description);}weight(row,labels);
            ImageView check=new ImageView(activity);check.setPadding(dp(3),dp(3),dp(3),dp(3));check.setImageDrawable(checked?PondDesign.icon("check",NAVY,dp(16)):null);check.setBackground(shape(checked?ACCENT:Color.TRANSPARENT,20,checked?0:0x44648496));row.addView(check,new LinearLayout.LayoutParams(dp(22),dp(22)));LinearLayout.LayoutParams rp=new LinearLayout.LayoutParams(-1,-2);rp.setMargins(0,dp(3),0,dp(3));list.addView(row,rp);row.setSelected(checked);row.setContentDescription(option.optString("name")+(checked?PondL.t("，已选择"):""));row.setOnClickListener(v->{updateSetting(key,id);selectedButton.setText(option.optString("name"));d.dismiss();});if(checked)selectedRow=row;
        }
        ScrollView scroller=scroll(list);shell.addView(scroller,new LinearLayout.LayoutParams(-1,0,1));present(d,shell,460,420);View target=selectedRow;if(target!=null)scroller.post(()->scroller.smoothScrollTo(0,Math.max(0,target.getTop()-dp(80))));
    }
    private String choiceNote(String id){
        switch(id){case "stream":return PondL.t("连续流水 · 柔和起伏");case "spring":return PondL.t("清脆水滴 · 山泉回声");case "cascade":return PondL.t("层叠落水 · 饱满水流");case "lapping":return PondL.t("轻拍池岸 · 慢慢荡漾");case "bamboo":return PondL.t("竹筒敲击 · 细水流淌");case "ocean":return PondL.t("潮汐起伏 · 低沉海浪");case "bubbles":return PondL.t("气泡成簇 · 轻盈水声");case "fountain":return PondL.t("水珠飞落 · 庭院喷泉");case "cave":return PondL.t("稀疏滴水 · 岩洞回响");case "underwater":return PondL.t("低频水流 · 深水氛围");case "high":return PondL.t("细腻水面 · 最高 60 帧");case "eco":return PondL.t("降低功耗 · 最高 30 帧");case "guqin":return PondL.t("温润拨弦 · 疏落琴音");case "bowl":return PondL.t("绵长共鸣 · 空灵余韵");case "chimes":return PondL.t("清亮风铃 · 轻盈回声");case "piano":return PondL.t("柔和琴键 · 悠远和声");case "kalimba":return PondL.t("清脆拨片 · 温暖木音");case "handpan":return PondL.t("圆润敲击 · 手碟共鸣");case "flute":return PondL.t("悠扬竹笛 · 轻柔气息");case "pad":return PondL.t("缓慢铺陈 · 氛围长音");default:return "";}
    }

    private void buildThemes(LinearLayout holder,String category){
        themeHolder=holder;themeCategory=category;
        for(Map.Entry<String,Button> tab:themeTabs.entrySet()){boolean active=tab.getKey().equals(category);tab.getValue().setSelected(active);tab.getValue().setTextColor(active?ACCENT:MUTED);tab.getValue().setTypeface(null,active?android.graphics.Typeface.BOLD:android.graphics.Typeface.NORMAL);tab.getValue().setBackground(new RippleDrawable(ColorStateList.valueOf(0x2266d1e0),shape(active?0x1c3eb7c5:Color.TRANSPARENT,12,active?0x335ca1b2:0),null));}
        holder.removeAllViews();GridLayout grid=new GridLayout(activity);grid.setColumnCount(3);JSONArray themes=state.optJSONArray("themes");
        for(int i=0;i<themes.length();i++){JSONObject theme=themes.optJSONObject(i);if(!category.equals(theme.optString("category")))continue;String id=theme.optString("id");LinearLayout tile=column();tile.setPadding(dp(4),dp(4),dp(4),dp(4));ImageView image=new ImageView(activity);image.setScaleType(ImageView.ScaleType.CENTER_CROP);
            try(InputStream in=activity.getAssets().open(id.equals("lotus")?"assets/pond.jpg":"assets/backgrounds/thumbs/"+id+".jpg")){image.setImageBitmap(BitmapFactory.decodeStream(in));}catch(Exception e){message(PondL.t("背景预览读取失败"));}
            boolean locked=!themeAllowed(id);image.setAlpha(locked?.6f:1f);
            image.setBackground(shape(NAVY,12,0));image.setClipToOutline(true);tile.addView(image,new LinearLayout.LayoutParams(-1,dp(86)));LinearLayout caption=horizontal();caption.setPadding(dp(6),dp(9),dp(6),dp(5));weight(caption,text(theme.optString("name"),13,INK));if(locked){caption.addView(text(PondL.t("会员"),10,0xffffd78c));}else if(id.equals(settings.optString("background"))){ImageView check=new ImageView(activity);check.setImageDrawable(PondDesign.icon("check",ACCENT,dp(16)));caption.addView(check,new LinearLayout.LayoutParams(dp(16),dp(16)));}tile.addView(caption);tile.setContentDescription(theme.optString("name")+(locked?" · "+PondL.t("会员专享"):""));tile.setBackground(shape(Color.TRANSPARENT,12,id.equals(settings.optString("background"))?ACCENT:0));tile.setOnClickListener(v->{if(!themeAllowed(id)){themeUpgrade();return;}updateSetting("background",id);buildThemes(holder,category);});GridLayout.LayoutParams p=new GridLayout.LayoutParams(GridLayout.spec(GridLayout.UNDEFINED),GridLayout.spec(GridLayout.UNDEFINED,1f));p.width=0;p.setMargins(dp(4),dp(4),dp(4),dp(4));grid.addView(tile,p);
        }holder.addView(grid,new LinearLayout.LayoutParams(-1,-2));
    }
    private void updateSetting(String key,Object value){if("background".equals(key)&&!themeAllowed(String.valueOf(value))){themeUpgrade();return;}put(settings,key,value);settingsDirty=true;settingsRevision++;if(settingsWrite!=null)main.removeCallbacks(settingsWrite);settingsWrite=this::flushSettings;main.postDelayed(settingsWrite,150);}
    void flushSettings(){
        if(settingsWrite!=null)main.removeCallbacks(settingsWrite);if(!settingsDirty||settings==null)return;settingsDirty=false;int revision=settingsRevision;
        request("settings",copy(settings),(result,error)->{if(revision!=settingsRevision)return;if(error!=null){message(error);request("snapshot",new JSONObject(),(snapshot,failure)->{if(failure==null&&revision==settingsRevision){accept(snapshot);if(dialog!=null&&!fishPanel){content.removeAllViews();buildSettings();}}});}else settings=result.optJSONObject("settings");});
    }
    void destroy(){if(PondDistribution.WECHAT_MEMBERSHIP)PondMembership.prefs(activity).unregisterOnSharedPreferenceChangeListener(accountChanged);if(accountAvatars!=null)accountAvatars.destroy();accountSection=null;destroyed=true;main.removeCallbacksAndMessages(null);pending.clear();if(auxiliaryDialog!=null)auxiliaryDialog.dismiss();if(colorDialog!=null)colorDialog.dismiss();if(dialog!=null)dialog.dismiss();if(popup!=null)popup.dismiss();root.removeView(menu);web.removeJavascriptInterface("PondNative");}
}
