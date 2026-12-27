# un vrai rameau : de vraies feuilles photographiées, posées sur des brindilles, du fond vers l'avant
import cv2,numpy as np,math,random
random.seed(5); T='/tmp/claude-0/s/517158618011/scratchpad/flore/'
def pieces(a,ma,mi):
    c=cv2.imread(T+a+'/leaves_diff.jpg').astype(np.float32); m=cv2.imread(T+a+'/leaves_alpha.png',0); n,l,s,_=cv2.connectedComponentsWithStats((m>128).astype(np.uint8)); R=[]
    for i in range(1,n):
        x,y,w,h,A=s[i]
        if mi<A<ma and h>w*1.2: R.append((c[y:y+h,x:x+w],(l[y:y+h,x:x+w]==i).astype(np.float32)*255))
    return R
F=pieces('island_tree_01',60000,8000); print(len(F)); N=1024
O=np.zeros((N,N,4),np.float32)
def poser(f,x,y,a,s,k):
    c,m=f; h,w=m.shape; q=s/h; sx=random.uniform(.55,1)*random.choice((1,-1)); ca,sa=math.cos(a),math.sin(a)
    # le pied de la feuille (en bas) tombe en x,y
    M=np.array([[ca*q*sx,-sa*q,0],[sa*q*sx,ca*q,0]],np.float32); p=M[:,:2]@np.array([w/2,h]); M[:,2]=[x-p[0],y-p[1]]
    C=cv2.warpAffine(c,M,(N,N),flags=cv2.INTER_AREA,borderMode=cv2.BORDER_REPLICATE); A=cv2.warpAffine(m,M,(N,N),flags=cv2.INTER_LINEAR)[...,None]/255
    # petite ombre portée sous la feuille
    om=cv2.GaussianBlur(np.roll(A[...,0],6,0),(0,0),5)[...,None]; O[...,:3]*=1-.38*om
    O[...,:3]=O[...,:3]*(1-A)+C*k*A; O[...,3:]=np.maximum(O[...,3:],A*255)
br=[];
def tige(x,y,a,l,n):
    X,Y=x+math.cos(a)*l,y+math.sin(a)*l; br.append((x,y,X,Y,n))
    if n:
        for i in range(4): t=.3+.22*i; tige(x+(X-x)*t,y+(Y-y)*t,a+(1 if i%2 else -1)*random.uniform(.45,.95),l*random.uniform(.5,.72),n-1)
for a in(-1.57,-.95,-2.2): tige(512,1000,a,470,2)
B=O[...,:3].copy()
for x,y,X,Y,n in br: cv2.line(B,(int(x),int(y)),(int(X),int(Y)),(48,66,84),2+3*n,cv2.LINE_AA); u=np.zeros((N,N),np.uint8); cv2.line(u,(int(x),int(y)),(int(X),int(Y)),255,2+3*n,cv2.LINE_AA); O[...,3]=np.maximum(O[...,3],u)
O[...,:3]=B
P=[]
for x,y,X,Y,n in br:
    for i in range(3 if n else 4):
        t=random.uniform(.25,1); P.append((x+(X-x)*t,y+(Y-y)*t,math.atan2(Y-y,X-x)+math.pi/2+random.uniform(-1.1,1.1)))
random.shuffle(P); print(len(P))
for i,(x,y,a) in enumerate(P): poser(random.choice(F),x,y,a,random.uniform(95,150),.62+.5*i/len(P))
cv2.imwrite('feuillage.png',np.clip(O,0,255).astype(np.uint8))
