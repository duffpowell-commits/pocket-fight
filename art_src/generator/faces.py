"""The fox-snake-owl coat, read off the photos. Fox: red fox, USFWS. Owl: great horned owl, Jake Bonello / USFWS. Both public domain.
The fox photo is a side view, so it colours the sides of the head; the front takes only its broad colour at the same
height and depth (blurred), never the stretched picture."""
import numpy as np
from PIL import Image, ImageDraw
from scipy.ndimage import gaussian_filter, map_coordinates, grey_closing, distance_transform_edt
from scipy.interpolate import RBFInterpolator
from photo import R, lin, hexof
from sdf import nrm
def ss(a,b,x): t=np.clip((x-a)/(b-a+1e-9),0,1); return t*t*(3-2*t)
def L(h): return lin(np.array([int(h[i:i+2],16) for i in (0,2,4)])/255.)
HEAD=[(846,436),(846,468),(832,492),(800,512),(745,516),(700,512),(640,505),(604,535),(585,585),(545,572),(505,540),(478,512),(468,450),(462,405),(480,372),(524,360),(545,300),(552,246),(580,234),(625,246),(660,268),(690,304),(706,340),(740,368),(800,408),(832,430)]
C={}
def fox():
    if 'f' not in C:
        im=Image.open(R+'fox_red_fws.png').convert('RGB'); a=lin(np.asarray(im,float)/255.); m=Image.new('L',im.size,0); dr=ImageDraw.Draw(m); dr.polygon(HEAD,fill=1); ok=np.asarray(m).astype(bool).copy()
        yy,xx=np.mgrid[:a.shape[0],:a.shape[1]]; ok&=((xx-640)/34)**2+((yy-372)/27)**2>1                            # not the photo's own eye
        a=np.stack([grey_closing(a[...,i],size=(5,5)) for i in range(3)],2)                                             # whiskers out
        ix=distance_transform_edt(~ok,return_distances=False,return_indices=True); a=a[ix[0],ix[1]]
        C['f']=a; C['lo']=np.stack([gaussian_filter(a[...,i],9) for i in range(3)],2); g=lin(np.asarray(im,float)/255.).mean(2); C['hi']=np.clip(g/np.maximum(gaussian_filter(g,9),1e-3),.45,1.7)
    return C['f'],C['lo'],C['hi']
def look(im,x,y): return map_coordinates(im,[np.clip(y,0,im.shape[0]-1),np.clip(x,0,im.shape[1]-1)],order=1)
def patch(f,box,q=None):
    a=lin(np.asarray(Image.open(R+f).convert('RGB'),float)/255.); x0,y0,x1,y1=box; p=a[y0:y1,x0:x1].reshape(-1,3); g=p.mean(1)
    if q: p=p[(g>=np.quantile(g,q[0]))&(g<=np.quantile(g,q[1]))]
    return np.median(p,0)
FOXF=dict(file='fox_red_front_fws22.jpg',eyes=[(405,800),(772,776)],er=(78,50),keep=[(588,330),(700,330),(860,470),(1000,560),(1045,680),(1000,800),(900,950),(830,1060),(770,1190),(700,1290),(600,1322),(500,1260),(447,1150),(425,1010),(300,900),(240,760),(165,620),(250,500),(430,400)])
OWLF=dict(file='owl_great_horned_front_fws13.jpg',eyes=[(735,541),(1050,546)],er=(80,54),keep=None)
def front(which):
    d=FOXF if which=='fox' else OWLF
    if which not in C:
        im=Image.open(R+d['file']).convert('RGB'); a=lin(np.asarray(im,float)/255.); ok=np.ones(a.shape[:2],bool)
        if d['keep']: m=Image.new('L',im.size,0); ImageDraw.Draw(m).polygon(d['keep'],fill=1); ok=np.asarray(m).astype(bool).copy()
        yy,xx=np.mgrid[:a.shape[0],:a.shape[1]]
        if which=='fox': ok&=(((xx-588)/92)**2+((yy-1212)/76)**2>1)&(((xx-600)/115)**2+((yy-1292)/20)**2>1)          # its nose and lips are sculpted, not painted
        for (x,y) in d['eyes']: ok&=((xx-x)/d['er'][0])**2+((yy-y)/d['er'][1])**2>1
        ix=distance_transform_edt(~ok,return_distances=False,return_indices=True); a=a[ix[0],ix[1]]
        soft=np.stack([gaussian_filter(a[...,k],6) for k in range(3)],2); far=np.clip(distance_transform_edt(~ok)/18,0,1)[...,None]; a=a*(1-far)+soft*far      # only what was filled in gets smoothed
        C[which]=a
    return C[which]
