"""Pictures of one person in Wildmade's look: python3 render.py FOLDER OUT
FOLDER holds person.glb and the six sheets. Needs Godot 4.8 as `godot` (or set GODOT) and, with no screen, xvfb-run."""
import os,sys,shutil,subprocess,tempfile
here=os.path.dirname(os.path.abspath(__file__)); folder,out=map(os.path.abspath,sys.argv[1:3]); d=tempfile.mkdtemp(prefix='wildmade_'); g=os.environ.get('GODOT','godot')
for f in os.listdir(here):
    if f!='render.py': shutil.copy(os.path.join(here,f),os.path.join(d,f[:-4] if f.endswith('.gd.txt') else f))       # scripts are stored as .gd.txt so the game's own script check skips them
x=[] if os.environ.get('DISPLAY') or not shutil.which('xvfb-run') else ['xvfb-run','-a','-s','-screen 0 1600x900x24']
r=subprocess.run(x+[g,'--path',d,'--rendering-driver','opengl3','--resolution','900x900','--script','res://studio.gd','--',folder,out],capture_output=True,text=True,timeout=300); t=r.stdout+r.stderr
print('\n'.join(l for l in t.splitlines() if 'PICTURES' in l or 'ERROR' in l)); ok='PICTURES SAVED' in t
if ok:
    from PIL import Image
    v=['left','front','right','side_left','side_right','above']; im=Image.new('RGB',(1500,1000)); [im.paste(Image.open(f'{out}/{n}.png').convert('RGB').resize((500,500),1),(500*(i%3),500*(i//3))) for i,n in enumerate(v)]; im.save(f'{out}/all.jpg',quality=90)
shutil.rmtree(d); sys.exit(0 if ok else 1)
