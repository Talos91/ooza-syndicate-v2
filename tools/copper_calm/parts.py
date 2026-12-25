"""every connected piece of the nine machines: how much of the picture it fills from the game's side and how much of it is copper"""
import sys,numpy as np; from PIL import Image
W='C:/Users/itisf/ooze-wt/copper-calm/'; sys.path[:0]=[W+'tools/repaint','C:/Users/itisf/ooze-wt/vat-tiers/tools/painted_trial']; import tier_build as tb, vis, view
from scipy.sparse import coo_matrix; from scipy.sparse.csgraph import connected_components
LOW=['VatT4','Laser','Juicer']; ALL=['VatT1','VatT2','VatT3']+LOW+['GooGatling_T1','GooGatling_T2','GooGatling_T3']
D=lambda n:W+('assets/low_structures/' if n in LOW else 'assets/repaint/')
def lum(c): return c@np.array([.299,.587,.114])
def copper(c):
    """0..1, soft: c display values 0..255"""
    mx,mn=c.max(-1),c.min(-1); s=(mx-mn)/np.maximum(mx,1); r,g,b=c[...,0],c[...,1],c[...,2]; hue=60*(g-b)/np.maximum(r-b,1); ok=(r>=g)&(g>=b*.95); return np.clip((s-.22)/.13,0,1)*np.clip((hue-2)/6,0,1)*np.clip((44-hue)/8,0,1)*ok*np.clip((mx-34)/16,0,1)
def load(n):
    """triangles V, uv, material kind, node, shell; painted first come as they are"""
    g=tb.Glb(D(n)+n+'.glb'); V=[];U=[];K=[];N=[];S=[];s0=0
    for i,nd in enumerate(g.j['nodes']):
        if 'mesh' not in nd: continue
        X=g.M(i)
        for p in g.j['meshes'][nd['mesh']]['primitives']:
            m=g.j['materials'][p['material']]['name']; v=g.acc(p['attributes']['POSITION'],3)@X[:3,:3].T+X[:3,3]; I=g.acc(p['indices'],1).reshape(-1,3).astype(int); u=g.acc(p['attributes']['TEXCOORD_0'],2) if 'TEXCOORD_0' in p['attributes'] else np.zeros((len(v),2))
            q,inv=np.unique(np.round(v,3),axis=0,return_inverse=True); e=inv.ravel()[I]; l=connected_components(coo_matrix((np.ones(len(e)*2),(np.r_[e[:,0],e[:,1]],np.r_[e[:,1],e[:,2]])),(len(q),len(q))),False)[1][e[:,0]]
            V.append(v[I]);U.append(u[I]);K+=[m]*len(I);N+=[nd['name']]*len(I);S.append(l+s0);s0+=l.max()+1
    return np.concatenate(V),np.concatenate(U),np.array(K),np.array(N),np.concatenate(S)
def pixels(V,U,tex,az,pitch=50,ppm=60):
    ib=vis.idbuf(V,az,pitch,ppm); S,_,_=view.frame(V,az,pitch,ppm); y,x,t,w=view.bary(S,ib); q=(w[...,None]*U[t]).sum(1); h=tex.shape[0]; return ib.shape,y,x,t,tex[(q[:,1]*h).astype(int)%h,(q[:,0]*h).astype(int)%h]
if __name__=='__main__':
    for n in ALL:
        V,U,K,N,S=load(n); tex=np.asarray(Image.open(D(n)+n+'_paint_c.png').convert('RGB')).astype(float); g=np.zeros(S.max()+1); cu=g.copy(); tot=0
        for az in (-30,0,30):
            _,y,x,t,c=pixels(V,U,tex,az); b=np.char.startswith(K[t],'RP_BODY'); k=copper(c)*b; g+=np.bincount(S[t],minlength=len(g)); cu+=np.bincount(S[t],k,minlength=len(g)); tot+=len(t)
        print('==',n,'copper %.1f %% of the machine'%(100*cu.sum()/tot))
        for s in np.argsort(-cu):
            if cu[s]/tot<.0025: break
            v=V[S==s].reshape(-1,3); print('  %3d %-14s x %5.2f..%5.2f y %5.2f..%5.2f z %5.2f..%5.2f  tris %4d  %4.1f %% of picture, %4.1f %% copper'%(s,N[S==s][0][:14],v[:,0].min(),v[:,0].max(),v[:,1].min(),v[:,1].max(),v[:,2].min(),v[:,2].max(),(S==s).sum(),100*g[s]/tot,100*cu[s]/tot))
