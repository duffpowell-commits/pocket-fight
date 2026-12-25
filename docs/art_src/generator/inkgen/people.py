"""People in Wildmade's locked look: python3 people.py KEY OUT [--tex 1024]
Each garment, the hair and the skin is a body of its own, so ink runs where they meet. Faces and cloth are drawn straight onto the sheets.
Made up people: no photo and no real person was used. z up, nose at +x, left side at +y, metres."""
import bpy,sys,json,numpy as np
from scipy.spatial import cKDTree
from sdf import Body,nrm
from coat import ss,vn,lin
rb=lambda d,w,a=.0009: ss(w+a,w-a*.3,np.abs(d))
V3=lambda *a: np.array(a,float)
class Piece:
    def __init__(s,name,mat,col,sheet=0,tris=900,vox=.006,**k): s.name,s.mat,s.col,s.sheet,s.tris,s.vox,s.k=name,mat,col,sheet,tris,vox,k; s.b=Body()
class Person:
    def __init__(s): s.p=[]; s.info={}
    def add(s,*a,**k): q=Piece(*a,**k); s.p.append(q); return q.b
HC=V3(.012,0,1.455); SCALE=1.; POSE=None
def H(x,y,z,k=1.): return HC+V3(x,y,z)*k
def legs(P,c,wide=1.,top=.80,cuff=.12,mat='cloth',flare=1.,**k):
    b=P.add('trousers',mat,c,0,2200,**k)
    b.tube('seat',[(0,0,top+.10),(-.008,0,top),(-.004,0,top-.07)],[.120*wide,.142*wide,.110*wide],[.092*wide,.112*wide,.088*wide],k=.03)
    for y in (1,-1): b.tube('leg',[(0,y*.068,top-.01),(.014,y*.086,.45),(-.004,y*.094,cuff)],[.080*wide,.064*wide,.058*wide*flare],[.092*wide,.070*wide,.064*wide*flare],k=.03,folds=[(.52,0),(.93,0)])
def boots(P,c,h=.26,sole='241c1c',cuffc=None):
    b=P.add('boots','leather',c,0,1300)
    for y in (1,-1):
        b.tube('shaft',[(-.004,y*.094,h),(-.006,y*.095,h*.55),(.004,y*.096,.055)],[.066,.056,.050],[.074,.062,.056],k=.03,folds=[(.62,0)]); b.ell((.062,y*.101,.050),(.118,.056,.050),fwd=(1,y*.10,0),k=.035); b.ell((-.020,y*.096,.045),(.060,.050,.045),k=.03)
    s_=P.add('soles','flat',sole,0,420)
    for y in (1,-1): s_.ell((.048,y*.100,.012),(.142,.063,.017),fwd=(1,y*.10,0),k=.01)
    if cuffc:
        q=P.add('bootcuff','cloth',cuffc,0,500)
        for y in (1,-1): q.tube('c',[(-.004,y*.094,h+.018),(-.004,y*.094,h-.030)],[.074,.076],[.082,.084],k=.01)
def torso(P,name,c,sh=.168,hem=.80,mat='cloth',wa=.128,be=.0,ch=.104,neck=1.265,tris=2000,**k):
    b=P.add(name,mat,c,0,tris,**k)
    b.tube('trunk',[(0,0,hem),(.006+be*.3,0,.93),(.004+be*.15,0,1.06),(-.004,0,1.165),(-.006,0,1.225),(-.004,0,neck)],[wa+.012,wa,sh*.86,sh*.94,sh*.62,.066],[ch*.98+be,ch*.92+be,ch+be*.3,ch*.92,ch*.70,.066],k=.03,folds=[(.12,0),(.40,1.2)]); return b
ARM=lambda sh,y,out=.0: [V3(-.004,y*(sh-.012),1.180),V3(-.022,y*(sh+.070+out),.965),V3(.040,y*(sh+.112+out),.775)]
def sleeves(b,sh,to=1.,w=1.,cuff=1.,out=0.):
    for y in (1,-1):
        a=ARM(sh,y,out); 
        if to<1: 
            if to<=.5: a=[a[0],a[0]*(1-to)+a[1]*to,a[0]*(1-2*to)+a[1]*2*to]
            else: q=(to-.5)*2; a=[a[0],a[1],a[1]*(1-q)+a[2]*q]
        b.tube('sleeve',a,[.060*w,.050*w,.044*w*cuff],[.064*w,.053*w,.046*w*cuff],k=.035,folds=[(.52,2.2),(.90,0)])
def arms_hands(P,skin,sh,fr=0.,out=0.,glove=None,tat=False):
    if fr<1:
        b=P.add('forearms','skin',skin,0,900,tat=tat)
        for y in (1,-1): a=ARM(sh,y,out); b.tube('fore',[a[0]*.5+a[1]*.5,a[1],a[1]*.45+a[2]*.55,a[2]+V3(.004,y*.002,-.012)],[.043,.041,.037,.027],[.046,.044,.040,.023],k=.02)
    b=P.add('hands','skin',glove or skin,0,1700,.0042,fingers=1,mat2='leather' if glove else None)
    for y in (1,-1):
        w=ARM(sh,y,out)[2]; d=nrm(V3(.30,y*.10,-1)); f=nrm(V3(1,-y*.25,.30)); side=nrm(np.cross(d,V3(0,y,0))); q=w+d*.045
        b.tube('palm',[w-d*.010,w+d*.030,w+d*.072],[.022,.034,.034],[.024,.020,.017],lat=(1,0,.2),k=.012)
        for i,o in enumerate((.026,.009,-.009,-.026)): r=w+d*.066+V3(1,0,.25)*o; L=(.050,.058,.054,.042)[i]; b.tube('f',[r,r+d*L*.55+V3(.004,-y*.008,0),r+d*L+V3(.004,-y*.022,0)],[.0098,.0092,.0072],[.0098,.0092,.0072],k=.004)
        b.tube('f',[w+d*.022+V3(.026,-y*.004,0),w+d*.052+V3(.050,-y*.010,0),w+d*.080+V3(.052,-y*.014,0)],[.0125,.0110,.0082],[.0125,.0110,.0082],k=.008)
