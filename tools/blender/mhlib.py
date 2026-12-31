"""Reads MakeHuman CC0 data: base mesh, morph targets, clothes, skeleton and weights."""
import numpy as np, json, os, glob
REPO=ASSETS=None
def init(root):
    global REPO,ASSETS
    REPO=root+'/repo/makehuman/data'; ASSETS=root+'/a'
def load_obj(p):
    v,vt,fv,ft,fg=[],[],[],[],[]; g=''
    for l in open(p,errors='ignore'):
        a=l.split()
        if not a: continue
        if a[0]=='v': v.append([float(x) for x in a[1:4]])
        elif a[0]=='vt': vt.append([float(x) for x in a[1:3]])
        elif a[0]=='g': g=a[1] if len(a)>1 else ''
        elif a[0]=='f':
            c=[x.split('/') for x in a[1:]]
            fv.append([int(x[0])-1 for x in c]); ft.append([int(x[1])-1 if len(x)>1 and x[1] else 0 for x in c]); fg.append(g)
    return np.array(v),np.array(vt) if vt else np.zeros((1,2)),fv,ft,fg
def target(v,name,w=1.0):
    p=f'{REPO}/targets/{name}.target'
    for l in open(p):
        if l[0]=='#' or not l.strip(): continue
        a=l.split(); v[int(a[0])]+=np.array([float(x) for x in a[1:4]])*w
def body(gender,age,race,weight='average',muscle='average',height=0.0):
    v,vt,fv,ft,fg=load_obj(f'{REPO}/3dobjs/base.obj')
    target(v,f'macrodetails/{race}-{gender}-{age}')
    target(v,f'macrodetails/universal-{gender}-{age}-{muscle}muscle-{weight}weight')
    if height: target(v,f'macrodetails/height/{gender}-{age}-{muscle}muscle-{weight}weight-{"max" if height>0 else "min"}height',abs(height))
    return v,vt,fv,ft,fg
def fit(path,bv):
    """Fits a clothing item to the body. Returns vertices, uv, faces and the body vertices that it hides."""
    d=os.path.dirname(path); sc=np.ones(3); refs=[]; offs=[]; hide=set(); mode=None; obj=None
    for l in open(path,errors='ignore'):
        a=l.split()
        if not a or a[0]=='#': continue
        if a[0] in('x_scale','y_scale','z_scale'):
            i='xyz'.index(a[0][0]); sc[i]=abs(bv[int(a[1]),i]-bv[int(a[2]),i])/float(a[3])
        elif a[0]=='obj_file': obj=a[1]
        elif a[0]=='verts': mode='v'
        elif a[0]=='delete_verts': mode='d'
        elif mode=='v' and a[0].lstrip('-').isdigit():
            if len(a)>=9: refs.append(([int(x) for x in a[:3]],[float(x) for x in a[3:6]])); offs.append([float(x) for x in a[6:9]])
            else: refs.append(([int(a[0])]*3,[1,0,0])); offs.append([0,0,0])
        elif mode=='d':
            i=0
            while i<len(a):
                if i+1<len(a) and a[i+1]=='-': hide.update(range(int(a[i]),int(a[i+2])+1)); i+=3
                else:
                    if a[i].isdigit(): hide.add(int(a[i]))
                    i+=1
    idx=np.array([r[0] for r in refs]); w=np.array([r[1] for r in refs]); o=np.array(offs)
    v=(bv[idx]*w[:,:,None]).sum(1)+o*sc
    _,vt,fv,ft,_=load_obj(os.path.join(d,obj))
    return v,vt,fv,ft,hide,idx,w
