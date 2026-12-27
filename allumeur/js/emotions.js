// Quelle musique porte quelle réplique. Seulement les moments qui comptent : le reste garde la musique du lieu.
// Un thème ne s'arrête pas entre deux phrases du même moment ; il retombe quand la conversation est finie.
const M = {
  triste: 'a23 ta2n ta3 s3n td2 sa1 sa2n sa3 y18a y18c y18d y25a y25b a21 a22 s21 a24 v31 v32 f1 f2 n1 im3a tc2 tc3 tc4 te1 te2 tg1 u2f u2g u2h u2i u5g sb1 sb2 zm3c rm3e rm8e rm8f zm8b rm10d rm10f rm10g zn1',
  tendre: 's2n c2 tf3 ta1 re2 n4 y1e y1f y2a y3b y3c y4a y8c y10c y10d y11c y13c y15c y16a y16c y17c y19a y19c y20b x1d x2e x2f w1c w1d w1e w1g w1h w2c w2e w2f w2g w3c w3d w3e w3f td1 nb1 nb2 nc2 s31 s34 s36 s41 g2 h1 n2 z1 z2 z3 z4 z5 zn2 zt1 zt2 u1i u3h u4h u5c u5e u5f u5h u5j u5k p31 p32 zm5a zm5b rm9f rm9g zm10a zm10s im3s rm10h nd1 ne1 ne2 f3',
  menace: 'j4 j5 o1 o3 o5 b1 b2 b3 b4 b5 b6 d3 d2 d1 d66 d33 c3 c3s c4 c4s v12 v21 r3 r3d r3v u4c u4d zm2a rm3b rm5d zm7a rm8a rm8c zm9a im10a im10b im10s im8a im8b zm1a zm6a',
  heros: 'rv1 r7 u5i rs9 rsf im5b im9a im9b im9s rm9a rm9d rm9h rm10b rm8d zm8a zm8s nc1 s44 u5b zm9s tf1',
  revelation: 'j1 j2 j3 a11n s11n a15 s14 c1 a12 a13 a31 a32 a41 a42 s43 i7 im1a im1b im1s u2e u1g zm10b zm10c zm10t zm3a zm4a',
};
const T = {}; for (const [m, l] of Object.entries(M)) for (const k of l.split(' ')) T[k] = m;
export const themeDe = k => T[k] || null;
