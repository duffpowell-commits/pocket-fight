"""python3 mix.py NAME BODY WING MODE: one pet's body with another's moth wings, coloured by the rule in cohere.py. BODY and WING are bake folders (rev_8 ...)"""
import sys,shutil,os,numpy as np; import cohere as C
from PIL import Image
W='/home/user/wm/'
def mk(name,body,wing,mode):
    d=W+'rev_'+name; os.makedirs(d,exist_ok=True)
    for f in ('pet.bin','pet.json','look.json','pet_0_ink.png','pet_0_ink2.png','pet_1_ink.png','pet_1_ink2.png','pet_0_coat.png','pet_1_coat.png'): shutil.copy(f'{W}rev_{body}/{f}',d)
    for f in ('wings.bin','wings.json','wings_ink.png','wings_color.png'): shutil.copy(f'{W}rev_{wing}/{f}',d)
    R=C.cohere(f'{W}rev_{body}',d,mode)
    if mode!='now': C.wings(R,f'{W}rev_{wing}',d)
if __name__=='__main__': mk(*sys.argv[1:5])