def head(P,skin,jaw=1.,long=1.,nose=1.,face=None,ears=True):
    b=P.add('head','skin',skin,1,3000,.0038,face=face or {}); P.info['skin']=skin
    b.tube('neck',[(-.012,0,1.215),(-.010,0,1.30),(.0,0,1.39)],[.062,.050,.054],[.060,.054,.060],k=.03)
    b.ell(H(-.012,0,.022),(.138,.124,.142),k=.04); b.ell(H(.036,0,-.070*long),(.092,.086*jaw,.082*long),k=.07); b.ell(H(.066,0,-.118*long),(.042,.044*jaw,.034),k=.05)
    for y in (1,-1): b.ell(H(.070,y*.060,-.046),(.050,.040,.040),k=.05); b.ell(H(.112,y*.050,.040),(.022,.034,.012),fwd=(1,y*.35,0),k=.035)
    b.tube('nose',[H(.122,0,.018),H(.140,0,-.012),H(.152+.012*nose,0,-.040)],[.010,.013,.020*nose],[.012,.014,.017*nose],k=.022); 
    for y in (1,-1): b.ell(H(.136,y*.016*nose,-.044),(.013,.010*nose,.010),k=.012)
    if ears:
        for y in (1,-1): b.ell(H(-.012,y*.126,-.022),(.026,.013,.038),fwd=(1,y*-.35,0),up=(-.15,0,1),k=.014); b.ell(H(.000,y*.137,-.020),(.012,.008,.022),fwd=(1,y*-.35,0),k=.008,op=-1)
def flat(b,z,c=(0,0),R=3.): b.ell((c[0],c[1],z-R),(R,R,R),k=.004,op=-1)      # cut a hem level: tubes end in a dome
def cap(b,g=.013,front=.105,low=-.10,open_=.095):
    """hair that lies on the skull: a shell with the face cut out of it"""
    b.ell(H(-.012,0,.022),(.138+g,.124+g,.142+g),k=.03); b.ell(H(-.045,0,-.045),(.112+g,.118+g*.8,.110),k=.04)
    b.ell(H(.150,0,-.055),(.135,open_,front+.03),k=.02,op=-1)
