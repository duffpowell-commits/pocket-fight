"""Refit the wings of a baked pet without baking it again: python3 wing_refit.py KEY OUT"""
import sys; from t4 import M; from animals import blend; from creature import Creature; import wings as WG
k,out=sys.argv[1:3]; names,q=M[k]; q=dict(q); seed=q.pop('seed'); [q.pop(z,None) for z in ('yaw','pitch')]; g=blend(names,**q); g['extra'].update(tailside=0,furry='--furry' in sys.argv); g['frame']['sway']=0
WG.export(Creature(g,yaw=0,pitch=-3,step=0,seed=seed),out,seed)
