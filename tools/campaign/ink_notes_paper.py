import cv2, numpy as np
rng=np.random.default_rng(7)
H,W=1024,1536
ink=cv2.imread('art/campaign/warmap_skins/ink_notes_world_fit.jpg').astype(np.float32)/255
g=ink.mean(2)
# ink strength: paper of the ink picture is ~0.93
a=np.clip((0.90-g)/0.80,0,1)
# paper: cream base, blotches, edge burn, fold lines
def noise(scale,oct=4):
    n=np.zeros((H,W),np.float32)
    for o in range(oct):
        s=scale/(2**o); small=rng.random((int(H/s)+2,int(W/s)+2)).astype(np.float32)
        n+=cv2.resize(small,(W,H),interpolation=cv2.INTER_CUBIC)/(2**o)
    return n/ n.max()
base=np.array([150,205,232],np.float32)/255   # BGR cream
n1=noise(220); n2=noise(40,3)
paper=np.ones((H,W,3),np.float32)*base
stain=np.array([60,120,180],np.float32)/255   # brown tea (BGR)
s=np.clip((n1-0.55)*2.2,0,1)*0.35+ (n2-0.5)*0.06
yy,xx=np.mgrid[0:H,0:W]; ex=np.minimum(np.minimum(xx,W-1-xx),np.minimum(yy,H-1-yy)).astype(np.float32)
edge=np.clip(1-ex/90,0,1)**1.6*0.55
s=np.clip(s+edge,0,1)
paper=paper*(1-s[...,None]*0.55)+stain*(s[...,None]*0.55)*0.6+paper*0 
paper=np.clip(paper - (s[...,None]*0.12),0,1)
# fold lines (spine + middle)
for x in (768,):
    paper[:,x-2:x+2]*=0.86
paper[510:514,:]*=0.95
# ink colours: black-brown ink; coffee and drops brown
inkcol=np.array([20,26,32],np.float32)/255
coffee=np.array([45,95,150],np.float32)/255
cm=np.zeros((H,W),np.float32)
cv2.ellipse(cm,(810,895),(150,140),0,0,360,1,-1)      # coffee ring zone
for c in [(675,860),(700,885),(725,910),(1395,170),(1505,180),(1525,250)]:
    cv2.circle(cm,c,26,1,-1)
cm=cv2.GaussianBlur(cm,(31,31),0)
col=inkcol*(1-cm[...,None])+coffee*cm[...,None]
aa=a*(1-cm*0.35)
out=paper*(1-aa[...,None])+col*aa[...,None]
cv2.imwrite('art/campaign/warmap_skins/ink_notes_world_paper.jpg',(out*255).astype(np.uint8),[cv2.IMWRITE_JPEG_QUALITY,92])
cv2.imwrite('/tmp/claude-0/-home-claude/3bf5c283-94b1-59fe-b83b-7f9d81ecfc35/scratchpad/inkpaper_small.jpg',cv2.resize((out*255).astype(np.uint8),(1024,683)))
