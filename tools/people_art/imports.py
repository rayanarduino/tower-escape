"""Run after the first `godot --import` of a new picture: small sizes for distance, and the right packing for normal maps. Then import once more."""
import glob,re
for f in glob.glob('assets/people/textures/*.import'):
    s=open(f,encoding='utf-8').read(); n='nor_gl' in f; o=s
    for k,v in (('compress/mode','2'),('compress/normal_map','1' if n else '2'),('mipmaps/generate','true'),('detect_3d/compress_to','0'),('process/fix_alpha_border','true')): s=re.sub(re.escape(k)+'=.*',k+'='+v,s)
    if s!=o: open(f,'w',encoding='utf-8',newline='\n').write(s); print('set',f)
