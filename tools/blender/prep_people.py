"""Step 1 of 2: fits bodies and clothes, packs one texture atlas per person. Run with normal Python (numpy, Pillow)."""
import sys,os,glob,numpy as np
from PIL import Image,ImageFilter,ImageDraw
import scipy.sparse,scipy.sparse.csgraph
sys.path.insert(0,os.path.dirname(__file__)); import mhlib as mh
root,tmp,out=sys.argv[1:4]; only=sys.argv[4:]; mh.init(root); A=mh.ASSETS
P={ # name: gender, age, race, skin, suit, shoes, hair, hat, weight, height
'commuter_m':('male','young','caucasian','middleage_caucasian_male','male_elegantsuit01','shoes03','short02',None,'average',.3),
'commuter_f':('female','young','african','young_african_female','female_elegantsuit01','shoes03','bob01',None,'average',0),
'jacket_m':('male','young','african','young_african_male','male_casualsuit05','shoes01','short01',None,'average',.2),
'jacket_m2':('male','young','asian','young_asian_male','male_casualsuit05','shoes06','short04',None,'average',0),
'shirt_m':('male','young','caucasian','young_caucasian_male','male_casualsuit03','shoes01','short03',None,'average',.1),
'elder_m':('male','old','caucasian','old_caucasian_male','male_casualsuit01','shoes04','short01','fedora01','average',-.2),
'tee_m':('male','young','african','young_african_male','male_casualsuit04','shoes05','afro01',None,'average',.2),
'tee_f':('female','young','caucasian','young_caucasian_female','female_casualsuit01','shoes05','ponytail01',None,'average',0),
'tee_f2':('female','young','asian','young_asian_female','female_casualsuit01','shoes06','long01',None,'average',-.2),
'jog_f':('female','young','african','young_african_female','female_sportsuit01','shoes05','braid01',None,'average',.2),
'work_m':('male','young','asian','middleage_asian_male','male_worksuit01','shoes04','short02',None,'maxweight',0),
'long_m':('male','young','caucasian','young_caucasian_male2','male_casualsuit02','shoes06','short04',None,'average',.4),
'elder_f':('female','old','caucasian','old_caucasian_female','female_elegantsuit01','shoes04','bob02',None,'average',-.2),
'rider':('male','young','caucasian','young_caucasian_male','','shoes05','short04',None,'average',.0),
'rider_b':('male','young','african','young_african_male','','shoes06','short01',None,'average',.2),
}
S=2048
def tex(pat,sz):
    f=glob.glob(pat)
    return Image.open(f[0]).convert('RGBA').resize((sz,sz),Image.LANCZOS) if f else None