def fit(M,U):
    """model points (head units) -> photo pixels: one flat fit, then a gentle bend so every landmark lands"""
    A=np.c_[M,np.ones(len(M))]; B=np.linalg.lstsq(np.r_[A,.15*np.eye(4)[:3]],np.r_[U,np.zeros((3,2))],rcond=None)[0]; rb=RBFInterpolator(M,U-A@B,kernel='thin_plate_spline',smoothing=.004)
    return lambda q: np.c_[q,np.ones(len(q))]@B+rb(q)
def marks(c):
    hs=c.hs; loc=lambda p: np.array([(p-c.hc)@c.hf,(p-c.hc)@c.hr,(p-c.hc)@c.hu])/hs; sk=lambda q,d: loc(c.b.march(c.H(*q),nrm(d))); f,r,u=c.hf,c.hr,c.hu; tx,zt=c.tipx,c.zt
    e={x['sd']:x for x in c.eyes}; ew=1.05
    return dict(eR=loc(e[1]['c']+e[1]['o']*e[1]['r']*.8),eL=loc(e[-1]['c']+e[-1]['o']*e[-1]['r']*.8),
      eRo=loc(e[1]['oc']+r*c.er*ew),eLo=loc(e[-1]['oc']-r*c.er*ew),nose=loc(c.nosep),chin=sk((tx-.10,0,zt),-u),top=sk((-.05,0,.1),u*.95+f*.25),mid=sk((.1,0,.05),f*.75+u*.66),
      mR=sk((tx*.70,0,zt*.75),r),mL=sk((tx*.70,0,zt*.75),-r),cR=sk((.10,0,-.12),r),cL=sk((.10,0,-.12),-r),jR=sk((.12,0,-.50),r),jL=sk((.12,0,-.50),-r),tR=sk((0,0,.35),r*.8+u*.35),tL=sk((0,0,.35),-r*.8+u*.35),br=sk((.25,0,c.g['head']['eel']/60.),f))
def shot(which,c,V,N,o):
    k=marks(c); a=front(which); Lq=np.stack(o['L'],1)
    if which=='fox': P=dict(eL=(405,800),eR=(772,776),eLo=(335,775),eRo=(842,745),nose=(588,1190),chin=(600,1312),top=(590,360),mid=(585,560),mL=(452,1090),mR=(785,1080),cL=(215,690),cR=(1030,700),jL=(330,940),jR=(900,930),tL=(300,470),tR=(890,470),br=(585,775))
    else: P=dict(eL=(735,541),eR=(1050,546),eLo=(655,540),eRo=(1130,545),nose=(893,800),top=(893,330),mid=(893,420),cL=(545,560),cR=(1225,560),jL=(600,735),jR=(1200,730),tL=(600,385),tR=(1195,385),br=(893,575))
    M=np.array([k[n] for n in P]); U=np.array(list(P.values()),float); F=fit(M,U); good=1 if which=='fox' else -1          # one side of each photo is well lit: both cheeks read that side, meeting softly on the midline
    q=np.clip(Lq,-1.4,2.6); m1=q.copy(); m1[:,1]=good*np.abs(q[:,1]); uv=F(m1); im=np.stack([look(a[...,i],uv[:,0],uv[:,1]) for i in range(3)],1); mid=np.exp(-(q[:,1]/.10)**2)[:,None]
    if mid.max()>.02: u2=F(q); im=im*(1-mid)+np.stack([look(a[...,i],u2[:,0],u2[:,1]) for i in range(3)],1)*mid
    return im,uv
def fox_pal(): 
    F='fox_red_fws.png'; return dict(base=patch(F,(120,470,430,690)),light=patch(F,(490,330,570,440)),white=patch(F,(530,480,600,560),(.55,.95)),black=patch(F,(405,200,455,300),(.02,.5)),ear=patch(F,(475,200,515,300),(.5,.95)))
def owl_pal():
    F='owl_great_horned_fws.png'; return dict(disc=patch(F,(690,180,750,260)),rim=patch(F,(775,200,800,300),(0,.5)),down=patch(F,(420,80,620,170)),downd=patch(F,(420,80,620,170),(0,.25)),wingd=patch(F,(640,480,900,660),(0,.4)),wingl=patch(F,(640,480,900,660),(.88,.99)),brow=patch(F,(470,230,540,275),(.75,1.)),beak=patch(F,(405,320,445,440)))
