package com.anyukang.fishpet;

import android.graphics.Canvas;
import android.graphics.ColorFilter;
import android.graphics.Paint;
import android.graphics.Path;
import android.graphics.PixelFormat;
import android.graphics.RectF;
import android.graphics.drawable.Drawable;

/** Small scalable outline icons, independent of system fonts and OEM emoji. */
final class PondDesign {
    private PondDesign() {}
    static Drawable icon(String name, int color, int size) { return new Icon(name, color, size); }
    private static final class Icon extends Drawable {
        private final String name;
        private final Paint paint = new Paint(Paint.ANTI_ALIAS_FLAG);
        private final int size;
        Icon(String name, int color, int size) {
            this.name = name; this.size = size;
            paint.setColor(color); paint.setStrokeWidth(1.7f);
            paint.setStrokeCap(Paint.Cap.ROUND); paint.setStrokeJoin(Paint.Join.ROUND);
            paint.setStyle(Paint.Style.STROKE); setBounds(0, 0, size, size);
        }
        private void line(Canvas c, float x, float y, float xx, float yy) { c.drawLine(x,y,xx,yy,paint); }
        @Override public void draw(Canvas canvas) {
            int save=canvas.save();canvas.translate(getBounds().left,getBounds().top);
            canvas.scale(getBounds().width()/24f,getBounds().height()/24f);
            switch(name) {
                case "wechat":
                    Path rear=new Path();rear.addOval(new RectF(1,3,16.5f,15.5f),Path.Direction.CW);
                    rear.moveTo(4.3f,12.5f);rear.lineTo(7.8f,14);rear.lineTo(3.3f,16.6f);rear.close();
                    Path gap=new Path();gap.addOval(new RectF(8.3f,9,24,22),Path.Direction.CW);rear.op(gap,Path.Op.DIFFERENCE);
                    Path rearEyes=new Path();rearEyes.addCircle(6.2f,7.8f,1,Path.Direction.CW);rearEyes.addCircle(11.4f,7.8f,1,Path.Direction.CW);rear.op(rearEyes,Path.Op.DIFFERENCE);
                    Path front=new Path();front.addOval(new RectF(9.4f,10.2f,23,20.8f),Path.Direction.CW);
                    front.moveTo(18,19);front.lineTo(20.4f,18.5f);front.lineTo(21.1f,22.1f);front.close();
                    Path frontEyes=new Path();frontEyes.addCircle(13.8f,14.4f,.85f,Path.Direction.CW);frontEyes.addCircle(18.8f,14.4f,.85f,Path.Direction.CW);front.op(frontEyes,Path.Op.DIFFERENCE);
                    paint.setStyle(Paint.Style.FILL);canvas.drawPath(rear,paint);canvas.drawPath(front,paint);paint.setStyle(Paint.Style.STROKE);break;
                case "more":
                    paint.setStyle(Paint.Style.FILL);
                    for(int x=5;x<=19;x+=7)canvas.drawCircle(x,12,1.65f,paint);
                    paint.setStyle(Paint.Style.STROKE);break;
                case "close": line(canvas,7,7,17,17);line(canvas,17,7,7,17);break;
                case "plus": line(canvas,6,12,18,12);line(canvas,12,6,12,18);break;
                case "minus": line(canvas,6,12,18,12);break;
                case "down": line(canvas,6,9,12,15);line(canvas,12,15,18,9);break;
                case "chevron": line(canvas,9,6,15,12);line(canvas,15,12,9,18);break;
                case "check": line(canvas,5,12,10,17);line(canvas,10,17,19,7);break;
                case "reset":
                    canvas.drawArc(new RectF(5,5,19,19),-70,285,false,paint);
                    line(canvas,4,4,4,10);line(canvas,4,10,10,10);break;
                case "settings":
                    for(int y=6;y<=18;y+=6){float x=y==12?15:9;line(canvas,4,y,x-3,y);line(canvas,x+3,y,20,y);canvas.drawCircle(x,y,2.5f,paint);}break;
                case "music":
                    line(canvas,9,17,9,5);line(canvas,9,5,20,3);line(canvas,20,3,20,15);
                    canvas.drawOval(new RectF(3,15,9,20),paint);canvas.drawOval(new RectF(14,13,20,18),paint);break;
                case "water":
                    for(int y=7;y<=17;y+=5){Path p=new Path();p.moveTo(3,y);p.cubicTo(7,y-4,9,y+4,13,y);p.cubicTo(17,y-4,19,y+4,22,y);canvas.drawPath(p,paint);}break;
                case "display":
                    canvas.drawRoundRect(new RectF(3,4,21,17),3,3,paint);line(canvas,12,17,12,21);line(canvas,8,21,16,21);break;
                case "color":
                    canvas.drawCircle(12,12,8,paint);paint.setStyle(Paint.Style.FILL);
                    canvas.drawCircle(9,8,1.2f,paint);canvas.drawCircle(15,8,1.2f,paint);canvas.drawCircle(8,14,1.2f,paint);
                    paint.setStyle(Paint.Style.STROKE);break;
                default:
                    Path p=new Path();p.moveTo(3,12);p.cubicTo(8,5,14,5,18,9);p.lineTo(22,5);p.lineTo(22,19);p.lineTo(18,15);p.cubicTo(14,19,8,19,3,12);canvas.drawPath(p,paint);
                    canvas.drawCircle(8,11,0.6f,paint);line(canvas,12,7,10,4);line(canvas,12,17,10,20);
            }
            canvas.restoreToCount(save);
        }
        @Override public int getIntrinsicWidth(){return size;}
        @Override public int getIntrinsicHeight(){return size;}
        @Override public void setAlpha(int alpha){paint.setAlpha(alpha);invalidateSelf();}
        @Override public void setColorFilter(ColorFilter filter){paint.setColorFilter(filter);invalidateSelf();}
        @Override @SuppressWarnings("deprecation") public int getOpacity(){return PixelFormat.TRANSLUCENT;}
    }
}
