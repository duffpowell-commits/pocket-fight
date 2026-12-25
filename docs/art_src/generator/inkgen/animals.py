"""Trait tables + the blend rules. Lengths: 1.0 = about a big dog's shoulder height."""
import numpy as np
# FRAME = skeleton and mass. HEAD = skull. COAT = what grows on the skin. All plain numbers, so they can mix.
A={}
A['cat']=dict(
 frame=dict(bl=.74,lg=.50,lh=.54,ch=.185,cw=.135,wh=.15,ww=.12,rh=.185,rw=.135,arch=.035,nl=.20,nt=.115,na=40,tl=.98,tb=.055,tm=.045,tt=.036,ta=-25,tc=135,sway=0.,ungul=0.,legt=1.0,paw=1.05,hs=.175),
 head=dict(sl=1.0,sw=.98,sh=.90,ml=.33,mwb=.50,mwt=.36,mhb=.38,mht=.25,mdrop=.20,cheek=.55,brow=.30,er=.235,eaz=25,eel=13,eo=.86,etilt=11,pw=.36,ph=.80,earl=.82,earw=.56,earp=.55,eara=27,nose=.145,whisk=1.),
 coat=dict(fur=.045,ruff=.25,crest=.0,crestend=.0,tuft=.15,scale=0.,feather=0.,gloss=.25),
 pat=dict(stripe=.35,freq=15.,diamond=0.,spot=0.,edge=.35,dorsal=.3),
 pal=dict(base='c98a4b',belly='f3e3c8',mark='6e3d1f',accent='f3e3c8',eye='93ab3a'))
A['zebra']=dict(
 frame=dict(bl=.95,lg=.84,lh=.88,ch=.245,cw=.175,wh=.215,ww=.19,rh=.245,rw=.20,arch=-.01,nl=.50,nt=.165,na=46,tl=.62,tb=.045,tm=.03,tt=.022,ta=-62,tc=0,sway=0.,ungul=1.,legt=.86,paw=1.,hs=.185),
 head=dict(sl=1.0,sw=.72,sh=.92,ml=1.45,mwb=.50,mwt=.36,mhb=.55,mht=.33,mdrop=.38,cheek=.30,brow=.15,er=.21,eaz=66,eel=14,eo=.72,etilt=4,pw=.95,ph=.5,earl=.95,earw=.32,earp=.55,eara=18,nose=.20,whisk=0.),
 coat=dict(fur=.016,ruff=0.,crest=.17,crestend=.14,tuft=1.,scale=0.,feather=0.,gloss=.35),
 pat=dict(stripe=1.,freq=11.5,diamond=0.,spot=0.,edge=.9,dorsal=.5),
 pal=dict(base='f0ebdf',belly='f7f3ea',mark='1d1a1c',accent='2a2526',eye='4a2c18'))
A['snake']=dict(
 frame=dict(bl=1.35,lg=0.,lh=0.,ch=.105,cw=.125,wh=.12,ww=.14,rh=.10,rw=.11,arch=0.,nl=.72,nt=.075,na=62,tl=1.7,tb=.105,tm=.07,tt=.012,ta=0,tc=0,sway=.20,ungul=0.,legt=.7,paw=.8,hs=.15),
 head=dict(sl=1.15,sw=.86,sh=.60,ml=.62,mwb=.72,mwt=.42,mhb=.34,mht=.20,mdrop=.10,cheek=.55,brow=.25,er=.23,eaz=58,eel=20,eo=.80,etilt=16,pw=.16,ph=.95,earl=0.,earw=.2,earp=.9,eara=40,nose=.05,whisk=0.),
 coat=dict(fur=0.,ruff=0.,crest=0.,crestend=1.,tuft=0.,scale=1.,feather=0.,gloss=.85),
 pat=dict(stripe=0.,freq=9.,diamond=1.,spot=0.,edge=.9,dorsal=.6),
 pal=dict(base='6f9a4a',belly='e6dd9a',mark='23382a',accent='e8b83a',eye='f0b429'))