for name,(g,age,race,skin,suit,shoes,hair,hat,wt,ht) in P.items():
    if only and name not in only: continue
    bv,vt,fv,ft,fg=mh.body(g,age,race,'average' if wt!='maxweight' else 'max',height=ht)
    J,W,head,tail,wts=mh.rig(bv)
    rider=name.startswith('rider')
    if rider: bv=mh.curl(bv,wts,head,1.0)
    else: bv=mh.curl(bv,wts,head,.28,.5)
    atlas=Image.new('RGBA',(S,S),(90,80,75,255)); nrm=Image.new('RGB',(S,S),(128,128,255)); rgh=Image.new('L',(S,S),200)
    V,UV,F,WW,part=[],[],[],[],[]; n0=0; hide=set()
    def add(v,uv,fv,ft,w,rect,pid,flip=False):
        global n0
        key={}
        for a,b in zip(fv,ft):
            f=[]; c=[]
            for i,t in zip(a,b):
                if i not in key: key[i]=n0; n0+=1; V.append(v[i]); WW.append(w[i]); part.append(pid)
                u,q=uv[t]; u=min(max(u%1.0 if u>1.001 or u<-.001 else u,.002),.998); q=min(max(q%1.0 if q>1.001 or q<-.001 else q,.002),.998)
                c.append(((rect[0]+u*rect[2])/S,1-(rect[1]+(1-q)*rect[2])/S)); f.append(key[i])
            F.append(f); UV.append(c+[(0,0)]*(4-len(c)))
    def item(path,rect,pid):
        v,uv,cv,ct,h,idx,w=mh.fit(path,bv); hide.update(h)
        add(v,uv,cv,ct,(W[idx]*np.clip(w,0,1)[:,:,None]).sum(1)/np.maximum(np.clip(w,0,1).sum(1),1e-6)[:,None],rect,pid)
    sk=tex(f'{A}/skins/{skin}/*diffuse*.png',1024) or tex(f'{A}/skins/{skin}/*.png',1024)
    atlas.paste(sk,(0,0)); rgh.paste(135,(0,0,1024,1024))
    if suit:
        c=tex(f'{A}/clothes/{suit}/*diffuse*.png',1024); al=c.getchannel('A'); a=np.asarray(c.convert('RGB')).astype(float)
        if 'casualsuit0' in suit and suit[-1] in '124' or suit in('female_sportsuit01','female_casualsuit01'):
            # remove the printed logo and turn the blue shirt into a neutral cloth that the game tints
            sv,suv,sf,sft,*_=mh.fit(glob.glob(f'{A}/clothes/{suit}/*.mhclo')[0],bv); top=Image.new('L',(1024,1024),0); dr=ImageDraw.Draw(top)
            G=scipy.sparse.coo_matrix((np.ones(sum(len(f) for f in sf)),([f[0] for f in sf for _ in f],[i for f in sf for i in f])),shape=(len(sv),)*2); _,lab=scipy.sparse.csgraph.connected_components(G,False)
            ymid={l:sv[lab==l,1].mean() for l in set(lab)}; waist=J[0][1]+.6
            for f,t in zip(sf,sft):
                if ymid[lab[f[0]]]>waist: dr.polygon([(suv[i][0]*1024,(1-suv[i][1])*1024) for i in t],fill=255)
            tm=np.asarray(top.filter(ImageFilter.MaxFilter(5)))>0
            r,gg,b=a[...,0],a[...,1],a[...,2]; org=tm&(r>b*1.15)&(r>90)&(gg<r*.85); 
            if tm.any() and suit!='male_casualsuit01':
                m=Image.fromarray((org*255).astype('u1')).filter(ImageFilter.MaxFilter(7)); mm=np.asarray(m)>0
                blue=(b>r*1.6)&(b>gg*1.25)&~mm; a[mm]=np.median(a[blue],0) if blue.any() else 90
                r,gg,b=a[...,0],a[...,1],a[...,2]; bl=tm&(b>r*1.3)&(b>gg*1.05)
                L=a.mean(-1); k=175/max(np.median(L[bl]),1); a[bl]=(L[bl]*k)[:,None]
        ao=tex(f'{A}/clothes/{suit}/*_ao.png',1024)
        if ao: a*=(np.asarray(ao.convert('L')).astype(float)/255*.75+.25)[...,None]
        c=Image.fromarray(np.clip(a,0,255).astype('u1')).convert('RGBA'); c.putalpha(al); atlas.paste(c,(1024,0))
        nm=tex(f'{A}/clothes/{suit}/*_normal.png',1024)
        if nm: nrm.paste(nm.convert('RGB'),(1024,0))
        item(glob.glob(f'{A}/clothes/{suit}/*.mhclo')[0],(1024,0,1024),1)
    h=tex(f'{A}/hair/{hair}/*diffuse*.png',1024); 
    if hair!='bob02': h=Image.fromarray(np.uint8(np.clip(np.asarray(h).astype(float)*[1.25,1.2,1.15,1.35],0,255)))
    atlas.paste(h,(0,1024)); rgh.paste(150,(0,1024,1024,2048))
    if name!='rider_b' or True: item(f'{A}/hair/{hair}/{hair}.mhclo',(0,1024,1024),2)
    s=tex(f'{A}/clothes/{shoes}/*diffuse*.png',512); atlas.paste(s,(1024,1024)); rgh.paste(150,(1024,1024,1536,1536))
    nm=tex(f'{A}/clothes/{shoes}/*normal*.png',512)
    if nm: nrm.paste(nm.convert('RGB'),(1024,1024))
    item(f'{A}/clothes/{shoes}/{shoes}.mhclo',(1024,1024,512),3)
    e=tex(f'{A}/eyes/materials/{"brown" if race!="caucasian" else "blue"}_eye.png',256); atlas.paste(e,(1536,1024)); rgh.paste(30,(1536,1024,1792,1280)); item(f'{A}/eyes/low-poly/low-poly.mhclo',(1536,1024,256),4)
    b=tex(f'{A}/eyebrows/eyebrow00{1 if g=="male" else 5}/*.png',256); atlas.paste(b,(1792,1024)); item(glob.glob(f'{A}/eyebrows/eyebrow00{1 if g=="male" else 5}/*.mhclo')[0],(1792,1024,256),5)
    l=tex(f'{A}/eyelashes/eyelashes01/*.png',256); atlas.paste(l,(1536,1280)); item(f'{A}/eyelashes/eyelashes01/eyelashes01.mhclo',(1536,1280,256),5)
    if hat:
        x=tex(f'{A}/clothes/{hat}/*diffuse*.png',512); atlas.paste(x,(1024,1536)); item(f'{A}/clothes/{hat}/{hat}.mhclo',(1024,1536,512),6)
    bf=[k for k,gn in enumerate(fg) if gn=='body' and not all(i in hide for i in fv[k])]
    add(bv,vt,[fv[k] for k in bf],[ft[k] for k in bf],W,(0,0,1024),0)
    V=np.array(V); y0=V[:,1].min(); 
    def cv(v): v=np.array(v,float).copy(); v[...,1]-=y0; return mh.to_godot(v)
    # helper geometry for the rider's own clothes, and the full body for cloth collision
    ex={}
    if rider:
        for gn,k in(('tights','helper-tights'),('body','body')):
            fs=[fv[i] for i,x in enumerate(fg) if x==k]; ids=sorted({i for f in fs for i in f}); m={a:b for b,a in enumerate(ids)}
            ex[gn+'_v']=cv(bv[ids]); ex[gn+'_f']=np.array([[m[i] for i in f] for f in fs]); ex[gn+'_w']=W[ids]
    os.makedirs(tmp,exist_ok=True); fa=np.array([f if len(f)==4 else f+[-1] for f in F])
    np.savez(f'{tmp}/{name}.npz',v=cv(V),uv=np.array(UV),f=fa,w=np.array(WW),part=np.array(part),j=cv(J),**ex)
    os.makedirs(out,exist_ok=True); 
    ga=atlas if rider else atlas.resize((1536,1536),Image.LANCZOS)
    ga.save(f'{out}/{name}_d.png'); (nrm if rider else nrm.resize((1024,1024),Image.LANCZOS)).save(f'{out}/{name}_n.jpg',quality=92); 
    print(name,len(V),len(F),'height',cv(V)[:,1].max().round(2))
