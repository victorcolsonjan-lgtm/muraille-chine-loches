# l'émotion de chaque réplique ; ce qui n'est pas cité est dit simplement
E=dict(
cri="r5b r5c tf1 re4 u1c u3c y1c y4c y7c y9c y11a y14a y21a y28a t1 t2 t3 r5 r7 rv1 u3a u5i rm1b rm2c rm2d rm3c rm4a rm4c rm5b rm6e rm7d rm8b rm9a rm9d rm10b rm10e rs1b rs9 rsf rm6b n3 rm5c rm5a",
colere="b2 r1b r1t r3v s11n s16 s26 s44 u1h zm2s zm7s rm8s y12a y23b te1 te2x rm8f nb1 f3x rm5s im10s u3e1",
triste="a23 r2b r2d r3c a12 a15 s23 p21 h1 z2 zt2 ta1 ta3 tc1 td2 te2 tf3 tg2 nb2 sa1 sa3 sd1 re2 u1g u2a u2h u3f u4a y7a y10a y16a y18a y18d y25b x1d y18c y25a a21 a22 a24 v31 v32 f1 f2 n1 im3a zm3c rm3e rm8e zm8b tc4 tf0 tg1 u2f zn1 a31 re5 sb1 sb2 rm10d rm10g nc2 u5g rm9f u2i",
tendre="j2 s2n c2 c4s r6 a14 a13 s34 s36 n4 z1 z5 nd1 w1a w1b w1c w1d w1e w1h w2c w2e w2f w2g w3a w3f u1i u1j u2g u3h u5h u5k y1f y2c y2d y3b y3c y8d y10c y10d y11c y12c y13c y14c y15c y17a y17c y20b x1c rm10h zm5s rm10s zm10s zm10t y1e y2a y4a y8c y16c y19a y19c x2e x2f w1g w3c w3d w3e s31 z3 z4 td1 tc2 g2 u4h u5c u5e u5j u5f zn2 zt1 zm5a zm10a zm8a p31 p32 f3 im3s ne1 zm5b im10t im9s s41 n2 zm1b ne2 rm9g",
menace="j4 j5 b1 r3 r3d y26a o3 o5 b4 b6 d1 d2 d3 d33 d66 c3 c4 v12 v21 zm2a rm3b rm5d zm7a rm8a rm8c zm9a im10a im10b u4c rm10f zm7b rm9c rm8d",
peur="j1 j3 s3n c1 c3s r1d r2c r3b r4d r6b r6c s43 p22 re1 re3 pn1 pn3 u1e u2c u4e y1a y5a y5c y6c y22a y24a x1a rm4d rm7e rm7f im7s rm7s y20a o1 s4 a32 im7a im7b rm7b zm4a zm6a im4a im8b im8a e4 rm1s zm1a u2j a33 a42 im10c zm3b zm6s sf1 u3x zm1s tb3 pn4x",
joue="i5x i7 tf2 rm4s zm9s h1x k2 rm9h k1 b3 u5a1",
grave="y3a y15a y23a x2a nc1 rs5 im5a im5b rs7 im6a im6b im9a im9b rm9b rm9e rm6d rm6a rm10a rm10c zm3a zm10b zm10c im1a im1b u4d u5b te1x zm8s sc2 td0 u2e")
def emo(k):
    for e,l in E.items():
        if k in l.split(): return e
    return 'simple'
# exagération, liberté, chaleur
R=dict(cri=(1.05,.32,.85),colere=(.95,.35,.8),triste=(.8,.35,.75),tendre=(.7,.4,.75),menace=(.8,.32,.75),peur=(.85,.36,.8),joue=(.85,.38,.82),grave=(.7,.42,.72),simple=(.62,.45,.72))
if __name__=='__main__':
    import json;from collections import Counter;L=json.load(open('toutes.json'));print(Counter(emo(k) for k in L)); print([w for l in E.values() for w in l.split() if w not in L])
    print(' '.join(k for k in L if emo(k)=='simple'))