def _w(names,leader,share):
    r={n:(1-share)/max(1,len(names)-1) for n in names}; r[leader]=share if len(names)>1 else 1.; return r
def _mix(sect,w): 
    keys=A[next(iter(w))][sect].keys()
    return {k:sum(w[n]*A[n][sect][k] for n in w) for k in keys}

# ---------------------------------------------------------------- what each animal says loudest.
# These traits keep their strength in any blend, whoever leads. Everything else gives way to the lead.
VOICE=dict(
 cat=['er','eaz','pw','ph','eo','etilt','earw','earp','whisk','ta','tc','ruff'],
 snake=['nl','tl','sway','diamond','gloss','tb'],
 zebra=['stripe','crest','ungul','dorsal'])
def lab(h):
    c=np.array([int(h[i:i+2],16) for i in (0,2,4)])/255.; c=np.where(c<=.04045,c/12.92,((c+.055)/1.055)**2.4)
    l=np.cbrt(np.array([[.4122214708,.5363325363,.0514459929],[.2119034982,.6806995451,.1073969566],[.0883024619,.2817188376,.6299787005]])@c)
    return np.array([[.2104542553,.7936177850,-.0040720468],[1.9779984951,-2.4285922050,.4505937099],[.0259040371,.0782717662,-.8086757660]])@l*np.array([1,1,-1]) if 0 else np.array([[.2104542553,.7936177850,-.0040720468],[1.9779984951,-2.4285922050,.4505937099],[.0259040371,.7827717662,-.8086757660]])@l
def unlab(L):
    l=(np.array([[1,.3963377774,.2158037573],[1,-.1055613458,-.0638541728],[1,-.0894841775,-1.2914855480]])@L)**3
    c=np.array([[4.0767416621,-3.3077115913,.2309699292],[-1.2684380046,2.6097574011,-.3413193965],[-.0041960863,-.7034186147,1.7076147010]])@l
    c=np.clip(c,0,1); c=np.where(c<=.0031308,c*12.92,1.055*c**(1/2.4)-.055); return ''.join('%02x'%int(round(v*255)) for v in c)
def cmix(a,b,t): return unlab(lab(a)*(1-t)+lab(b)*t)

def blend(names,lead,face=None,share=.70,loud=.60,eyes=None,skin=None,ears=None,tail=None,over={}):
    """lead = whose body it is. face = whose head shape. Returns one creature's numbers."""
    face=face or lead; ears=ears or face; eyes=eyes or face; tail=tail or lead; g={}
    for sect,boss in (('frame',lead),('head',face),('coat',lead),('pat',lead)):
        keys=[]; [keys.append(k) for n in names for k in A[n].get(sect,{}) if k not in keys]; d={}
        for k in keys:
            have=[n for n in names if k in A[n].get(sect,{})]
            b=boss if boss in have else have[0]; w={n:(share if n==b else (1-share)/max(1,len(have)-1)) for n in have}
            say=[n for n in have if k in VOICE.get(n,[]) ]
            own={'earl':ears,'earw':ears,'earp':ears,'eara':ears,'pw':eyes,'ph':eyes,'er':eyes,'ta':tail,'tc':tail,'tt':tail}
            if k in own and own[k] in have: say=[own[k]]
            elif sect=='head': say=[n for n in say if n==face]
            if say:
                q=max(.85 if k in own else loud,sum(w[n] for n in say)); r=sum(w[n] for n in have if n not in say)
                for n in have: w[n]=q/len(say) if n in say else w[n]/max(r,1e-9)*(1-q)
            t=sum(w.values()); g.setdefault('_w',{})[sect+'.'+k]={n:w[n]/t for n in have}; d[k]=sum(w[n]/t*A[n][sect][k] for n in have)
        g[sect]=d
    pn=[n for n in names if A[n]['pal'].get('pattern_giver')]; pg=(pn or [n for n in names if n!=lead] or [lead])[0]
    sk=skin or lead; ot=[n for n in names if n!=sk]
    P=lambda n,k:A[n]['pal'][k]
    base=P(sk,'base')
    for n in ot: base=cmix(base,P(n,'base'),.20)
    g['pal']=dict(base=base,belly=cmix(P(sk,'belly'),P(ot[0],'belly') if ot else P(sk,'belly'),.4),mark=cmix(P(pg,'mark'),P(ot[-1] if ot else sk,'mark'),.45),accent=P(eyes or sk,'accent'),eye=P(eyes or ([n for n in names if n!=lead] or [lead])[0],'eye'))
    g['extra']={}
    for sect,d in over.items(): g.setdefault(sect,{}).update(d)
    return g
