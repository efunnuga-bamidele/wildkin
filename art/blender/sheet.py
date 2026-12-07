import bpy, sys, numpy as np, os
argv=sys.argv[sys.argv.index('--')+1:]
out, k, files = argv[0], int(argv[1]), argv[2:]
ims=[]
for f in files:
    im=bpy.data.images.load(f); w,h=im.size
    a=np.array(im.pixels[:],np.float32).reshape(h,w,4)[::-1]
    ims.append(np.repeat(np.repeat(a,k,0),k,1))
H=max(i.shape[0] for i in ims)+20; W=sum(i.shape[1]+20 for i in ims)+20
can=np.zeros((H,W,4),np.float32); can[...,:3]=(0.55,0.75,0.5); can[...,3]=1
x=20
for i in ims:
    h,w=i.shape[:2]; y=H-10-h
    al=i[...,3:4]; can[y:y+h,x:x+w,:3]=i[...,:3]*al+can[y:y+h,x:x+w,:3]*(1-al); x+=w+20
img=bpy.data.images.new('s',W,H,alpha=True); img.pixels=can[::-1].ravel().tolist(); img.filepath_raw=out; img.file_format='PNG'; img.save()
