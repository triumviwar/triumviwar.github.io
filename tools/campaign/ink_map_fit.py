# usage: inkmap.py <view> <top_shot> <bottom_shot> [ring_x ring_y]
import sys, cv2, numpy as np
R='/home/claude/triumviwar.github.io/'
v,top,bot=sys.argv[1:4]
top=cv2.imread(top); bot=cv2.imread(bot)
fh=bot.shape[0]; off=1024-fh
new=np.zeros((1024,1535,3),np.uint8); new[:512]=top[:512,:1535]; new[512:]=bot[512-off:fh,:1535]
new=cv2.resize(new,(1536,1024),interpolation=cv2.INTER_LANCZOS4)
cv2.imwrite(R+'art/campaign/warmap_skins/ink_%s_chatgpt.png'%v,new)
ref=cv2.resize(cv2.imread(R+'campaign/warmap_art/painted_chart_%s.jpg'%v),(1536,1024))
sift=cv2.SIFT_create(10000)
m=np.zeros((1024,1536),np.uint8); m[60:960,60:1476]=255
k1,d1=sift.detectAndCompute(cv2.cvtColor(new,cv2.COLOR_BGR2GRAY),m)
k2,d2=sift.detectAndCompute(cv2.cvtColor(ref,cv2.COLOR_BGR2GRAY),m)
good=[a for a,b in cv2.BFMatcher().knnMatch(d1,d2,k=2) if a.distance<0.75*b.distance]
p1=np.float32([k1[a.queryIdx].pt for a in good]); p2=np.float32([k2[a.trainIdx].pt for a in good])
A,inl=cv2.estimateAffine2D(p1,p2,ransacReprojThreshold=5); print(v,len(good),int(inl.sum()),np.round(A,3).tolist())
fit=cv2.warpAffine(new,A,(1536,1024),flags=cv2.INTER_CUBIC,borderMode=cv2.BORDER_REFLECT)
cv2.imwrite(R+'art/campaign/warmap_skins/ink_%s_fit.jpg'%v,fit,[cv2.IMWRITE_JPEG_QUALITY,92])
cv2.imwrite('/tmp/claude-0/-home-claude/3bf5c283-94b1-59fe-b83b-7f9d81ecfc35/scratchpad/ink_%s_blend.jpg'%v,cv2.resize(cv2.addWeighted(ref,0.5,fit,0.5,0),(768,512)))