def lock(b,pts,w,h=None,k=.012,**m): h=h or [v*.62 for v in w]; b.tube('lock',pts,w,h,k=k,strand=1,**m)
def people(key):
    P=Person(); R=np.random.default_rng(3)
    if key=='trail':                     # wide hat, striped poncho, long braid
        sk='8a5a3c'; head(P,sk,jaw=.98,nose=1.05,face=dict(iris='4a2c18',brow='1c1214',lash=1.2,mouth='7a3a30',smile=.35,open=.95,cheek=.9)); arms_hands(P,sk,.150,fr=0.)
        legs(P,'4a3f4c',.98,cuff=.20); boots(P,'5a3626',.36,cuffc='8d7458')
        b=torso(P,'shirt','b9a98a',.150); sleeves(b,.150,.98,.92)
        q=P.add('poncho','weave','3f6660',0,2600,.0065,bands=('d9c9a2','7c3f38'),hem=.735)
        q.tube('drape',[(-.004,0,1.262),(-.004,0,1.205),(.0,0,1.05),(.004,0,.88),(.006,0,.745)],[.070,.168,.250,.292,.318],[.070,.116,.150,.172,.186],k=.02,folds=[]); q.ell((.004,0,.720),(.160,.285,.070),k=.01,op=-1); flat(q,.728)
        s_=P.add('scarf','cloth','c9b48c',0,900); s_.tube('roll',[(.058,0,1.255),(0,.074,1.268),(-.070,0,1.275),(0,-.074,1.268),(.060,.002,1.253)],[.026]*5,[.030]*5,lat=(0,0,1),k=.02,folds=[(.25,0),(.6,1)])
        h=P.add('hair','hair','1f1618',1,1500,.005); cap(h,.012,.105,open_=.092); 
        pts=[H(-.085,.075,-.100),H(-.020,.118,-.180),H(.060,.120,-.290),H(.110,.108,-.400),H(.140,.100,-.520),H(.150,.098,-.610)]
        for i in range(9):
            t=i/8; a=np.array(pts); u=np.linspace(0,1,len(a)); c=V3(*[np.interp(t,u,a[:,j]) for j in range(3)]); c2=V3(*[np.interp(min(1,t+.12),u,a[:,j]) for j in range(3)]); r=.034*(1-.35*t)
            for y in (1,-1): o=V3(0,1,0)*y*r*.42; lock(h,[c-(c2-c)*.5+o*1.35,c+o*.9,c2-o*.35],[r*.55,r*.92,r*.40],k=.004)
        lock(h,[pts[-1]+V3(0,0,-.005),pts[-1]+V3(.004,0,-.05),pts[-1]+V3(.0,.004,-.10)],[.020,.026,.006],k=.004)
        t_=P.add('tie','flat','7c3f38',1,160,.004); t_.tube('t',[pts[-1]+V3(0,0,.012),pts[-1]+V3(0,0,-.016)],[.024,.024],[.021,.021],k=.004)
        for y in (1,-1): lock(h,[H(.070,y*.080,.085),H(.080,y*.110,.0),H(.066,y*.116,-.085)],[.018,.015,.005],k=.012)
        c=P.add('hat','felt','a08358',1,2300,.0045); 
        c.ell(H(-.022,0,.098),(.232,.236,.0150),fwd=(1,0,.20),k=.01); c.ell(H(-.036,0,.105),(.146,.142,.118),fwd=(1,0,.20),k=.022); c.ell(H(-.040,0,.235),(.085,.024,.034),fwd=(1,0,.20),k=.03,op=-1); c.ell(H(.0,0,.0),(.30,.30,.062),fwd=(1,0,.20),k=.006,op=-1)
        w=P.add('hatband','flat','3a2326',1,420,.005); w.ell(H(-.036,0,.124),(.150,.146,.017),fwd=(1,0,.20),k=.004)
        P.info.update(brim=.262)
    if key=='cloak':                     # hood, big scarf, light hair, wrapped shins
        sk='e3b48e'; head(P,sk,jaw=.90,nose=.85,face=dict(iris='4d7a5a',brow='8d7a62',lash=1.05,mouth='a35a4a',smile=.15,open=1.05,cheek=1.,freckle=1),ears=True); arms_hands(P,sk,.142,fr=0.,glove=None)
        legs(P,'6a5a4a',.94,cuff=.30,flare=1.15); boots(P,'3a2b2c',.20)
        wr=P.add('wraps','wrap','bfae8e',0,700)
        for y in (1,-1): wr.tube('w',[(.006,y*.090,.33),(-.002,y*.093,.17)],[.054,.049],[.060,.054],k=.01)
        b=torso(P,'tunic','8c8f78',.142,hem=.80,wa=.122); b.tube('trunk',[(.004,0,.92),(.006,0,.80),(.008,0,.62)],[.128,.158,.176],[.104,.132,.146],k=.03); flat(b,.665); sleeves(b,.142,1.,.95,1.25)
        be=P.add('belt','leather','4a2d22',0,420); be.tube('b',[(.005,0,.905),(.005,0,.868)],[.133,.135],[.107,.109],k=.006)
        q=P.add('cloak','cloth','5b3a5e',0,2900,.0065,lining='8d6a86'); 
        q.tube('back',[(-.012,0,1.262),(-.030,0,1.200),(-.060,0,.98),(-.085,0,.68),(-.100,0,.42)],[.080,.176,.226,.262,.292],[.074,.112,.128,.140,.156],k=.02,folds=[]); q.ell((.130,0,.62),(.215,.170,.62),k=.03,op=-1); q.ell((-.055,0,.62),(.105,.215,.52),k=.03,op=-1); q.ell((-.10,0,.36),(.20,.32,.075),k=.03,op=-1)
        ho=P.add('hood','cloth','5b3a5e',1,2000,.0055); ho.ell(H(-.036,0,.028),(.172,.162,.186),k=.03); ho.tube('fall',[H(-.120,0,.120),H(-.200,0,.060),H(-.230,0,-.030)],[.090,.060,.016],[.080,.050,.016],k=.06); ho.tube('nk',[H(-.030,0,-.10),H(-.020,0,-.215)],[.140,.128],[.128,.110],k=.05); ho.ell(H(.110,0,.000),(.200,.128,.160),k=.02,op=-1); ho.ell(H(.02,0,-.02),(.128,.140,.150),k=.02,op=-1)
        s_=P.add('scarf','knit','d8c6a0',0,1300,.0055); s_.tube('roll',[(.082,0,1.235),(.0,.100,1.262),(-.085,0,1.285),(0,-.100,1.262),(.084,.002,1.238)],[.042]*5,[.034]*5,lat=(0,0,1),k=.02); s_.tube('tail',[(.092,-.050,1.215),(.118,-.070,1.10),(.112,-.078,.985)],[.036,.042,.046],[.017,.014,.011],k=.02)
        h=P.add('hair','hair','cdb48a',1,1500,.0045); cap(h,.010,.110,open_=.100)
        for y0,z0,y1,z1,w in ((.010,.150,.062,.058,.030),(-.020,.150,-.046,.050,.030),(.040,.140,.098,.010,.026),(-.050,.140,-.100,.0,.026),(.0,.152,.012,.072,.024),(.055,.12,.112,-.05,.020),(-.06,.12,-.112,-.055,.020)): lock(h,[H(.030,y0*.7,z0),H(.120-abs(y0)*.3,(y0+y1)*.5,(z0+z1)*.5+.028),H(.146-abs(y1)*.45,y1,z1)],[w*.8,w,w*.12],k=.007)
    if key=='tinker':                    # beard, knit cap, dungarees, pack
        sk='c98d68'; SH=.186; head(P,sk,jaw=1.10,long=1.,nose=1.35,face=dict(iris='4a5f78',brow='5a2f1f',browt=1.7,lash=.75,mouth='8a4a3c',smile=.45,open=.82,cheek=1.1)); arms_hands(P,sk,SH,out=.012)
        b=torso(P,'shirt','cfc2a6',SH,wa=.156,be=.030,ch=.118,mat='check',check='8e5a4a'); sleeves(b,SH,.62,1.16,1.12,out=.012)
        legs(P,'3c4c66',1.16,cuff=.16,mat='denim'); boots(P,'6a4a30',.23)
        d=P.add('bib','denim','3c4c66',0,1700); d.tube('t',[(.012,0,.79),(.018,0,.93),(.014,0,1.045),(.008,0,1.105)],[.172,.170,.150,.110],[.150,.152,.142,.128],k=.02,folds=[(.2,0)]); d.ell((-.13,0,1.12),(.13,.24,.125),k=.02,op=-1)
        for y in (1,-1): d.tube('strap',[(.110,y*.078,1.085),(.072,y*.098,1.185),(-.010,y*.104,1.232),(-.090,y*.075,1.165),(-.115,y*.050,1.05)],[.020]*5,[.012]*5,lat=(0,1,0),k=.008)
        k_=P.add('pocket','denim','34435b',0,500,.005); k_.ell((.152,0,1.000),(.024,.062,.046),k=.01)
        bt=P.add('buttons','flat','b9a98a',0,160,.004); [bt.ell((.140,y*.078,1.070),(.012,.013,.013),k=.002) for y in (1,-1)]
        pk=P.add('pack','leather','6d5638',0,1500); pk.ell((-.215,0,1.055),(.098,.150,.170),k=.03); pk.ell((-.205,0,.925),(.095,.140,.080),k=.05); pk.tube('flap',[(-.150,0,1.215),(-.225,0,1.225),(-.306,0,1.130)],[.140,.146,.110],[.020,.022,.016],k=.012); pk.ell((-.305,0,.985),(.030,.074,.066),k=.012)
        ro=P.add('bedroll','cloth','8e5a4a',0,800); ro.tube('r',[(-.205,-.205,1.275),(-.205,0,1.280),(-.205,.205,1.275)],[.056]*3,[.056]*3,lat=(0,0,1),k=.01); 
        rs=P.add('rollstraps','leather','3a2720',0,300,.005); [rs.tube('s',[(-.205,y-.012,1.277),(-.205,y+.012,1.277)],[.060,.060],[.060,.060],lat=(0,0,1),k=.004) for y in (-.11,.11)]
        h=P.add('beard','hair','7a3f26',1,2300,.0045); h.ell(H(.040,0,-.108),(.098,.100,.090),k=.04); h.ell(H(-.012,0,-.030),(.096,.129,.075),k=.03); h.ell(H(.125,0,.020),(.075,.098,.085),k=.015,op=-1); h.ell(H(.156,0,-.083),(.030,.030,.0085),k=.006,op=-1)
        for i in range(11): y=-.085+.017*i; c=1-(y/.10)**2; lock(h,[H(.085+.030*c,y*.85,-.115),H(.108+.030*c,y*.95,-.175-.02*c),H(.098+.022*c,y*.70,-.205-.075*c+.012*(i%2))],[.016,.019,.004],[.014,.016,.004],k=.010)
        for y in (1,-1): lock(h,[H(.150,y*.004,-.060),H(.150,y*.040,-.070),H(.118,y*.082,-.098)],[.012,.016,.004],[.012,.012,.004],k=.006)
        c=P.add('cap','knit','a24a35',1,1500,.005); c.ell(H(-.022,0,.052),(.152,.140,.150),k=.03); c.ell(H(-.060,0,.175),(.060,.055,.045),k=.06); c.ell(H(.0,0,-.110),(.42,.42,.180),k=.004,op=-1)
        cu=P.add('capcuff','rib','8a3a2a',1,900,.005); cu.ell(H(-.020,0,.092),(.164,.152,.034),fwd=(1,0,.10),k=.006)
    if key=='artist':                    # curls, round glasses, long coat, satchel
        sk='5b3a2c'; head(P,sk,jaw=.94,nose=1.15,face=dict(iris='3a2116',brow='150e10',lash=1.1,mouth='6b2f2c',smile=.6,open=.95,cheek=.7,glasses=1)); arms_hands(P,sk,.158)
        legs(P,'6f7c5a',.92,cuff=.19,flare=1.10); boots(P,'2f2a30',.15); 
        so=P.add('socks','stripe','d2b48a',0,500,band='7c3f38')
        for y in (1,-1): so.tube('s',[(.0,y*.092,.24),(-.004,y*.095,.13)],[.045,.043],[.050,.048],k=.01)
        b=torso(P,'jumper','d9c79c',.150,hem=.83,mat='knit',wa=.120)
        co=P.add('coat','cloth','44587a',0,3000,.006,lining='6c80a0'); 
        co.tube('t',[(-.010,0,1.250),(-.010,0,1.185),(-.004,0,1.05),(-.004,0,.90),(-.010,0,.68),(-.016,0,.50)],[.084,.166,.162,.160,.196,.232],[.080,.112,.126,.126,.146,.168],k=.03,folds=[(.45,1.3)]); sleeves(co,.158,.90,1.12,1.15); co.ell((.190,0,.83),(.130,.070,.62),k=.02,op=-1); co.ell((.0,0,.80),(.112,.140,.34),k=.02,op=-1); co.ell((-.01,0,.50),(.125,.190,.12),k=.02,op=-1); co.ell((.20,0,.45),(.16,.085,.22),k=.02,op=-1); flat(co,.475)
        ck=P.add('cuffs','cloth','6c80a0',0,420)
        for y in (1,-1): a=ARM(.158,y); e=a[1]*.2+a[2]*.8; d=nrm(a[2]-a[1]); ck.tube('c',[e-d*.020,e+d*.022],[.0585,.060],[.061,.0625],k=.006)
        col=P.add('collar','cloth','44587a',0,800,.005)
        for y in (1,-1): col.tube('c',[(-.070,y*.030,1.285),(-.010,y*.086,1.272),(.070,y*.070,1.215),(.108,y*.062,1.130)],[.026,.032,.036,.008],[.012,.012,.011,.008],lat=(0,0,1),k=.012)
        st=P.add('strap','leather','5a3626',0,600,.005); st.tube('s',[(-.020,-.128,1.205),(.095,-.070,1.130),(.142,.040,.985),(.128,.150,.850),(.030,.205,.775)],[.018]*5,[.010]*5,lat=(0,.6,.7),k=.006)
        sa=P.add('satchel','leather','7d5232',0,1100); sa.ell((.030,.262,.690),(.118,.040,.092),k=.02); sa.tube('flap',[(.030,.262,.782),(.030,.300,.745),(.030,.306,.665)],[.116,.118,.108],[.016,.013,.010],lat=(1,0,0),k=.01)
        bk=P.add('book','flat','d9cdb0',0,220,.005); bk.ell((.012,.262,.790),(.074,.018,.062),k=.004)
        pn=P.add('pencil','flat','a24a35',1,120,.0035); pn.tube('p',[H(-.075,.140,.030),H(.075,.142,.018)],[.0055,.0055],[.0055,.0055],k=.001)
        h=P.add('hair','curl','1a1214',1,3600,.0045); cap(h,.014,.110,open_=.100); 
        n=70; g=np.pi*(3-5**.5)
        for i in range(n):
            z=1-1.55*i/n; r=(1-z*z)**.5; a=g*i; d=V3(r*np.cos(a),r*np.sin(a),z); 
            if d[0]>.62 and d[2]<.60: continue
            if d[2]<-.35 and d[0]>.1: continue
            q=H(-.020,0,.045)+d*V3(.150,.142,.160)*(1+.05*R.random()); h.ell(q,(.040,.040,.038),k=.012)
        gl=P.add('glasses','flat','2a2024',1,900,.0032)
        for y in (1,-1):
            a=np.linspace(0,2*np.pi,15); c=H(.137,y*.054,.004); gl.tube('r',[c+V3(-.012*abs(np.cos(q)*(1 if np.cos(q)*y>0 else .2)),.041*np.cos(q),.041*np.sin(q)) for q in a],[.0052]*15,[.0052]*15,lat=(1,0,0),k=.001,n=44); gl.tube('t',[H(.122,y*.096,.010),H(.060,y*.128,.010),H(-.010,y*.134,.0)],[.0045]*3,[.0045]*3,k=.001)
        gl.tube('br',[H(.143,.014,.010),H(.148,0,.016),H(.143,-.014,.010)],[.005]*3,[.005]*3,k=.001)
    return P