A['zebra']['pal']['pattern_giver']=1

# ---------------------------------------------------------------- more animals. Only what they have to say.
A['deer']=dict(
 frame=dict(bl=.80,lg=.80,lh=.84,ch=.20,cw=.145,wh=.165,ww=.14,rh=.205,rw=.155,arch=.015,nl=.50,nt=.105,na=56,tl=.22,tb=.05,tm=.05,tt=.02,ta=20,tc=0,sway=0.,ungul=1.,legt=.80,paw=.85,hs=.155),
 head=dict(sl=1.0,sw=.78,sh=.88,ml=1.0,mwb=.46,mwt=.27,mhb=.46,mht=.25,mdrop=.28,cheek=.25,brow=.2,er=.26,eaz=60,eel=12,eo=.74,etilt=6,pw=.95,ph=.6,earl=1.15,earw=.42,earp=.6,eara=62,nose=.17,whisk=0.),
 coat=dict(fur=.022,ruff=.25,crest=0.,crestend=.2,tuft=.3,scale=0.,feather=0.,gloss=.2),
 pat=dict(stripe=0.,freq=12.,diamond=0.,spot=.75,edge=.7,dorsal=.35),
 pal=dict(base='a9683a',belly='f1e2c6',mark='f3e6cd',accent='f1e2c6',eye='3a2413'))
A['owl']=dict(
 head=dict(sl=.92,sw=1.12,sh=1.0,ml=.12,mwb=.34,mwt=.17,mhb=.34,mht=.20,mdrop=.22,cheek=.6,brow=.55,er=.36,eaz=23,eel=6,eo=.82,etilt=14,pw=.62,ph=.62,earl=.7,earw=.26,earp=.95,eara=38,nose=.0,whisk=0.),
 coat=dict(ruff=.6,feather=1.),
 pat=dict(spot=.5,edge=.8),
 pal=dict(base='8d6f4e',belly='efe4cf',mark='3b2a1c',accent='e9b44a',eye='f2a81d'))
A['croc']=dict(
 frame=dict(bl=1.15,lg=.30,lh=.32,ch=.15,cw=.19,wh=.15,ww=.20,rh=.14,rw=.17,tl=1.35,tb=.125,tm=.09,tt=.015,ta=-20,tc=10,legt=1.2),
 coat=dict(fur=0.,scale=1.,gloss=.6),
 pat=dict(stripe=.35,freq=8.,edge=.5,dorsal=.8),
 pal=dict(base='5e6b3a',belly='d9d2a0',mark='2b3320',accent='c9b45a',eye='d9b22e'))
A['wolf']=dict(
 frame=dict(bl=.82,lg=.66,lh=.69,ch=.225,cw=.15,wh=.165,ww=.125,rh=.20,rw=.145,arch=.0,nl=.30,nt=.145,na=30,tl=.72,tb=.06,tm=.06,tt=.03,ta=-35,tc=30,sway=0.,ungul=0.,legt=.98,paw=1.2,hs=.18),
 head=dict(sl=1.0,sw=.92,sh=.84,ml=.98,mwb=.50,mwt=.30,mhb=.42,mht=.27,mdrop=.16,cheek=.5,brow=.45,er=.21,eaz=36,eel=13,eo=.66,etilt=20,pw=.6,ph=.6,earl=.80,earw=.44,earp=.75,eara=16,nose=.20,whisk=.3),
 coat=dict(fur=.055,ruff=.8,crest=.05,crestend=.25,tuft=.8,scale=0.,feather=0.,gloss=.2),
 pat=dict(stripe=0.,freq=10.,diamond=0.,spot=0.,edge=.2,dorsal=.65),
 pal=dict(base='8a8f98',belly='eef0ee',mark='2d333d',accent='eef0ee',eye='f0b63a'))
