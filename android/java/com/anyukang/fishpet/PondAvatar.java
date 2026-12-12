package com.anyukang.fishpet;

import android.graphics.Bitmap;
import android.graphics.BitmapFactory;
import android.os.Handler;
import android.os.Looper;
import android.widget.ImageView;
import java.io.ByteArrayOutputStream;
import java.io.InputStream;
import java.net.HttpURLConnection;
import java.net.URL;
import java.util.ArrayList;
import java.util.List;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;

/** Small, in-memory profile image cache. Avatar downloads never block login or payment. */
final class PondAvatar {
    private final ExecutorService worker=Executors.newSingleThreadExecutor();
    private final Handler main=new Handler(Looper.getMainLooper());
    private final List<ImageView> waiting=new ArrayList<>();
    private String currentUrl="";
    private Bitmap cached;
    private boolean loading,closed;

    void load(ImageView view,String url){
        if(closed)return;
        if(!url.equals(currentUrl)){currentUrl=url;cached=null;waiting.clear();loading=false;}
        if(url.isEmpty())return;
        if(cached!=null){view.setImageBitmap(cached);return;}
        waiting.add(view);
        if(loading)return;
        loading=true;
        worker.execute(()->{
            Bitmap image=null;
            try{image=download(url);}catch(Exception ignored){}
            final Bitmap result=image;
            main.post(()->{
                if(closed||!url.equals(currentUrl))return;
                loading=false;cached=result;
                if(result!=null)for(ImageView target:waiting)target.setImageBitmap(result);
                waiting.clear();
            });
        });
    }
    private Bitmap download(String source) throws Exception{
        URL url=new URL(source);
        for(int redirects=0;redirects<4;redirects++){
            if(!"https".equalsIgnoreCase(url.getProtocol()))return null;
            HttpURLConnection connection=(HttpURLConnection)url.openConnection();
            connection.setConnectTimeout(5000);connection.setReadTimeout(5000);connection.setInstanceFollowRedirects(false);
            try{
                int status=connection.getResponseCode();
                if(status>=300&&status<400){String location=connection.getHeaderField("Location");if(location==null)return null;url=new URL(url,location);continue;}
                if(status!=200||connection.getContentLength()>2*1024*1024)return null;
                try(InputStream in=connection.getInputStream();ByteArrayOutputStream bytes=new ByteArrayOutputStream()){
                    byte[] block=new byte[4096];int count;
                    while((count=in.read(block))!=-1){if(bytes.size()+count>2*1024*1024)return null;bytes.write(block,0,count);}
                    byte[] raw=bytes.toByteArray();BitmapFactory.Options options=new BitmapFactory.Options();options.inJustDecodeBounds=true;
                    BitmapFactory.decodeByteArray(raw,0,raw.length,options);
                    if(options.outWidth<1||options.outHeight<1||options.outWidth>8192||options.outHeight>8192)return null;
                    options.inJustDecodeBounds=false;options.inSampleSize=1;
                    while(Math.max(options.outWidth,options.outHeight)/options.inSampleSize>256)options.inSampleSize*=2;
                    return BitmapFactory.decodeByteArray(raw,0,raw.length,options);
                }
            }finally{connection.disconnect();}
        }
        return null;
    }
    void destroy(){closed=true;waiting.clear();cached=null;worker.shutdownNow();main.removeCallbacksAndMessages(null);}
}