def smooth(V,F,it):
    from creature import smooth as s_; return s_(V,F,it)
def build(key,OUT,TEX=1024,INKS=2048):
    P=people(key); bpy.ops.wm.read_factory_settings(use_empty=True); VV=[];FF=[];TG=[];o=0
    for i,p in enumerate(P.p):
        b=p.b; e=np.concatenate([np.r_[t['Q']-np.maximum(t['w'],t['h'])[:,None],t['Q']+np.maximum(t['w'],t['h'])[:,None]] for t in b.tubes]+[np.array([q['c']-q['r'].max(),q['c']+q['r'].max()]) for q in b.ells if q['op']>0])
        lo,hi=e.min(0)-.02,e.max(0)+.02
        if not b.tubes: b.tube('none',[(0,0,-9),(0,0,-9.1)],[.01,.01],[.01,.01],k=.001)
        v,f=b.mesh(lo,hi,p.vox); v=smooth(v,f,3 if p.vox<.005 else 5)
        me=bpy.data.meshes.new('p'); me.from_pydata(v,[],f); ob=bpy.data.objects.new('p',me); bpy.context.scene.collection.objects.link(ob); bpy.context.view_layer.objects.active=ob; [x.select_set(False) for x in bpy.context.scene.objects]; ob.select_set(True)
        m=ob.modifiers.new('d','DECIMATE'); m.ratio=min(1,p.tris/len(f)); bpy.ops.object.modifier_apply(modifier='d'); n=len(me.vertices); v=np.empty(n*3,np.float32); me.vertices.foreach_get('co',v); v=v.reshape(-1,3).astype(float); f=np.array([q.vertices[:] for q in me.polygons])
        N=nrms(v,f); k=np.arange(0,n,max(1,n//60))
        if np.mean([b.f(q) for q in (v+N*.003)[k]])<0: f=f[:,::-1]
        VV.append(v); FF.append(f+o); TG+=[i]*len(f); o+=n; bpy.data.objects.remove(ob)
    V=np.concatenate(VV); F=np.concatenate(FF); TG=np.array(TG); N=np.concatenate([nrms(v,f-f.min()) for v,f in zip(VV,FF)]) if 0 else nrms(V,F); print(key,'tris',len(F),flush=True)
    surf=[];blob=[]; sh=np.array([p.sheet for p in P.p])[TG]; Vp,Np=V,N
    if POSE: hv=np.zeros(len(V)); hv[np.unique(F[sh==1])]=1; Vp=POSE(P,V,hv); Np=nrms(Vp,F)
    for s in (0,1):
        sel=sh==s; vi,uv,f=unwrap(V,F[sel]); tg=TG[sel]
        for T_,which in ((TEX,'color'),(INKS,'ink')):
            pid=-np.ones((T_,T_),np.int32); bc=np.zeros((T_,T_,3),np.float32); raster(uv.astype(float),f,T_,pid,bc); yy,xx=np.where(pid>=0); t=f[pid[yy,xx]]; w=bc[yy,xx][...,None]; pos=(V[vi][t]*w).sum(1); nn=nrm((N[vi][t]*w).sum(1)); g=tg[pid[yy,xx]]
            col,ink,ink2=draw(P,pos,nn,g); from scipy.ndimage import distance_transform_edt; from PIL import Image; ind=distance_transform_edt(pid<0,return_distances=False,return_indices=True)
            def put(a,name,mode): im=np.zeros((T_,T_,a.shape[1]),np.float32); im[yy,xx]=a; im=im[ind[0],ind[1]]; Image.fromarray((np.clip(im,0,1)*255).astype('uint8'),mode).save(f'{OUT}/pet_{s}_{name}.png')
            if which=='color': put(srgb(col),'color','RGB')
            else: put(ink,'ink','RGBA'); put(ink2,'ink2','RGBA')
        n=len(vi); surf.append(dict(name=['body','head'][s],nv=n,nf=len(f))); W=np.zeros((n,4)); W[:,0]=1
        blob+=[(Vp[vi]*SCALE).astype('<f4'),Np[vi].astype('<f4'),np.c_[np.tile([0,0,-1.],(n,1)),np.ones(n)].astype('<f4'),uv.astype('<f4'),np.c_[np.zeros((n,3)),np.ones(n)].astype('<f4'),np.zeros((n,4),'<i4'),W.astype('<f4'),f.astype('<i4')]
    with open(f'{OUT}/pet.bin','wb') as fh: [fh.write(np.ascontiguousarray(a).tobytes()) for a in blob]
    json.dump(dict(bones=[dict(name='root',parent=-1,pos=[0,0,0])],surfaces=surf,legs=[],feet={}),open(f'{OUT}/pet.json','w')); json.dump(dict(iris='ffffff',pw=.5,ph=.8,moth=False),open(f'{OUT}/look.json','w'))
def nrms(V,F): a,b,c=V[F[:,0]],V[F[:,1]],V[F[:,2]]; fn=np.cross(b-a,c-a); N=np.zeros_like(V); [np.add.at(N,F[:,k],fn) for k in range(3)]; return nrm(N)
def srgb(c): c=np.clip(c,0,1); return np.where(c<=.0031308,c*12.92,1.055*c**(1/2.4)-.055)
from numba import njit
@njit(cache=True)
def raster(uv,F,n,pid,bc):
    for t in range(F.shape[0]):
        x0,y0=uv[F[t,0]]*n; x1,y1=uv[F[t,1]]*n; x2,y2=uv[F[t,2]]*n; D=(y1-y2)*(x0-x2)+(x2-x1)*(y0-y2)
        if abs(D)<1e-9: continue
        for y in range(max(0,int(min(y0,y1,y2))-1),min(n,int(max(y0,y1,y2))+2)):
            for x in range(max(0,int(min(x0,x1,x2))-1),min(n,int(max(x0,x1,x2))+2)):
                a=((y1-y2)*(x+.5-x2)+(x2-x1)*(y+.5-y2))/D; b=((y2-y0)*(x+.5-x2)+(x0-x2)*(y+.5-y2))/D; c=1-a-b
                if a>=-.04 and b>=-.04 and c>=-.04 and (pid[y,x]<0 or min(a,b,c)>=0): pid[y,x]=t; bc[y,x,0]=a; bc[y,x,1]=b; bc[y,x,2]=c
def unwrap(V,Fs):
    used,inv=np.unique(Fs,return_inverse=True); f=inv.reshape(-1,3); mm=bpy.data.meshes.new('u'); mm.from_pydata(V[used],[],f); o=bpy.data.objects.new('u',mm); bpy.context.scene.collection.objects.link(o); [x.select_set(False) for x in bpy.context.scene.objects]; o.select_set(True); bpy.context.view_layer.objects.active=o
    bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.uv.smart_project(angle_limit=1.25,island_margin=.003,scale_to_bounds=False); bpy.ops.object.mode_set(mode='OBJECT')
    uv=np.empty(len(mm.loops)*2,np.float32); mm.uv_layers.active.data.foreach_get('uv',uv); lv=np.empty(len(mm.loops),np.int32); mm.loops.foreach_get('vertex_index',lv); uv=uv.reshape(-1,2); _,first,ix=np.unique(np.c_[lv,np.round(uv*1e5)],axis=0,return_index=True,return_inverse=True); bpy.data.objects.remove(o); return used[lv[first]],uv[first],ix.ravel().reshape(-1,3)
from numba import prange; import sdf
@njit(parallel=True,fastmath=True,cache=True)
def many(V,P,B,N,W,H,off,cup,tk,bb,EC,ER,EM,Ek,Eop):
    o=np.empty(V.shape[0])
    for i in prange(V.shape[0]): o[i]=sdf.field(V[i,0],V[i,1],V[i,2],P,B,N,W,H,off,cup,tk,bb,EC,ER,EM,Ek,Eop,True)
    return o
def dist(b,V): return many(V.astype(float),*b.pack())
def draw(P,pos,nn,g):
    n=len(pos); col=np.zeros((n,3)); line=np.zeros(n); pen=np.zeros(n); shd=np.zeros(n); hil=np.zeros(n); n1=vn(pos,7.,3); n2=vn(pos,31.,4); comb=np.abs(np.mod(pos[:,2]/.012+.4*vn(pos,14.,5),1)-.5)*2
    for i,p in enumerate(P.p):
        m=g==i
        if not m.any(): continue
        q=pos[m]; N=nn[m]; b=p.b; mat=p.mat; k=p.k; c=np.tile(lin(p.col),(m.sum(),1)); L=np.zeros(m.sum()); E=np.zeros(m.sum()); S=np.zeros(m.sum()); G=np.zeros(m.sum()); a1,a2=n1[m],n2[m]
        pr=k.get('fine',.010); cre=np.clip(1-dist(b,q+N*pr)/pr,0,1); E=np.maximum(E,ss(.42,.72,cre)*.95)
        T_=[t for t in b.tubes if t['name']!='none']; D,T,A=b.attrs(q); D=D[:,:len(b.tubes)]; j=D.argmin(1); I=np.arange(len(q)); tt=T[I,j]; aa=A[I,j]; Ln=np.array([t['L'] for t in b.tubes])[j]; near=D[I,j]<.012
        # where one thing lies on another: an ink line at the edge, and shade under it
        dm=np.full(len(q),.3)
        for u,o in enumerate(P.p):
            if u!=i and not (o.k.get('quiet') or k.get('quiet') or {o.name,p.name}=={'head','chest'}): dm=np.minimum(dm,dist(o.b,q))
        sm_=k.get('seam',1.); E=np.maximum(E,ss(.0060*sm_,.0022*sm_,np.abs(dm))); S=np.maximum(S,ss(.034*sm_,.004,dm)*.85)
        if mat in('cloth','denim','check','weave','knit','felt','stripe','wrap'):
            for u,t in enumerate(b.tubes):
                for (t0,a0) in t['meta'].get('folds',[]):
                    w=j==u
                    if not w.any(): continue
                    for s_ in range(1,2) if SCALE!=1. else range(4):
                        da=np.angle(np.exp(1j*(A[w,u]-a0-(s_-1.5)*.35))); d=(T[w,u]-t0-.055*(s_-1.5)-.05*np.cos(da*1.3)*(1 if s_%2 else -1))*t['L']; tp=ss(1.35,.45,np.abs(da)); L[w]=np.maximum(L[w],rb(d,.0026*tp)*tp*near[w])
        if mat in('cloth','denim','check','weave','felt','leather') and not k.get('inkfold'):              # creases that wander down the cloth like a brush
            sc=np.array([22.,22.,6.5]) if k.get('hem') is None and p.name not in('cloak','coat') else np.array([15.,15.,2.4]); v=vn(q*sc,1.,11+i); v2=vn(q*sc*.7,1.,31+i); tp=ss(.0,.42,v2)*(.55 if mat=='leather' else 1.); L=np.maximum(L,ss(.080*tp+.012,.02*tp,np.abs(v))*tp*.92); S=np.maximum(S,ss(.0,-.35,v)*ss(.0,.42,v2)*.45); G=np.maximum(G,ss(.30,.42,v)*ss(.62,.48,v)*ss(.05,.45,v2)*.7)
        if mat in('cloth','denim','leather'):                                      # hem and stitches: a line a finger's width in from every open edge
            for u,t in enumerate(b.tubes):
                if t['name'] in('leg','sleeve','shaft','trunk','t','back','tail','flap','c','b') and u<len(b.tubes):
                    w=(j==u)&near; e=(1-T[w,u])*t['L']; st=(np.mod(A[w,u]*np.interp(T[w,u],np.linspace(0,1,len(t['w'])),t['w'])/.011,1)<.62); E[w]=np.maximum(E[w],rb(e-.016,.0011)*st*.9)
        if mat=='denim': sm=ss(.10,.02,np.abs(np.abs(aa)-1.57)*.06/.05)*near; E=np.maximum(E,rb((np.abs(aa)-1.57)*.07,.0011)*near*(np.mod(q[:,2]/.011,1)<.62)); c*=(1+.10*np.sign(np.sin((q[:,2]+q[:,1]*.7)/.004*3.14)))[:,None]
        if mat=='check': w1=(np.mod(q[:,2]/.052,1)<.34); w2=(np.mod((np.abs(q[:,1])+.35*q[:,0]+.004)/.052,1)<.34); kc=lin(k['check']); f_=(.45*w1+.45*w2)[:,None]; c=c*(1-f_)+kc*f_
        if mat=='stripe': f_=(np.mod(q[:,2]/.036,1)<.5)[:,None]*.9; c=c*(1-f_)+lin(k['band'])*f_
        if mat=='weave':                                                          # a woven poncho: bands and steps along the hem, tassels cut by ink
            z=q[:,2]-k['hem']-k.get('vee',0.)*np.abs(q[:,1]); b1,b2=map(lin,k['bands']); ang=np.arctan2(q[:,1],q[:,0])/(2*np.pi)*44
            for z0,z1,cc in ((.040,.058,b1),(.066,.074,b2),(.150,.158,b1),(.222,.236,b2),(.244,.250,b1)): f_=((z>z0)&(z<z1))[:,None]; c=c*(1-f_)+cc*f_; E=np.maximum(E,np.maximum(rb(z-z0,.0010),rb(z-z1,.0010))*.8)
            zz=np.abs(np.mod(ang,1)-.5)*2; f_=(np.abs(z-.112-.020*(zz-.5)*2*.9)<.0085)[:,None]; c=c*(1-f_)+b1*f_; E=np.maximum(E,rb(np.abs(z-.112-.018*(zz-.5)*2)-.0085,.0010)*.8); E=np.maximum(E,(z<.034)*rb((np.mod(ang*2.2,1)-.5)*.016,.0013)*.95)
        if mat in('knit','rib'):
            r=.014 if mat=='knit' else .018; an=np.arctan2(q[:,1],q[:,0]-(-.01))*.15/r if p.sheet or p.name!='scarf' else (aa*.04/r if False else q[:,1]/r); u=np.mod(an,1)-.5; w=np.mod(q[:,2]/r*.9+np.abs(u)*1.1,1)
            if p.name=='scarf': u=np.mod(tt*Ln/r,1)-.5; w=np.mod(aa*.036/r+np.abs(u)*1.1,1)
            L=np.maximum(L,(rb((w-.5)*r,.0014) if mat=='knit' else 0*w)*.62); E=np.maximum(E,rb((np.abs(u)-.5)*r,.0010 if mat=='knit' else .0020)*(.55 if mat=='knit' else .9)); G=np.maximum(G,ss(.22,.08,np.abs(u))*.5); S=np.maximum(S,ss(.30,.5,np.abs(u))*.5)
        if mat=='wrap': w=np.mod(q[:,2]/.030+aa*.16,1); E=np.maximum(E,rb((w-.5)*.030,.0013)); S=np.maximum(S,ss(.5,.62,w)*ss(.95,.7,w)*.6)
        if mat in('hair','curl'):
            if mat=='hair':
                back=nrm(q-H(.09,0,.13)); an=np.arctan2(q[:,1],-(q[:,0]-HC[0]-.10))*.12; sel=np.array([t['meta'].get('strand',0) for t in b.tubes])[j]*(D[I,j]<.006); u=np.where(sel>0,aa*np.array([t['w'].mean() for t in b.tubes])[j],an); w=np.mod(u/.0135+.55*vn(q*np.array([1,1,.5]),24.,9),1)-.5; tp=ss(-.35,.25,vn(q*np.array([1,1,.35]),16.,14)+.5*a2); L=np.maximum(L,rb(w*.0135,.0020*tp)*tp); G=np.maximum(G,ss(.20,.05,np.abs(w-.22))*ss(.1,.5,vn(q*np.array([1,1,3.]),7.,21))*.9); S=np.maximum(S,ss(.55,.95,cre)*.7)
            else:
                e=np.array([z['c'] for z in b.ells if z['op']>0][2:]); d,ix=cKDTree(e).query(q); v=q-e[ix]; an=np.arctan2(v[:,2],v[:,1]*np.sign(e[ix][:,1]+1e-4)+v[:,0]*.6); r_=np.linalg.norm(v-(v*N).sum(1)[:,None]*N,axis=1); w=np.mod(r_/.0125-an/(2*np.pi),1)-.5; L=np.maximum(L,rb(w*.0125,.0019)*ss(.036,.028,r_)*.95); G=np.maximum(G,ss(.16,.05,np.abs(w-.30))*ss(.0,.5,N[:,2])*ss(.034,.024,r_)*.95)
        if mat=='leather': G=np.maximum(G,ss(.25,.05,np.abs(aa-.9))*near*ss(-.1,.3,a1)*.8); 
        if mat=='felt': L*=.8
        if k.get('lining'): f_=((N*nrm(q*np.array([1,1,0])-np.array([-.02,0,0]))).sum(1)<-.15)[:,None]; c=np.where(f_,lin(k['lining']),c)
        if mat=='eye': c,E,L,S,G=eyes(k,q,N,c,E,L,S,G)
        if mat=='skin':
            if p.name=='hands':
                f=np.array([t['name']=='f' for t in b.tubes])[j]; tipm=f&(tt>.80)&(N@V3(0,1,0)*np.sign(q[:,1])>.35); E=np.maximum(E,rb(tt-.80,.03)*tipm*0); c=np.where(tipm[:,None],c*1.25+.04,c); kn=f&near&(N@V3(0,1,0)*np.sign(q[:,1])>.2); L=np.maximum(L,rb((tt-.42)*.05,.0011)*kn*.6)
            c*=(1+.05*a1)[:,None]
            if p.name=='head': c,E,L,S,G=face(k['face'],q-HC,N,c,E,L,S,G,lin(p.col),P)
        col[m]=c; line[m]=L; pen[m]=E; shd[m]=S; hil[m]=G
    o=np.ones(n); return np.clip(col,.002,1),np.c_[line,o,o*.5,o],np.c_[pen,comb,np.clip(shd,0,1),np.clip(hil,0,1)]
def face(f,h,N,c,E,L,S,G,skin,P):
    """drawn, not sculpted: lids as heavy strokes, an iris with short strokes, a mouth line and dots on the cheeks"""
    y,z=h[:,1],h[:,2]; fr=(h[:,0]>.055)&(N[:,0]>.05); ay=np.abs(y); sg=np.sign(y+1e-9); mix=lambda c,h_,k: c*(1-k[:,None])+(lin(h_) if isinstance(h_,str) else h_)*k[:,None]
    ey,ez,ew,eh=.052,.004,.0305,.0255*f.get('open',1.); u=(ay-ey)/ew; v=(z-ez-.0025*u)/eh; top=np.sqrt(np.clip(1-np.abs(u)**2.2,0,1))*1.; bot=-.86*np.sqrt(np.clip(1-np.abs(u)**2.6,0,1)); ins=(np.abs(u)<1)&(v<top)&(v>bot)&fr
    c=mix(c,'f2e6cf',ins*1.); gx=-.10; ir=np.hypot((ay-ey-ew*gx)/.0175,(z-ez-.0010)/.0205); k=(ir<1)&ins; ic=lin(f['iris']); c=mix(c,ic*1.6+.02,k*1.); a=np.arctan2(z-ez,ay-ey); st=np.abs(np.mod(a*3.2,1)-.5)*2; c=mix(c,ic*.45,(k&(ir>.62+.18*st))*1.); c=mix(c,ic*.6,(k&(z-ez>.004))*.7); c=mix(c,'0e0a0c',(ir<.48)&k)
    E=np.where(ins,0,E); L=np.where(ins,0,L); E=np.maximum(E,rb((ir-1)*.018,.0012)*ins*.95); E=np.maximum(E,(ir<.48)*ins*1.)
    hl=np.hypot(ay-ey+.0005+sg*(-.0060),z-ez-.0085)<.0042; c=mix(c,'fff6e4',(hl&ins)*1.); E=np.where(hl&ins,0,E); G=np.where(hl&ins,.8,G)
    tk=f.get('lash',1.); dt=(v-top)*eh; E=np.maximum(E,(np.abs(u)<1.06)*fr*ss(.0052*tk*(.55+.45*np.clip(u+.4,0,1))+.0008,.0030*tk*(.55+.45*np.clip(u+.4,0,1)),np.abs(dt-.0010))); E=np.maximum(E,(np.abs(u)<.80)*(u>-.35)*fr*rb((v-bot)*eh,.0012)*.9); wing=rb((z-ez-.004)-.55*(ay-ey-ew),.0020)*(ay>ey+ew*.90)*(ay<ey+ew*1.24)*fr; E=np.maximum(E,wing*(tk>1)); L=np.maximum(L,rb(dt-.0125,.0011)*(np.abs(u)<.8)*fr*.9); S=np.where(ins&(dt>-.0085),.85,S)
    bz=ez+.0445+.0050*(1-((ay-ey)/.036)**2)-.10*(ay-ey)*0; bt=f.get('browt',1.); bw=.0052*bt*ss(.040,.018,np.abs(ay-ey-.004))*(1.15-.5*np.clip((ay-ey)/.036,-.3,1)); br=ss(bw+.001,bw-.0008,np.abs(z-bz))*(np.abs(ay-ey-.004)<.040)*fr; c=mix(c,f['brow'],br); E=np.maximum(E,br*ss(.35,.55,np.abs(np.mod((ay*1.0+z*1.4)/.0070,1)-.5)*2)*.8)
    nzl=rb((ay-.0135),.0012)*(z<-.032)*(z>-.050)*fr*(h[:,0]>.13); E=np.maximum(E,rb(np.hypot((ay-.0110)/1.25,(z+.0535))-.0040,.0014)*fr*(z<-.0525)); L=np.maximum(L,rb(y-.0110-.10*(z+.03),.0016)*(z<.006)*(z>-.030)*fr*.0)
    mz=-.0840+f['smile']*.0105*(ay/.034)**2; mw=.032; E=np.maximum(E,rb(z-mz,.0017*ss(1.12,.55,ay/mw)+.0004)*(ay<mw*1.05)*fr); E=np.maximum(E,rb(np.hypot(ay-mw*1.02,z-mz-.001)-.0,.0022)*fr); lp=(ss(1.,.7,ay/(mw*.82))*((z-mz<0)&(z-mz>-.0088*np.sqrt(np.clip(1-(ay/(mw*.80))**2,0,1))))+((z-mz>0)&(z-mz<.0062*np.sqrt(np.clip(1-(ay/(mw*.80))**2,0,1)))))*fr; c=mix(c,f['mouth'],np.clip(lp,0,1)*.62); L=np.maximum(L,rb(z-mz+.0145,.0014)*(ay<.011)*fr*.85)
    ck=np.hypot((ay-.074)/.026,(z+.044)/.018); c=mix(c,skin*np.array([1.35,.78,.72]),ss(1.,.3,ck)*fr*.42*f.get('cheek',1.)); 
    if f.get('freckle'): d=vn(h*np.array([0,1,1])+7,150.,8); c=mix(c,skin*np.array([.62,.42,.34]),ss(.42,.52,d)*ss(1.7,1.,np.hypot(ay/.085,(z+.034)/.024))*fr*.85)
    return c,E,L,S,G
if __name__=='__main__':
    import os; k,o=sys.argv[1:3]; os.makedirs(o,exist_ok=True); build(k,o)
