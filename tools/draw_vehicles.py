"""Picture atlas for vehicles: blinds, adverts, plates, livery. python draw_vehicles.py <font dir> <out>"""
import sys; sys.argv=[sys.argv[0],sys.argv[1],sys.argv[2]]
import glob; from PIL import Image,ImageDraw,ImageFont
F,O=sys.argv[1:3]; W=2048; U=W//16; im=Image.new('RGB',(W,W),'#111'); font=lambda n,s:ImageFont.truetype([f for f in glob.glob(F+'/*') if n.lower() in f.lower()][0],s)
def text(box,n,t,fill,pad=.86):
    x0,y0,x1,y1=box; s=int((y1-y0)*1.4)
    while s>8:
        f=font(n,s); b=f.getbbox(t)
        if b[2]-b[0]<=(x1-x0)*pad and b[3]-b[1]<=(y1-y0)*.74: break
        s-=3
    ImageDraw.Draw(im).text(((x0+x1)/2-(b[0]+b[2])/2,(y0+y1)/2-(b[1]+b[3])/2),t,font=f,fill=fill)
d=ImageDraw.Draw(im)
d.rectangle((0,0,767,2*U-1),fill='#050505'); text((0,0,768,2*U),'Oswald','Quayside & Embankment','#ffb51f'); d.rectangle((768,0,1023,2*U-1),fill='#050505'); text((768,0,1024,2*U),'Oswald','78','#ffb51f')
d.rectangle((0,2*U,1023,4*U-1),fill='#f4c20d'); text((20,2*U,760,4*U),'Archivo','GO THE LONG WAY','#141414'); d.ellipse((790,2*U+20,1000,4*U-20),fill='#e02b2b'); text((800,2*U+60,990,4*U-60),'Bebas','ON TWO WHEELS','#fff')
d.rectangle((0,4*U,1023,6*U-1),fill='#0e2a47'); text((20,4*U,700,6*U),'Abril','Tideline Festival','#f4efe2'); text((710,4*U,1010,6*U),'Bebas','ALL SUMMER ON THE RIVER','#7fd4e8')
for x,y,bg in((0,6*U,'#e9e9e4'),(0,7*U,'#e8b400')): d.rectangle((x,y,x+511,y+U-1),fill=bg); text((x+20,y,x+492,y+U),'Oswald','LS27 KRB','#0c0c0c',.95)
d.rectangle((512,6*U,1023,7*U-1),fill='#ffb52a'); text((512,6*U,1024,7*U),'Archivo','TAXI','#1a0e00')
d.rectangle((1024,0,2047,4*U-1),fill='#f3f1ea'); d.polygon([(1024,4*U),(1024,3*U),(2048,2*U+30),(2048,4*U)],fill='#0f6b5c'); text((1060,30,2010,2*U-10),'Archivo','PARCEL FOX','#0f6b5c'); text((1060,2*U-30,1800,3*U-40),'Oswald','ACROSS TOWN BY TEA TIME','#333'); 
im.resize((1024,1024),Image.LANCZOS).save(O,quality=93)
