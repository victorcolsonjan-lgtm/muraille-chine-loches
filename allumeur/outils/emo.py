# l'émotion de chaque réplique ; ce qui n'est pas cité est dit simplement
E=dict(
cri="y1c y4c y5c y7c y9c y9d y11a y14a y21a y26a y28a t1 t2 t3 r5 r5b r5c r7 rv1 re4 u1c u3a u3c u5i rm1b rm2c rm2d rm3c rm4a rm4c rm5b rm6e rm7d rm8b rm9a rm9d rm10b rm10e rs1b rs9 rsf rm6b n3 rm1e r6 rm5c rm5a",
colere="y1d y4d y12a y12b y14b y23b x1b te1 s26 s44 u1h r3v te2x s16 rm8f nb1 f3x rm5s im10s u3e1 b2 r3d r1t sb3",
triste="y18a y18b y18c y18d y25a y25b a21 a22 a23 a24 v31 v32 f1 f2 n1 im3a zm3c rm3e rm8e zm8b tc4 te2 tf0 tg1 u2f u2h zn1 a31 s35 re5 sb1 sb2 rm10d rm10g u2b nc2 u5g rm9f u2i",
tendre="y1e y1f y2a y2b y3b y3c y4a y8c y10c y10d y11c y11d y13c y14d y15c y15d y16a y16c y16d y17c y17d y19a y19c y19d y20b x1d x2e x2f w1a w1c w1d w1e w1g w1h w2c w2d w2e w2f w2g w3a w3b w3c w3d w3e w3f s2 s23 s31 s33 s34 s36 z3 z4 z5 td1 tc2 g2 h1 z1 z2 a14 u1i u3h u4h u5c u5e u5j u5d u5f u5h u5k zn2 zn4 zt1 zt2 zt4 zm5a zm10a zm10s zm8a n4 p31 p32 f3 im3s ne1 nb2 nd1 re2 re2s zm5b rm10h im10t im9s z1s z2s zn3 s41 tb4 r4v a13 s15 n2 i5 r4d u2g zm1b ne2 rm9g s42",
menace="o3 o5 b1 b4 b6 d1 d2 d3 d33 d66 c3 c4 v11 v12 v21 zm2a rm3b rm5d zm7a rm8a rm8c zm9a im10a im10b u4c rm10f zm7b rm9c rm8d",
peur="y5a y5b y6c y20a x1a o1 c3s s4 s32 s43 tc5 a32 im7a im7b rm7b rm7s zm4a zm6a im4a im8b im8a e4 r6b r6c rm1s zm1a u2j a33 a42 im10c zm3b zm6s sf1 u3x zm1s tb3 pn3 pn4x",
joue="y1b y2c y2d y3d y4b y5d y6b y6d y7b y7d y8a y8b y8d y9b y11b y12c y12d y13b y13d y15b y16b y17a y17b y19b y21b y22a y22b y24b y26b y27b y28b x1c i5x w1b w1f w2a w2b i7 i8 c2 c1 r1d r3c r1s r2s r2t r2u r3s r3t r3u r4s r4t r4u e1s s11 s12 s13 s14 ta1 ta2 ta3 ta4 ta5 ta6 td2 tf2 tf3 sa1 sa2 sa3 sa4 re1 re1s re3 re3s ps1 ps2 ps3 ps4 i9 c1s u1b u1d u1e u1f u1j u2c u2d u3b u3d u3i im2s rm2s zm2s zm3s rm4s rm4d im5s zm5s im6s rm6f im7s rm7e rm7f zm7s rm8s rm8t rm9s zm9s rm10s zm10t zt3 h1x r2b r3b p21 k2 r1u r1v rm9h s25 k1 b3 u4b u4f u5a1 re4s u3f",
grave="y1a y3a y7a y10a y10b y13a y14c y15a y23a y24a x2a x2b nc1 a12 a41 rs5 im5a im5b rs7 im6a im6b im9a im9b rm9b rm9e rm6d rm6a rm10a rm10c zm3a zm10b zm10c im1a im1b s24 s45 s3 u4d u4e u4i u5b te1x zm8s u4a sc2 tc1 td0 u2a u2e")
def emo(k):
    for e,l in E.items():
        if k in l.split(): return e
    return 'simple'
# exagération, liberté, chaleur
R=dict(cri=(1.05,.32,.85),colere=(.95,.35,.8),triste=(.8,.35,.75),tendre=(.7,.4,.75),menace=(.8,.32,.75),peur=(.85,.36,.8),joue=(.85,.38,.82),grave=(.7,.42,.72),simple=(.62,.45,.72))
if __name__=='__main__':
    import json;from collections import Counter;L=json.load(open('toutes.json'));print(Counter(emo(k) for k in L)); print([w for l in E.values() for w in l.split() if w not in L])
    print(' '.join(k for k in L if emo(k)=='simple'))
