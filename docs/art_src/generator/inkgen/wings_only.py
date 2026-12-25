"""Re-export a pet's wings without baking the body again: python3 wings_only.py KEY OUT"""
import sys; from t4 import M; from animals import blend; from creature import Creature; import wings as W, photowing as PW
k,out=sys.argv[1:3]; names,q=M[k]; q=dict(q); sd=q.pop('seed'); [q.pop(a,None) for a in('yaw','pitch')]; g=blend(names,**q); g['extra']['furry']=False; g['extra']['tailside']=0; g['frame']['sway']=0; c=Creature(g,yaw=0,pitch=-3,step=0,seed=sd); (PW if g['extra'].get('photowing') else W).export(c,out,sd)
