"""Cuts one forewing and one hindwing out of a spread butterfly or moth photo and squares them up: body axis = down, outward = right."""
import numpy as np, cv2, json, sys
from PIL import Image
from scipy.ndimage import distance_transform_edt, gaussian_filter
L='/home/user/wm/lib/orig/'
W={}
W['luna']=dict(src=L+'480.jpg',off=(123,287),k=1.2522,axis=((555,415),(285,635)),root=(520,415),
 fore=[(232,45),(258,38),(290,48),(335,68),(375,100),(410,145),(440,195),(468,250),(495,310),(515,350),(530,378),(518,402),(500,410),(470,417),(430,417),(390,408),(340,393),(290,374),(262,345),(245,315),(238,275),(240,230),(243,180),(235,130),(228,85)],
 hind=[(515,405),(470,417),(430,417),(380,405),(300,376),(250,375),(215,385),(207,435),(215,480),(235,520),(260,560),(280,595),(285,622),(265,645),(225,665),(170,680),(110,683),(60,692),(36,702),(42,722),(80,730),(130,718),(185,695),(225,678),(280,645),(400,545),(530,445)])
W['atlas']=dict(src=L+'447.jpg',off=(82,389),k=1.8444,axis=((500,165),(500,300)),root=(480,195),
 fore=[(52,130),(75,100),(100,75),(140,58),(190,50),(240,55),(290,72),(340,95),(390,125),(440,155),(478,170),(485,200),(470,215),(430,235),(390,250),(345,262),(325,285),(300,290),(275,278),(245,250),(222,215),(205,185),(180,158),(150,142),(120,155),(85,165),(60,158)],
 hind=[(470,212),(484,240),(484,290),(475,340),(462,400),(455,440),(440,465),(405,480),(370,468),(340,440),(315,400),(295,355),(283,310),(290,290),(325,285),(345,262),(400,245)])
W['morpho']=dict(src=L+'454.jpg',off=(400,160),k=2.,axis=((395,370),(560,540)),root=(432,378),
 fore=[(636,33),(654,60),(656,100),(655,180),(653,250),(640,290),(600,310),(560,330),(500,352),(440,377),(423,370),(430,300),(445,240),(480,160),(530,100),(590,50)],
 hind=[(445,385),(490,365),(560,353),(650,355),(700,372),(714,420),(690,490),(650,530),(610,545),(570,540),(530,500),(480,430)])