def owl_iris(k=24):
    a=lin(np.asarray(Image.open(R+'owl_great_horned_fws.png').convert('RGB'),float)/255.); out=[]; t=np.linspace(.15*np.pi,.85*np.pi,120)          # the lower half: the lid covers the top
    for r in np.linspace(0,1,k):
        rr=.56+.40*r; c=np.stack([map_coordinates(a[...,i],[262+44*rr*np.sin(t),612+57*rr*np.cos(t)],order=1) for i in range(3)],1); out.append(np.median(c,0))
    return np.array(out)*np.array([1.02,.86,.62])*np.linspace(1.06,.62,k)[:,None]
def paint(c,V,N,o,col,n1,n2,isH,de,dn,W):
    x=c.g['extra']; fc=x['face']; hs=c.hs; Lx,Ly,Lz=o['L']; ear=o['ear']; fp,op=fox_pal(),owl_pal(); a,lo,hi=fox()
    # ---- fox, from the side
    loc=lambda p:((p-c.hc)@c.hf/hs,(p-c.hc)@c.hu/hs); sk=lambda q,d:loc(c.b.march(c.H(*q),d))
    ey=np.mean([e['c']+e['o']*e['r']*.8 for e in c.eyes],0); tx=c.tipx
    M=np.array([loc(ey),loc(c.nosep),loc(c.mouth[0][-1]),sk((tx-.28,0,c.zt),-c.hu),sk((.42,0,.1),c.hu),sk((-.05,0,.1),c.hu),sk((tx*.72,0,c.zt*.5),c.hu),(-.25,-.72),(-.75,-.55),(-.62,.15)])
    U=np.array([(640,372),(836,440),(655,497),(745,514),(672,284),(585,240),(757,382),(562,560),(488,515),(472,420)],float)
    A=np.c_[M,np.ones(len(M))]; B=np.linalg.lstsq(A,U,rcond=None)[0]; rb=RBFInterpolator(M,U-A@B,kernel='thin_plate_spline',smoothing=.004); Q=np.c_[np.clip(Lx,-1.2,3),np.clip(Lz,-1.4,1.4)]; uv=np.c_[Q,np.ones(len(Q))]@B+rb(Q)
    side=ss(.25,.70,np.abs(N@c.hr)); low=np.stack([look(lo[...,i],uv[:,0],uv[:,1]) for i in range(3)],1); fin=np.stack([look(a[...,i],uv[:,0],uv[:,1]) for i in range(3)],1); fc_=low*(1-side[:,None])+fin*side[:,None]
    fc_=np.clip(fc_*1.18,0,1); g=fc_.mean(1,keepdims=True); fc_=np.clip(g+(fc_-g)*1.12,.003,1)
    # the sun in the photo: whites back to warm white, and the lit forehead back to the fox's own orange
    g=fc_.mean(1,keepdims=True); cool=np.clip((fc_[:,2:]-fc_[:,:1]*.80)/np.maximum(g,1e-3)*3.,0,1); fc_=fc_*(1-cool)+g*np.array([1.22,1.13,1.0])*cool
    base=lin(np.array([int(c.g['pal']['base'][i:i+2],16) for i in (0,2,4)])/255.); tan=np.clip(1-cool[:,0],0,1)*ss(-.42,-.10,Lz+.22*np.clip(Lx-.5,0,2)); gl=np.array([.2,.6,.2]); T=base*(g/ max(float((fp['light']*1.18)@np.ones(3)/3),1e-3))**.75
    k=(tan*fc.get('orange',.78))[:,None]; fc_=np.clip(fc_*(1-k)+T*k,.003,1)
    ff,uv=shot('fox',c,V,N,o); g=ff.mean(1,keepdims=True); hue=np.array(fc.get('gain',(1.02,.80,.62))); wh=np.clip(1-2.2*(ff.max(1)-ff.min(1))/np.maximum(ff.max(1),1e-3),0,1)[:,None]; ff=ff*(hue*(1-wh)+np.array([1.05,1.0,.93])*wh)
    nf=N@c.hf*.92+np.clip(N@c.hu,0,1)*.35; kf=(ss(.12,.52,nf)*ss(-.55,-.05,Lx)*np.maximum(ss(-.62,-.38,Lz),ss(.55,.95,Lx)))[:,None]; fc_=fc_*(1-kf)+np.clip(ff,.003,1)*kf
    hk=(isH*(1-ear))*ss(-.95,-.35,Lx); hk=hk[:,None]*fc.get('photo',1.); col=col*(1-hk)+fc_*hk; o['photow']=hk[:,0]
    # the front of the fox's face, sculpted by eye: white lips and cheeks, a clean warm bridge
    # ---- owl: tawny disc, black outer rim, pale brow that runs up into the ear
    ow=x.get('owl'); base_=lin(np.array([int(c.g['pal']['base'][i:i+2],16) for i in (0,2,4)])/255.)
    if ow:
        of,uo=shot('owl',c,V,N,o); g=of.mean(1,keepdims=True); of=np.clip((g+(of-g)*1.15)*np.array([1.62,1.22,.90])*ow.get('gain',1.25),.003,1); gm=of.mean(1,keepdims=True); wm=ow.get('warm',.45); of=of*(1-wm)+gm*base_/base_.mean()*wm; reg=np.zeros(len(V)); rimk=np.zeros(len(V)); lf=np.zeros(len(V))
        for e in c.eyes:
            w=V-(e['c']+e['o']*e['r']*.6); sd=e['sd']; u=(w@c.hr)*sd/e['r']; v=(w@c.hu)/e['r']; f_=(w@c.hf)/e['r']; r=np.sqrt(u*u+(v*1.02)**2+(f_*.45)**2); th=np.arctan2(v,u)
            on=isH*(1-ear)*ss(.0,.10,Ly*sd+.03); rr=ow.get('disc',2.3)
            reg=np.maximum(reg,on*ss(rr+.25,rr-.35,r+.10*n2)*ss(-1.75,-1.0,v-.30*np.clip(u-.4,0,2)+.10*n2)*ss(.30,.55,dn))
            rimk=np.maximum(rimk,np.exp(-((r-rr)/ow.get('rimw',.24))**2)*ss(-.35,.45,np.cos(th-ow.get('rima',.1)))*on)
        wedge=isH*(1-ear)*ss(ow.get('wz',.05),ow.get('wz',.05)+.30,Lz-.62*np.abs(Ly)+.05*n2)*ss(-.35,.15,Lx)
        k=(reg*ow.get('disck',.85))[:,None]; col=col*(1-k)+of*k; k=(wedge*ow.get('wedge',.55))[:,None]; col=col*(1-k)+of*k; k=np.clip(rimk*ow.get('rimk',.9)*(.72+.5*n2),0,1)[:,None]; col=col*(1-k)+op['rim']*.6*k
    # under the jaw is clean cream all the way back, so the chin runs into the throat with no dark edge
    k=(isH*(1-ear)*ss(-.34,-.62,Lz+.06*n2)*ss(.02,.10,o['dm']))[:,None]*.92; col=col*(1-k)+L(c.g['pal']['belly'])*.92*k
    # ---- ears: black backs and tips, cream inside
    if ear.max()>.1:
        et=o['eart']; inn=np.clip(o.get('inner',0*ear),0,1); bk=np.clip(ear*ss(.12,.42,et+.05*n2),0,1); k=bk[:,None]; col=col*(1-k)+fp['black']*k
        from coat import vn; q=np.zeros(len(V)); al=np.zeros(len(V))
        for bs,upv,face,la,el,ew in c.ears:                    # hair lines that run up and out of the ear, painted, not grown
            w=(V-bs); near=(np.linalg.norm(w,axis=1)<el*1.5)&(((V-c.hc)@c.hr)*np.sign((bs-c.hc)@c.hr)>0); q=np.where(near,(w@la)/ew,q); al=np.where(near,(w@upv)/el,al)
        st=vn(np.c_[q*1.0+al*.35*np.sign(q),al*.10,0*q],26.,5)*.6+vn(np.c_[q+al*.35*np.sign(q),al*.16,0*q],60.,9)*.4
        core=np.exp(-(q/.34)**2)*ss(.92,.45,al)*ss(-.05,.15,al); ic=fp['ear']*1.08*(1+.30*st)[:,None]; ic=ic*1.25*(1-.46*core[:,None])+fp['black']*3*.46*core[:,None]
        edge=ss(.52,.86,np.abs(q))[:,None]; ic=ic*(1-.8*edge)+base_*1.15*.8*edge
        k=(np.clip(inn*1.25,0,1)*ss(.99,.86,et)*ear)[:,None]; col=col*(1-k)+ic*k
    return col