A['rabbit']=dict(
 frame=dict(bl=.55,lh=.70,rh=.235,rw=.17,arch=.07,tl=.12),
 head=dict(sw=.88,ml=.34,er=.27,eaz=62,earl=2.1,earw=.40,earp=.35,eara=14,nose=.10,cheek=.7),
 coat=dict(fur=.045,ruff=.2),
 pal=dict(base='b79c80',belly='f7f0e6',mark='6c5642',accent='f0c7bd',eye='4a2a1c'))
A['shark']=dict(
 frame=dict(tl=.95,tb=.10,tm=.05,tt=.03,sway=.05),
 head=dict(er=.17,eaz=62,ml=1.0,mwt=.34,brow=.15,pw=.75,ph=.9),
 coat=dict(fur=0.,scale=1.,gloss=.8),
 pat=dict(stripe=0.,dorsal=.95),
 pal=dict(base='6f8596',belly='f2f5f4',mark='3a4c5e',accent='f2f5f4',eye='15181c'))
A['horse']={k:dict(v) for k,v in A['zebra'].items()}; A['horse']['pat'].update(stripe=0.,dorsal=.2); A['horse']['pal']=dict(base='8a5530',belly='c79a6b',mark='2a1a12',accent='2a1a12',eye='3a2413')
A['ant']=dict(
 frame=dict(wh=.045,ww=.045,cw=.13,ch=.15,rh=.27,rw=.24,legt=.42,nt=.05),
 head=dict(sw=1.05,sh=1.0,ml=.25,er=.26,eaz=66,eo=.95,earl=0.,pw=1.6,ph=1.6),
 coat=dict(fur=0.,crest=0.,tuft=0.,gloss=1.,scale=0.),
 pat=dict(dorsal=.0),
 pal=dict(base='2a1410',belly='4a2016',mark='120a08',accent='7a2e1a',eye='0c0a0a'))
VOICE.update(deer=['ungul','spot','earl','eara'],owl=['er','eo','pw','ph','ruff'],croc=['tl','tb','tm','scale','dorsal'],wolf=['ruff','ml','etilt'],rabbit=['earl','earw','rh','rw','lh','arch'],shark=['tb','tt','dorsal','gloss'],ant=['wh','ww','legt','gloss','nt','eaz','earl'],horse=['ungul'])

A['fox']=dict(
 frame=dict(bl=.72,lg=.56,lh=.60,ch=.170,cw=.120,wh=.130,ww=.105,rh=.165,rw=.120,arch=.015,nl=.24,nt=.115,na=38,tl=.95,tb=.055,tm=.080,tt=.040,ta=-26,tc=34,sway=0.,ungul=0.,legt=.80,paw=.95,hs=.168),
 head=dict(sl=1.0,sw=.98,sh=.80,ml=.86,mwb=.50,mwt=.215,mhb=.38,mht=.20,mdrop=.15,cheek=.62,brow=.30,er=.20,eaz=33,eel=13,eo=.68,etilt=17,pw=.30,ph=.80,earl=1.22,earw=.62,earp=.60,eara=21,nose=.135,whisk=.8),
 coat=dict(fur=.045,ruff=.75,crest=.03,crestend=.9,tuft=1.,scale=0.,feather=0.,gloss=.2),
 pat=dict(stripe=0.,freq=10.,diamond=0.,spot=0.,edge=.3,dorsal=.25),
 pal=dict(base='c4622c',belly='f3e9da',mark='2b1b14',accent='f3e9da',eye='c98a2a'))
A['owl']['pat'].update(stripe=.6,freq=10.5)
VOICE.update(fox=['earl','earw','earp','eara','ml','mwt','tuft','ta','tc','ruff'])
VOICE['snake']=['nl','sway','gloss']
