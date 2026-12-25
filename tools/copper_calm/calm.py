"""calm.py: Astra's copper paint -> *_paint_ca.png (A: calmer copper, same places) and *_paint_cb.png (B: A + lids, feet, drum plates in steel). The _c files stay."""
import sys,numpy as np; from PIL import Image; from scipy import ndimage as nd
sys.path.insert(0,'C:/Users/itisf/ooze-wt/copper-calm-tools'); from parts import *; from uv_check import raster
H=lambda s:np.array([[int(h[i:i+2],16) for i in (0,2,4)] for h in s.split()],float)
OLD=H('180A08 3A1F18 8A4A32 C4794F D99870 F2C3A0 FFE6D0'); A_=H('160A07 351B14 6B3B2A A5654A C98A68 F0C4A4 FBE2CE'); S_=H('0E1013 1C2024 30373D 4A535C 6E7983 AEB8C0 D5DCE1'); X=lum(OLD)
def ramp(c,to): l=lum(c); q=np.stack([np.interp(l,X,to[:,k]) for k in range(3)],-1); o=np.stack([np.interp(l,X,OLD[:,k]) for k in range(3)],-1); return q,(c-o)
def steel(n,V,K,N,S):
    """triangles whose copper becomes steel in B"""
    b=np.char.startswith(K,'RP_BODY'); out=np.zeros(len(V),bool); goo=[V[S==s].reshape(-1,3) for s in np.unique(S[np.char.startswith(K,'VAT_Goo')])]
    for s in np.unique(S[b]):
        k=S==s; v=V[k].reshape(-1,3); lo,hi=v.min(0),v.max(0); c=(lo+hi)/2; node=N[k][0]; y=V[k][...,1]
        if n in LOW:
            if n=='Laser' and (abs(c[0])>1.5 or lo[1]<2.1 and hi[1]<2.2 or lo[1]>4.5): out[k]=True
            if n=='Juicer' and node=='body' and abs(c[0])<.3 and hi[0]>2.5: T=V[k]; q=np.cross(T[:,1]-T[:,0],T[:,2]-T[:,0]); m=T.mean(1); r=np.hypot(m[:,0],m[:,2]); rad=(q[:,0]*m[:,0]+q[:,2]*m[:,2])/r/np.maximum(np.linalg.norm(q,axis=1),1e-9); out[k]=(m[:,1]<4.0)|(rad<-.4)
            if n=='VatT4' and abs(c[0])<.2 and lo[1]>6: r=np.hypot(V[k][...,0],V[k][...,2]).max(1); out[k]=r>.86
            continue
        if node.startswith('GOOGAT') and 'head' in node and hi[1]>5.45 and hi[2]-lo[2]>.9 and hi[0]-lo[0]<.35: out[k]=True          # the goo drum's plates
        if abs(c[0])>.95 and hi[1]<1.3 and hi[0]-lo[0]>1.5:
            tank=any(abs(g[:,0].mean()-c[0])<.6 and abs(g[:,2].mean()-c[2])<.8 and np.ptp(g[:,0])>1 for g in goo); top=lo[1]>.84 and (hi[1]<1. or lo[1]>1.)
            out[k]=not(tank and top)                                                                                          # one band stays: the ring that carries a tank
    return out&b
if __name__=='__main__':
    ims=[]
    for n in sys.argv[1:] or ALL:
        V,U,K,N,S=load(n); a=np.asarray(Image.open(D(n)+n+'_paint_c.png')).astype(float); tex=a[...,:3]; h=len(tex); b=np.where(np.char.startswith(K,'RP_BODY'))[0]; st=steel(n,V,K,N,S); own=np.zeros((h,h),int)-1
        for i,y,x,_ in raster(U[b]%1.0001*h,h,h): own[y%h,x%h]=b[i]
        j=nd.distance_transform_edt(own<0,return_distances=False,return_indices=True); own=own[j[0],j[1]]; k=copper(tex)[...,None]
        qa,res=ramp(tex,A_); A=tex*(1-k)+np.clip(qa+.35*res,0,255)*k; qs,_=ramp(tex,S_); w=st[own][...,None]; coil=(n=='Laser')&~st&np.isin(S,[8,9,10]); qc,_=ramp(tex*.86,A_); B=np.where(coil[own][...,None],tex*(1-k)+qc*k,A); B=np.where(w,tex*(1-k)+qs*k,B); line=n.ljust(14)
        for tag,q in (('c',tex),('ca',A),('cb',B)):
            f=np.dstack([q,a[...,3]]) if a.shape[2]==4 else q
            if tag!='c': Image.fromarray(f.clip(0,255).round().astype('u1')).save(D(n)+n+'_paint_%s.png'%tag)
            kk=k[...,0]*(~st[own] if tag=='cb' else 1); cu=tot=0; col=[]
            for az in (-30,0,30):
                sh,y,x,t,c=pixels(V,U,q,az); _,_,_,_,m=pixels(V,U,kk,az); bb=np.char.startswith(K[t],'RP_BODY'); m=m*bb; cu+=m.sum(); tot+=len(t); col.append(c[m>.8])
            col=np.concatenate(col); line+=' | %s %4.1f %% copper, mean %02X%02X%02X light %3.0f'%(tag,100*cu/tot,*col.mean(0).astype(int),lum(col).mean())
            sh,y,x,t,c=pixels(V,U,q,-20,50,50); im=np.full(sh+(3,),70.); bb=np.char.startswith(K[t],'RP_BODY'); c=np.where(bb[:,None],c,np.where((np.char.find(K[t],'creen')>=0)[:,None],18.,np.array([[190,196,204.]]))); im[y,x]=c; ims.append(Image.fromarray(im.astype('u1')))
        print(line,flush=True)
    W=max(i.width for i in ims)+6; Hh=max(i.height for i in ims)+6; o=Image.new('RGB',(W*9,Hh*3),(70,70,70))
    for i,m in enumerate(ims): o.paste(m,(W*(i//3),Hh*(i%3)))
    o.save('C:/Users/itisf/ooze-wt/copper-calm-tools/look%s.png'%('2' if sys.argv[1:] else '')); print(o.size)