def mirror(p): p=np.mod(p,2.); return np.where(p>1,2-p,p)
def plume(c,V,o,n1):
    """the owl's own chest and wing, laid round the neck and shoulders"""
    from scipy.ndimage import map_coordinates as mc
    a=front('owl'); s=o['s']; ang=np.arccos(np.clip(o['up'],-1,1))/np.pi; x=(V@c.hr*0+V[:,1])/.36; y=s*c.spL/.34+np.where(o['leg']>.5,o['legt']*1.6,0)
    ch=np.stack([look(a[...,i],640+530*mirror(x*.5+.5),865+330*mirror(y)) for i in range(3)],1); wg=np.stack([look(a[...,i],385+240*mirror(x*.5+.5),860+330*mirror(y)) for i in range(3)],1); k=ss(.62,.30,ang+.10*n1)[:,None]*.75; return ch*(1-k)+wg*k
def hw_f(h): return np.clip(h,0,1)
def second(c,V,N,o,n1,n2,isH,de,dn,m):
    """what grows where: owl feathers from the throat over the shoulders, fox fur through the middle, snake scales up the legs, over the rump and along the spine.
    Each mask is wide and breaks up with noise, so one coat turns into the next over a stretch of body."""
    import photo; x=c.g['extra']; fc=x['face']; ow=x['owl']; op,fp=owl_pal(),fox_pal(); s,up,leg,ear,legt=o['s'],o['up'],o['leg'],o['ear'],o['legt']; Lx,Ly,Lz=o['L']; sh,hp=c.s_sh,c.s_hip; lt=legt/np.maximum(leg,1e-3); fin=np.clip(o['fin'],0,1)
    t=(s-sh)/(hp-sh)                                                            # 0 shoulder, 1 hip
    hind=(o['s']>(sh+hp)/2)
    # scales
    sp=x.get('spine',.5)*ss(.62,.96,up+.10*n1)*(1-leg)*ss(c.s_neck*.6,c.s_neck*1.4,s)*ss(1.0,.80,(s-hp)/(1-hp)*1.0+.35)
    rump=ss(x.get('rump0',.45),x.get('rump0',.45)+.65,t+.16*n1+.05*n2+.18*np.clip(-up,0,1))*(1-leg)*ss(.56,.32,(s-hp)/(1-hp)+.06*n1)
    sx=sh+(c.P1[0]-V[:,0])/(c.P1[0]-c.P0[0])*(hp-sh); lz=(c.P0[2]-V[:,2])/c.g['frame']['rh']; Fq=x.get('saddle',3.9); ph=(s*(1-leg)+sx*leg-hp)*c.spL+.5/Fq; hq=np.exp(-((sx-hp*1.0)/(.42*(hp-sh)))**2)*(s>sh)*(s<hp+.10*(1-hp)); da=np.arccos(np.clip(up,-1,1))/np.pi*(1-leg)+(.5+lz/np.pi)*leg; saw=np.abs(np.mod(ph*Fq+.035*n1*Fq,1.)-.5)*2; saw2=np.abs(np.mod(ph*Fq+.5,1.)-.5)*2
    rl=leg*hind*ss(.60,.36,lt+.05*n1)*ss(-.36,-.26,(sx-hp)/(hp-sh)); run=np.maximum(ss(-.25,.25,t+.08*n1)*(1-leg),rl)*(1-isH)*ss(1.,.90,(s-hp)/(1-hp)+.12)
    v1=1.-(saw*1.04+da*x.get('saddlew',2.45)*(1-.30*ss(hp-.02,hp+.10,s)*(1-leg)))+.05*n2+.03*n1; v2=.36-(saw2*1.25+np.abs(da-.50)*3.4)+.07*n2+.06*n1; v2=np.where(s*(1-leg)>hp+.30*(1-hp),-9.,v2)-3.*ss(.03,.16,leg); v_=np.maximum(v1,v2)          # a diamondback: diamonds that touch along the spine, and a row of small ones between them on the side
    snk=float(x.get('snaketail',0)); ut=(s-hp)/(1-hp)
    if snk:                                                # the snake has the tail to itself: nothing on the back, diamonds that start as the scales do, and grow tighter toward the rattle
        ph=s*c.spL; Ft=x.get('tailfreq',6.2); a1=np.abs(np.mod(ph*Ft+.02*n1*Ft,1.)-.5)*2; a2=np.abs(np.mod(ph*Ft+.5,1.)-.5)*2; dt_=np.arccos(np.clip(up,-1,1))/np.pi
        v1=1.-(a1*1.02+dt_*2.15)+.05*n2; v2=.42-(a2*1.2+np.abs(dt_-.56)*3.2)+.05*n2; v_=np.maximum(v1,v2); melt=ss(-.02,.40,ut+.12*n1+.06*n2+.05*up)*(1-leg)*(1-ear); run=ss(-.30,.16,ut+.10*n1+.04*n2)*(1-leg)*(1-ear)*(.55+.45*ss(-.05,.30,ut)); v_=v_-.55*ss(.10,-.32,ut); o['snk']=melt; Lt=c.spL*(1-hp)
    if x.get('furry') and not snk:
        from coat import vn as _v; v_=v_+.022*_v(V,62.,51)                     # a few hairs cross the edge. More than this and nobody sees a snake any more
    sad=(ss(-.04,.07,v_) if x.get('furry') else ss(-.03,.06,v_))*run; sback=run*(1-leg)*ss(-.10,.30,up+.10*n1+.04*n2); ring=np.exp(-((v_-.09)/.085)**2)*run; halo=np.exp(-((v_+.09)/.060)**2)*run*(.30+.70*melt if snk else 1.); eye_=ss(.34,.56,v_)*run
    lg=leg*ss(x.get('leg0',.10),x.get('leg0',.10)+.42,lt+.14*n1+.05*n2+.34*hind)
    hd=fc.get('scale',0.)*isH*(1-ear)*np.maximum.reduce([np.exp(-(Ly/fc.get('bridgew',.24))**2)*ss(.95,.55,dn*0+Lx*.0)*ss(.16,.40,dn)*ss(-.10,.12,Lz+.30*np.clip(Lx-.4,0,2)),ss(.30,.75,Lz)*ss(.55,-.1,Lx)*.9])*ss(1.2,1.6,de)
    sc=np.clip(np.maximum.reduce([sp*.0,rump*x.get('rumpk',0.),lg,hd,np.maximum(sad*.95,sback)*ss(.94,.74,(s-hp)/(1-hp))]),0,1)
    if snk: sc=np.maximum(sc*(leg>.5),melt)
    # feathers
    ma=ow.get('mantle',.6); na_=(s-c.s_neck)/(sh-c.s_neck); f1=ss(-.45,.40,na_+.30*n1+.08*n2)*ss(-.10-.95*sh/(hp-sh)*.9,-.10-.45*sh/(hp-sh)*.9,t+.10*n1)*ss(ma+.18,ma-.42,t+.20*n1+.05*n2+.30*np.clip(up,0,1))*(1-leg)*(1-isH**3); f2=leg*ss(.62,.24,lt+.16*n1+.05*n2)*np.where(hind,ow.get('hind',.80),ow.get('legs',.9))
    u2=ss(.02,-.92,up+.16*n1+.06*n2)*(1-leg)*(1-isH); bib=.85*u2; o['bib']=bib; scu=ss(-.42,-.66,up+.05*n1)*(1-leg)**2*(1-isH)**2*ss(c.s_neck*1.05,c.s_neck*1.5,s)*ss(hp+.04,hp-.06,s); o['scute']=scu; crown=ow.get('crown',0.)*np.sqrt(np.clip(isH,0,1))*(1-ear)*ss(.25,-.55,Lx+.12*n1)*ss(-.35,.15,Lz); br=ow.get('cheek',.0)*np.sqrt(np.clip(isH,0,1))*(1-ear)*ss(-.05,-.55,Lx+.12*n1)*ss(.75,.2,Lz)
    fur=x.get('furry',0)                                    # a real fox coat: feathers stay by the wing's root, scales in the diamonds, the belly plates and the lower legs
    if fur:
        cf=np.clip(np.maximum.reduce([f1,.8*f2,.6*br,.45*crown]),0,1); o['fcol']=cf
        f1=f1*ss(.42,.16,np.sqrt(((t+.02)/.9)**2+((up-.55)/1.5)**2)+.07*n1+.03*n2)*ss(c.s_neck*1.8,c.s_neck*3.2,s); f2=0*f2; br=0*br; crown_t=0*crown
        lg=leg*ss(.52,.80,lt+.10*n1+.04*n2); sc=np.clip(np.maximum.reduce([lg,hd,sad*.95*ss(1.02,.86,(s-hp)/(1-hp))]),0,1) if not snk else np.clip(np.maximum(lg,melt),0,1)
    else: crown_t=crown
    fe=np.clip(np.maximum.reduce([f1,f2,br,crown_t,fin*(0 if x.get('five') else 1)]),0,1)*(1-ss(.45,.85,sc*.9)); bare=np.clip(o['bare'],0,1)
    if snk: scu=np.maximum(scu,ss(-.40,-.66,up+.05*n1)*(1-leg)**2*ss(.10,.22,ut)); o['scute']=scu
    o['scale']=sc*(1-bare)*(1-ear)*(1-scu); o['feather']=fe*(1-bare)*(1-ear)*(1-scu)
    # colour follows the same masks a little earlier than the texture does
    col=o['col']; hi=fox()[2]; hz=look(hi,60+360*mirror(V[:,0]/.34),480+215*mirror(np.where(leg>.5,V[:,2],up*.35+V[:,1])/.22)); col=col*(1+(hz-1)*.75*(1-isH)*(1-ear))[:,None]; und=np.clip(ss(.05,-.7,up)*(1-leg),0,1); lum=col.mean(1,keepdims=True)
    fk=(np.clip((o['fcol']*(1-bare)*(1-ear)*(1-scu) if fur else o['feather'])*1.1,0,1)*ow.get('tint',.92))[:,None]; mot=ss(-.25,.45,n2+.5*n1)[:,None]; cream=L(c.g['pal']['belly'])*.92; bs_=L(c.g['pal']['base'])
    # ONE palette, the fox's: feathers are its russet greyed a little by the owl, scales are its russet gone dark. The owl and the snake bring pattern and texture, not paint
    cape=np.clip(crown*(.35 if fur else .9)+(1-leg)*(1-isH**3)*ss(-.40,.35,up+.18*n1)*ss(.80,.10,t+.22*n1),0,1); o['bib']=np.clip(np.maximum(bib,.45*(1-cape)*(1-isH)),0,1)      # the owl lies over the pet like a jackal's saddle: crown, nape, wing shoulders
    tan_=(op['disc']*1.05+bs_*.18)*(1-.30*mot)*(1-.36*np.clip(crown,0,1))[:,None]; tan_=tan_*(.45+.55*(1-snk))+bs_*.55*snk*(1-.35*mot); owc=(bs_*.80+op['disc']*.32)*(1-.30*mot)*(1-cape[:,None])+tan_*cape[:,None]; owc=owc*(1-u2[:,None])+cream*u2[:,None]; k=fk*(.55+.33*cape[:,None]); col=col*(1-k)+owc*k
    if fur:                                                # the owl's barring, carried by the hair: broken dark ticks across the cape
        from coat import vn
        flk=ss(.10,.50,vn(V*np.array([1.,1.6,1.]),34.,41+5)*.75+vn(V,15.,41+9)*.45)      # the crown is flecked, never ringed: rings say tabby
        tick=ss(.05,.60,np.sin(2*np.pi*(s*c.spL*13.+.55*n1+.25*n2+1.2*np.abs(up)))+.55*n2); hm=ss(.30,.70,isH); tick=(tick*(1-hm)+flk*hm)*np.maximum(cape,.9*crown); hb=isH*(1-ear)*ss(.25,-.25,Lx)*ss(-.55,-.25,Lz); col=col*(1-hb*(.16+.20*ss(-.3,.5,vn(V*np.array([.6,1.,1.]),24.,71))+.16*ss(-.2,.6,vn(V,60.,73))))[:,None]; k=(tick*np.where(isH>.5,.40,.45)*(1-bare)*(1-ear)*(1-scu))[:,None]; col=col*(1-k)+L(c.g['pal']['mark'])*1.4*k
    gr=photo.snake_color(np.where(leg>.5,.35,up)); g_=gr.mean(1,keepdims=True); gr=np.clip((g_+(gr-g_)*x.get('snakesat',1.3))*np.array(x.get('snakegain',(1.5,1.35,.95))),.004,1)
    bk_=isH*(1-ear)*ss(.20,-.40,Lx)*ss(-.6,-.2,Lz); col=col*(1-(.20*bk_ if snk else 0*bk_))[:,None]
    if snk:                                                # sand and olive under the fox's russet: the ground colour turns over the same stretch as the hair gives way to scale
        gd=L(x.get('tailground','a98a4e'))*(1+.16*n2)[:,None]; gb=L(x.get('tailbelly','e6d7ab')); u3=ss(.05,-.60,up)[:,None]; gd=gd*(1-u3)+gb*u3; k=(ss(.02,.85,ut+.10*n1+.04*n2)**.85*(1-leg)*(1-ear))[:,None]*.96; mid_=bs_*np.array([.95,.93,.90])*(1-u3)+cream*.92*u3; k0=(ss(-.12,.20,ut+.08*n1)*(1-leg)*(1-ear))[:,None]*.85; col=col*(1-k0)+mid_*k0; col=col*(1-k)+gd*k
    hu=x.get('snakehue',.16); core=bs_*(np.array([.185,.16,.17]) if fur else np.array([.19,.165,.18])); rim_=bs_*np.array([.13,.12,.15])+.004
    gm=np.maximum(sad*.88,hd*fc.get('green',.6))*(1-bare)*(1-ear); jit=.16*n2; k=np.clip(gm+jit*gm*(1-gm)*4,0,1)[:,None]*x.get('scaletintk',.94); tone_=(core*(1-hu)+gr*.55*hu)*(1+1.15*eye_)[:,None]; col=col*(1-k)+tone_*k
    k=(ring*(.76 if fur else .80)*(1-bare))[:,None]; col=col*(1-k)+rim_*k; k=(halo*np.where(leg>.5,.42,.62)*(.90 if fur else 1.)*(1-gm)*(1-bare))[:,None]; col=col*(1-k)+cream*k
    if x.get('five'):                                     # the picture test with elk and shark too: spots on the flank, slate fins, gills
        from coat import vn
        sp5=ss(.20,.42,vn(V,17.,77))*ss(-.15,.35,up)*(1-leg)*(1-isH)*(1-ss(.3,.7,sc))*(1-fin)*.85; col=col*(1-sp5[:,None])+L('f3e6cd')*sp5[:,None]
        a5=(s-sh*.72)/(sh*.30); g5=ss(.70,.95,np.cos(2*np.pi*a5*3.5))*(a5>0)*(a5<1)*np.exp(-((up-.1)/.42)**4)*(1-leg)*(1-isH); col=col*(1-g5[:,None])+L('1b2530')*g5[:,None]
        fk5=np.clip(fin*1.1,0,1)[:,None]; col=col*(1-fk5)+(L('5f7688')*(1+.12*n2[:,None]))*fk5; o['scale']=o['scale']*(1-fk5[:,0]); o['feather']=o['feather']*(1-fk5[:,0]); o['len']=o['len']*(1-fk5[:,0])
    sk_=(leg*ss(.22,.66,lt+.12*n1+.05*n2)*x.get('stocking',.95))[:,None]; col=col*(1-sk_)+(fp['black']*2.6+np.array([.010,.012,.006]))*sk_
    if fur:
        near=ss(-.02,-.20,v_*run-(1-run)*.4) if not snk else 1-ss(.10,.85,melt)                  # hair shortens as it reaches a diamond, so the scales lie in the coat and not under it
        body_=(1-isH)*(1-ear); prof=.034+.020*np.exp(-((s-c.s_neck*2.0)/(c.s_neck*1.3))**2)+.010*np.clip(-up,0,1)*(1-leg)+.012*leg*hind*ss(.45,.15,lt)
        prof=prof*(1-.62*leg*ss(.18,.60,lt)); tl_=ss(hp+.02,hp+.12,s)*(1-leg); prof=prof*(1-tl_)+np.maximum(prof,o['len'])*tl_
        top_=ss(-.05,.45,up+.05*n1)*run*(1-leg); prof=prof*(1-.66*top_); lb=np.maximum(np.where(top_>.02,np.minimum(o['len'],prof+.004),o['len']),prof)          # short along the diamonds, so nothing stands up between them
        back_=np.clip(isH*(1-ear),0,1)*ss(.15,-.35,Lx)*ss(-.55,-.25,Lz); lh_=np.maximum(o['len'],.036*back_)*(1-.75*ss(-.30,-.55,Lz)*isH)
        o['len']=(lb*body_+lh_*(1-body_))*(.30+.70*near)
        o['col']=np.clip(col,.002,1); o['len']=o['len']*(1-ss(.1,.6,scu))*(1-ss(.30,.75,np.maximum(sc,fe)))*ss(.13,.42,dn)*(1-ss(.16,.05,o['dm'])*isH); return
    o['col']=np.clip(col,.002,1); o['len']=o['len']*(1-ss(.1,.6,scu))*(1-.8*(1-ear)*(1-leg)*ss(-.25,-.55,Lz)*ss(c.s_neck*5,c.s_neck*3,s))*(1-ss(.35,.8,np.maximum(sc,fe)))*(1-.80*ss(-.05,.45,up)*(1-leg)*(1-isH)*ss(-.05,.10,(s-hp)/(1-hp)))*ss(.13,.42,dn)*(1-ss(.16,.05,o['dm'])*isH)
if __name__=='__main__': print({k:hexof(v) for k,v in fox_pal().items()},{k:hexof(v) for k,v in owl_pal().items()},[hexof(v) for v in owl_iris(6)])
