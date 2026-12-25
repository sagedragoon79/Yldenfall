"""Finishes the Thane's polished base (Sean, 2026-12-21): drops stray specks and lone pixels, and
puts both views on one shared 48-colour palette. The master palette has no teal, so his robe
cannot go on it. Run from the repository's root: python3 tools/art/thane_polish.py"""
import os
os.chdir('art/pixellab/bosses/thane_vorrund/polish')
import numpy as np
from PIL import Image
from collections import Counter
def lab(a):
    a=np.asarray(a,float)/255; a=np.where(a<=.04045,a/12.92,((a+.055)/1.055)**2.4)
    l=a@np.array([[.4122214708,.2119034982,.0883024619],[.5363325363,.6806995451,.2817188376],[.0514459929,.1073969566,.6299787005]])
    return np.cbrt(l)@np.array([[.2104542553,1.9779984951,.0259040371],[.793617785,-2.428592205,.7827717662],[-.0040720468,.4505937099,-.808675766]])
px=[]
for f in('raw/e5.png','raw/se1.png'):
    a=np.array(Image.open(f).convert('RGBA')); px.append(a[a[...,3]>127][:,:3])
px=np.concatenate(px); u,ct=np.unique(px,axis=0,return_counts=True); U=lab(u)
# 48 shared colours: farthest-first seeds, then k-means in OKLab, each centre a colour the art has
c=[int(ct.argmax())]; dd=((U-U[c[0]])**2).sum(1)
while len(c)<48: k=int((dd*np.sqrt(ct)).argmax()); c.append(k); dd=np.minimum(dd,((U-U[k])**2).sum(1))
C=U[c]
for _ in range(30):
    g=((U[:,None]-C[None])**2).sum(-1).argmin(1)
    C=np.array([np.average(U[g==k],axis=0,weights=ct[g==k]) if (g==k).any() else C[k] for k in range(48)])
P=[tuple(int(v) for v in u[((U-k)**2).sum(1).argmin()]) for k in C]; PL=lab(P)
def run(src,dst):
    a=np.array(Image.open(src).convert('RGBA')); m=a[...,3]>127
    # keep only the largest connected body (drops stray specks)
    left=m.copy(); parts=[]
    for y,x in np.argwhere(m):
        if not left[y,x]: continue
        st=[(y,x)]; left[y,x]=False; c=[]
        while st:
            b,e=st.pop(); c.append((b,e))
            for j in(-1,0,1):
                for i in(-1,0,1):
                    v,w=b+j,e+i
                    if 0<=v<256 and 0<=w<256 and left[v,w]: left[v,w]=False; st.append((v,w))
        parts.append(c)
    sz=[len(c) for c in parts]; big=max(parts,key=len); m=np.zeros_like(m); m[tuple(np.array(big).T)]=True
    q=lab(a[...,:3].reshape(-1,3)); d=((q[:,None]-PL[None])**2*np.array([1,2,2])).sum(-1); idx=d.argmin(1).reshape(m.shape)
    # a lone pixel that differs strongly from all 8 neighbours takes their commonest colour
    out=idx.copy(); fixed=0
    for y in range(1,255):
        for x in range(1,255):
            if not m[y,x]: continue
            nb=[idx[y+j,x+i] for j in(-1,0,1) for i in(-1,0,1) if (i or j) and m[y+j,x+i]]
            if len(nb)>=6 and idx[y,x] not in nb and min(np.abs(PL[idx[y,x],0]-PL[k,0]) for k in nb)>.12: out[y,x]=Counter(nb).most_common(1)[0][0]; fixed+=1
    # Flecks the generator left: background white caught in the crown's gaps and under the
    # hem, and cyan off the axe's edge. They take the outline's colour.
    ys,xs=np.nonzero(m); top,bot=ys.min(),ys.max(); L0=PL[out]; dark=int(PL[:,0].argmin())
    yy=np.arange(256)[:,None]; xx=np.arange(256)[None]
    white=(L0[...,0]>.8)&(np.hypot(L0[...,1],L0[...,2])<.03)
    crown=(yy<top+30)&(xx<xs.min()+110)
    cyan=(L0[...,1]<-.02)&(L0[...,2]<0)&(yy<top+75)&(xx>xs.max()-14)
    out[m&((white&(crown|(yy>bot-22)))|cyan)]=dark
    r=np.zeros_like(a); r[m]=np.c_[np.array(P)[out[m]],np.full(m.sum(),255)]
    Image.fromarray(r).save(dst); s=r[m][:,:3]/255.; v=s@[.2126,.7152,.0722]; mx=s.max(1); sat=(mx-s.min(1))/np.maximum(mx,.001)
    print(dst,'specks',int(sum(sz)-m.sum()),'lone',fixed,'colours',len(np.unique(out[m])),'median luma %.2f sat %.2f'%(np.median(v),sat.mean()))
run('raw/e5.png','east.png'); run('raw/se1.png','south-east.png')