BONES=['hips','spine','chest','neck','head','clavL','armL','foreL','handL','clavR','armR','foreR','handR','thighL','shinL','footL','toeL','thighR','shinR','footR','toeR']
PARENT=[-1,0,1,2,3,2,5,6,7,2,9,10,11,0,13,14,15,0,17,18,19]
def _map(b):
    s=b[-1] if b.endswith(('.L','.R')) else ''; n=b[:-2] if s else b
    if n in('root','pelvis'): return 'hips'
    if n in('spine05','spine04'): return 'spine'
    if n in('spine03','spine02','spine01','breast'): return 'chest'
    if n.startswith('neck'): return 'neck'
    if n in('clavicle','shoulder01'): return 'clav'+s
    if n.startswith('upperarm'): return 'arm'+s
    if n.startswith('lowerarm'): return 'fore'+s
    if n.startswith(('wrist','finger','metacarpal')): return 'hand'+s
    if n.startswith('upperleg'): return 'thigh'+s
    if n.startswith('lowerleg'): return 'shin'+s
    if n=='foot': return 'foot'+s
    if n.startswith('toe'): return 'toe'+s
    return 'head'
def rig(bv):
    sk=json.load(open(f'{REPO}/rigs/default.mhskel')); wt=json.load(open(f'{REPO}/rigs/default_weights.mhw'))['weights']
    j={k:bv[i].mean(0) for k,i in sk['joints'].items()}
    head={b:j[d['head']] for b,d in sk['bones'].items()}; tail={b:j[d['tail']] for b,d in sk['bones'].items()}
    first={'hips':'spine05','spine':'spine05','chest':'spine03','neck':'neck01','head':'head'}
    for s in 'LR':
        first.update({'clav'+s:f'clavicle.{s}','arm'+s:f'upperarm01.{s}','fore'+s:f'lowerarm01.{s}','hand'+s:f'wrist.{s}','thigh'+s:f'upperleg01.{s}','shin'+s:f'lowerleg01.{s}','foot'+s:f'foot.{s}','toe'+s:f'toe1-1.{s}'})
    J=np.array([head[first[b]] for b in BONES]); J[0]=(head['upperleg01.L']+head['upperleg01.R'])/2
    for s,k in(('L',16),('R',20)): J[k]=np.mean([head[f'toe{t}-1.{s}'] for t in range(1,6)],0)
    W=np.zeros((len(bv),len(BONES)))
    for b,l in wt.items():
        k=BONES.index(_map(b)); a=np.array(l); np.add.at(W[:,k],a[:,0].astype(int),a[:,1])
    s=W.sum(1); W[s==0,0]=1; W/=W.sum(1,keepdims=True)
    return J,W,head,tail,wt
def curl(bv,wt,head,amount,thumb=0.6):
    """Closes the fingers around a grip."""
    acc=np.zeros_like(bv); wsum=np.zeros(len(bv))
    def rot(ax,a):
        x,y,z=ax; c,si=np.cos(a),np.sin(a)
        return np.array([[c+x*x*(1-c),x*y*(1-c)-z*si,x*z*(1-c)+y*si],[y*x*(1-c)+z*si,c+y*y*(1-c),y*z*(1-c)-x*si],[z*x*(1-c)-y*si,z*y*(1-c)+x*si,c+z*z*(1-c)]])
    for s in 'LR':
        across=head[f'finger5-1.{s}']-head[f'finger2-1.{s}']; across/=np.linalg.norm(across)
        fwd=np.mean([head[f'finger{f}-1.{s}'] for f in(2,3,4,5)],0)-head[f'wrist.{s}']; fwd/=np.linalg.norm(fwd)
        sg=1.0 if s=='L' else -1.0
        for f in range(1,6):
            M=np.eye(4)
            for k in(1,2,3):
                p=(M@np.append(head[f'finger{f}-{k}.{s}'],1))[:3]
                a=amount*sg*(1.0 if f>1 else -.35*thumb); m=np.eye(4); m[:3,:3]=rot(across if f>1 else fwd,a); m[:3,3]=p-m[:3,:3]@p; M=m@M
                l=np.array(wt[f'finger{f}-{k}.{s}']); i=l[:,0].astype(int); w=l[:,1]
                np.add.at(acc,i,(np.c_[bv[i],np.ones(len(i))]@M.T)[:,:3]*w[:,None]); np.add.at(wsum,i,w)
    k=np.maximum(wsum,1.0)[:,None]
    return acc/k+bv*(1-np.minimum(wsum,1))[:,None]
def to_godot(v): return np.c_[-v[:,0],v[:,1],-v[:,2]]*0.1