WIN=dict(luna=1.62,atlas=1.25,morpho=1.25)
def cut(name,N=512):
    Z=WIN[name]
    w=W[name]; im=np.array(Image.open(w['src']).convert('RGB')); T=lambda p: np.array(p,float)*w['k']+np.array(w['off'])
    a0,a1=T(w['axis'][0]),T(w['axis'][1]); back=(a1-a0)/np.linalg.norm(a1-a0); r=T(w['root']); out=[]
    c=T(w['fore']).mean(0)-r; o=np.array([-back[1],back[0]]); o=o if o@c>0 else -o
    P={k:T(w[k]) for k in('fore','hind')}; q=np.concatenate(list(P.values()))-r; span=max((q@o).max(),1); S=span
    for part in('fore','hind'):
        p=P[part]; m=np.zeros(im.shape[:2],np.uint8); cv2.fillPoly(m,[p.astype(np.int32)],1); e=int(9*w['k'])
        x0,y0=np.maximum(p.min(0).astype(int)-40,0); x1,y1=p.max(0).astype(int)+40; sub=im[y0:y1,x0:x1].copy(); mm=m[y0:y1,x0:x1]; K=lambda n: cv2.getStructuringElement(cv2.MORPH_ELLIPSE,(2*n+1,2*n+1))
        g=np.where(cv2.erode(mm,K(e//2)),cv2.GC_FGD,np.where(mm>0,cv2.GC_PR_FGD,np.where(cv2.dilate(mm,K(e//2)),cv2.GC_PR_BGD,cv2.GC_BGD))).astype(np.uint8)
        cv2.grabCut(sub[:,:,::-1].copy(),g,None,np.zeros((1,65)),np.zeros((1,65)),4,cv2.GC_INIT_WITH_MASK); f=((g==1)|(g==3)).astype(np.uint8)
        f=cv2.morphologyEx(cv2.morphologyEx(f,cv2.MORPH_CLOSE,K(5)),cv2.MORPH_OPEN,K(3)); f|=cv2.erode(mm,K(e//2)); other=P['hind' if part=='fore' else 'fore']; 
        nl,lb,st,_=cv2.connectedComponentsWithStats(f); f=(lb==1+st[1:,4].argmax()).astype(np.uint8); full=np.zeros_like(m); full[y0:y1,x0:x1]=f
        # into the wing's own frame: outward 0..1, back -0.7..1.1
        X,Y=np.meshgrid((np.arange(N)+.5)/N*Z-.12,(np.arange(N)+.5)/N*Z-(.80 if part=='fore' else .15)); src=r+S*(X[...,None]*o+Y[...,None]*back); mx,my=src[...,0].astype(np.float32),src[...,1].astype(np.float32)
        col=cv2.remap(im,mx,my,cv2.INTER_AREA); ms=cv2.remap(cv2.GaussianBlur(full*255,(0,0),2),mx,my,cv2.INTER_LINEAR); out.append((col,ms,X,Y))
    return out
def atlas(name,N=512):
    """texture sheet with the colour carried past the edge, so no background ever shows; and a mesh for each wing"""
    from scipy.spatial import Delaunay
    sh=[];mesh=[]
    for i,(col,ms,X,Y) in enumerate(cut(name,N)):
        m=ms>127; d,ix=distance_transform_edt(~cv2.erode(m.astype(np.uint8),np.ones((3,3)),iterations=2).astype(bool),return_indices=True); sh.append(col[ix[0],ix[1]])
        cn=max(cv2.findContours(m.astype(np.uint8),cv2.RETR_EXTERNAL,cv2.CHAIN_APPROX_NONE)[0],key=len)[:,0,:].astype(float); n=len(cn); L_=np.r_[0,np.cumsum(np.linalg.norm(np.diff(np.r_[cn,cn[:1]],axis=0),axis=1))]; t=np.linspace(0,L_[-1],131)[:-1]; cc=np.r_[cn,cn[:1]]; cn=np.c_[np.interp(t,L_,cc[:,0]),np.interp(t,L_,cc[:,1])]
        gx,gy=np.meshgrid(np.arange(8,N,20),np.arange(8,N,20)); gp=np.c_[gx.ravel(),gy.ravel()].astype(float); inn=distance_transform_edt(m)[gp[:,1].astype(int),gp[:,0].astype(int)]>8; pts=np.r_[cn,gp[inn]]; tr=Delaunay(pts).simplices; ce=pts[tr].mean(1); poly=cn.astype(np.float32).reshape(-1,1,2)
        tr=tr[[cv2.pointPolygonTest(poly,(float(a),float(b)),False)>0 for a,b in ce]]
        xy=np.c_[(pts[:,0]+.5)/N*WIN[name]-.12,(pts[:,1]+.5)/N*WIN[name]-(.80 if i==0 else .15)]; mesh.append((xy,np.c_[(pts[:,0]+.5)/(2*N)+.5*i,(pts[:,1]+.5)/N],tr))
    return np.concatenate(sh,1),mesh

def veins(name,N=512):
    """a butterfly's own frame: veins fan out from the shoulder, a short crossbar closes the middle cell, and a line of small cells runs along the outer edge"""
    out=[]
    for i,(col,ms,X,Y) in enumerate(cut(name,N)):
        m=ms>127; dc=distance_transform_edt(m)/N*WIN[name]; rx,ry=X-.0,Y-(0. if i==0 else .02); r=np.hypot(rx,ry)+1e-6; ph=np.arctan2(ry,rx); far=m&(r>.25*r[m].max()); lo,hi=np.quantile(ph[far],[.01,.99]); n=7 if i==0 else 6
        R=np.zeros(64); b=np.clip(((ph-lo)/(hi-lo)*63).astype(int),0,63); np.maximum.at(R,b[m],r[m]); R=np.maximum(gaussian_filter(R,2),.05); rr=r/R[b]
        ks=lo+(hi-lo)*(np.linspace(0,1,n+1)+np.r_[0,.018*np.sin(np.arange(1,n)*2.4),0]); bend=.10*(rr-.4)*np.sin((ph-lo)/(hi-lo)*np.pi); p2=ph+bend; cell=np.clip(np.searchsorted(ks,p2)-1,0,n-1); inner=rr<.44; two=(cell+1)//2                       # inside the crossbar only every other vein is there
        dv=np.min(np.abs(p2[...,None]-ks[None,None,1:-1]),-1)*r; dv2=np.min(np.abs(p2[...,None]-ks[None,None,1:-1:2]),-1)*r; d=np.where(inner,dv2,dv); d=np.minimum(d,np.abs(rr-.44)*R[b]*.9); rim=np.where(rr>.55,np.abs(dc-.050),1.); d=np.minimum(d,rim); d=np.minimum(d,dc); idx=np.where(inner,40+two,cell)+np.where((dc<.050)&(rr>.55),20,0)
        g=np.array(col,float).mean(2); g=np.where(m,g,np.median(g[m])); k=np.clip((gaussian_filter(g,22)-gaussian_filter(g,1.6))/70-.10,0,1); rnd=np.random.default_rng(5).random(80)[idx]; out.append(np.stack([k,np.clip(d/.040,0,1),rnd,m*1.],-1))
    return (np.clip(np.concatenate(out,1),0,1)*255).astype('uint8')
from sdf import nrm
def export(c,OUT,seed=0):
    """a butterfly's four wings on the pet's shoulders: held up and swept back at rest, spread flat when open. No feathers and no joints, so it can't shear"""
    w=c.g['extra']['photowing']; sheet,mesh=atlas(w['name']); S=w.get('size',.80); blob=[]; info=[]; f=c.g['frame']; top=c.P1+np.array([-.075+w.get('dx',0),0,f['ch']*.80])
    for sd,nm in ((1,'L'),(-1,'R')):
        v=lambda x,y,z: np.array([x,sd*y,z]); shapes=[]
        for t in (0.,.5,1.):
            VV=[];NN=[]
            for i,(xy,uv,tr) in enumerate(mesh):
                rest=(v(-w.get('sweep',.30),.50,.81),v(-.94,-.02,-.34)); half=(v(-.06,.72,.69),v(-.97,.0,-.22)); opn=(v(.06,.93,.36),v(-.98,.02,-.18))
                o,b=[(1-abs(2*t-1))*half[k]+max(0,1-2*t)*rest[k]+max(0,2*t-1)*opn[k] for k in(0,1)]; o=nrm(o); b=nrm(b-(b@o)*o); n=np.cross(o,b); n=n if n[2]*1+.0*sd>0 or abs(n[2])<1e-6 else -n; n=n*(1 if n@v(0,-1,.6)>0 else -1)
                x,y=xy[:,0:1],xy[:,1:2]; an=np.radians(w.get('flare',0.))*i; x,y=x*np.cos(an)+y*np.sin(an),y*np.cos(an)-x*np.sin(an); bow=.10*np.sin(np.clip(x,0,1)*np.pi)+.05*np.clip(x,0,1)**2*np.cos(y*5)              # a soft curve across the wing, so light runs over it
                P=top+v(0,.018,0)+S*(x*o+y*b)+n*S*bow*.8-n*(.016*i)+(b*-.0 if i==0 else b*.02); 
                VV.append(P); NN.append(nrm(np.repeat(n[None],len(P),0)-S*0+o*(-.30*np.cos(np.clip(x,0,1)*np.pi))))
            shapes.append((np.concatenate(VV),np.concatenate(NN)))
        k=len(mesh[0][0]); F=np.r_[mesh[0][2],mesh[1][2]+k]; UV=np.r_[mesh[0][1],mesh[1][1]]; V,N=shapes[0]
        a,b_,d=V[F[:,0]],V[F[:,1]],V[F[:,2]]; fl=(np.cross(b_-a,d-a)*N[F[:,0]]).sum(1)<0; F=F.copy(); F[fl]=F[fl][:,::-1]
        info.append(dict(name='wing'+nm,nv=len(V),nf=len(F),shapes=['half','open'],color=1)); blob+=[(V-c.P1).astype('<f4'),N.astype('<f4'),UV.astype('<f4'),F.astype('<i4'),np.ones((len(V),4),'<f4')]
        for s_ in shapes[1:]: blob+=[(s_[0]-c.P1).astype('<f4'),s_[1].astype('<f4')]
    with open(f'{OUT}/wings.bin','wb') as fh: [fh.write(np.ascontiguousarray(a).tobytes()) for a in blob]
    json.dump(dict(bone='chest',parts=info),open(f'{OUT}/wings.json','w')); im=Image.fromarray(sheet.astype('uint8')); Image.fromarray(np.concatenate([sheet,sheet[::-1]],0).astype('uint8')).resize((1024,1024)).save(f'{OUT}/wings_color.png') if 0 else im.save(f'{OUT}/wings_color.png'); Image.fromarray(veins(w['name'])[...,:3]).save(f'{OUT}/wings_ink.png'); print('wings',info,flush=True)
