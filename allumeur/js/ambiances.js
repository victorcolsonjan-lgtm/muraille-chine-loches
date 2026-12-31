// Les décors du ciel. À chaque passage (saut, orbite, champ de rochers, intérieur), la palette, la matière et la lumière changent.
// Cinq palettes, sept matières : ni l'une ni l'autre ne sert deux fois de suite, même d'une partie à l'autre.
import * as THREE from '../lib/three.module.min.js';
import { BRUIT, FACES, CIEL } from './cuisson.js';
import { construire } from './campagne/decors.js';
import { photo } from './photos.js';
import { roc } from './forge.js';
const V = (x = 0, y = 0, z = 0) => new THREE.Vector3(x, y, z), C = h => new THREE.Color(h), u = v => ({ value: v }), borne = (v, a, b) => Math.max(a, Math.min(b, v)), doux = t => t * t * (3 - 2 * t);
// a : fond, b : gaz, c : gaz chaud, e : cœur ; jour, haut, bas, dos : la lumière que les coques reçoivent
export const PALETTES = {
  braise: { nom: 'Rouge et ambre', a: 0x5a1210, b: 0xd0341a, c: 0xffa844, e: 0xffe6b0, jour: 0xffc48a, haut: 0xff9a62, bas: 0x7a2418, dos: 0xff6a3a, grain: 0xffc090, couloir: [1.5, .42, .12] },
  cyan: { nom: 'Cyan et violet', a: 0x123a9a, b: 0x8a34d0, c: 0x62dcff, e: 0xf4e8ff, jour: 0xe6f0ff, haut: 0x86c8ff, bas: 0x5a2a8a, dos: 0xa070ff, grain: 0xb0d8ff, couloir: [.16, .42, 1.5] },
  emeraude: { nom: 'Vert émeraude', a: 0x06463c, b: 0x1c9c56, c: 0xb4f88c, e: 0xf4ffd8, jour: 0xf2ffd8, haut: 0x8cf0b0, bas: 0x14503a, dos: 0x4cf0a0, grain: 0xb4ffd0, couloir: [.1, 1.1, .5] },
  cosmos: { nom: 'Cyan, magenta et or', a: 0x0a3a78, b: 0xd42a9c, c: 0x38d8f4, e: 0xffd684, jour: 0xfff0d8, haut: 0x7cd8ff, bas: 0x6a2460, dos: 0xff7ad0, grain: 0xc8f0ff, couloir: [1.1, .3, 1.3] },
  sombre: { nom: 'Monochrome sombre', a: 0x2c3442, b: 0x68727f, c: 0xdce6f2, e: 0xffffff, jour: 0xffffff, haut: 0xb4c4d8, bas: 0x353c48, dos: 0xc8d8ec, grain: 0xdce6f4, couloir: [.7, .8, .95] },
};
export const MATIERES = { annulaire: 'nébuleuse annulaire', nuage: 'nuage de poussière', ceinture: 'ceinture d\'astéroïdes', anneaux: 'anneaux planétaires', epaves: 'épaves', vide: 'vide stellaire', galaxie: 'galaxie spirale' };
const GENRE = Object.keys(MATIERES);
let suite = []; try { suite = JSON.parse(localStorage.getItem('soleil-nuit-ciels') || '[]').filter(q => PALETTES[q.pal] && MATIERES[q.mat]); } catch (e) { /* stockage fermé */ }
const tirer = l => l[Math.floor(Math.random() * l.length)];
export const essai = {}; // réservé aux tests : impose le prochain décor
export function choisir() { // la palette d'avant est exclue, les deux matières d'avant aussi ; on préfère ce qu'on a le moins vu
  const d = suite.slice(-1)[0], m2 = suite.slice(-2).map(q => q.mat), vu = (k, x) => suite.slice(-8).filter(q => q[k] === x).length, rare = (k, l) => { const n = Math.min(...l.map(x => vu(k, x))); if (k === 'mat' && !suite.some(q => q.mat === 'galaxie')) return 'galaxie'; return tirer(l.filter(x => vu(k, x) === n)); };
  const pal = rare('pal', Object.keys(PALETTES).filter(k => !d || k !== d.pal)), mat = rare('mat', GENRE.filter(k => !m2.includes(k))), amb = { pal: essai.pal || (mat === 'galaxie' && !essai.mat && (!d || d.pal !== 'cosmos') ? 'cosmos' : pal), mat: essai.mat || mat, graine: 3 + Math.random() * 90 };
  suite.push({ pal: amb.pal, mat: amb.mat }); if (suite.length > 12) suite.shift(); try { localStorage.setItem('soleil-nuit-ciels', JSON.stringify(suite)); } catch (e) { /* stockage fermé */ } return amb;
}

// ---- le ciel : la recette de base (js/cuisson.js), puis le grand motif de la matière, devant le joueur
const base = CIEL.slice(CIEL.indexOf('// le gaz')).replace('vec4 peindre(vec3 d){', 'vec3 fond(vec3 d){').replace('return vec4(sqrt(clamp(c*(.55+c*1.6)+vec3(.003,.004,.008),0.,1.)),1.);', 'return c;');
// l'étalonnage du ciel : couleurs tenues, noirs profonds
export const ETALON = 'float l=dot(c,vec3(.3,.5,.2)); float hi=max(c.r,max(c.g,c.b)),sa=1.-min(c.r,min(c.g,c.b))/max(hi,.001); c=mix(vec3(l),c,mix(.84,.58,smoothstep(.55,.97,sa)*smoothstep(.03,.25,hi)))*mix(.5,1.08,smoothstep(.03,.5,l));';
export const CIEL2 = /* glsl */`
uniform vec3 ca,cb,cc,ce; uniform float graine; uniform int genre;
${base}
// étoiles vives à quatre branches
vec3 phares(vec3 d){ vec3 s=vec3(0.); for(int k=0;k<2;k++){ float e=k==0?7.:13.; vec3 g=d*e,i=floor(g); for(int j=0;j<7;j++){ vec3 q=i+(j==0?vec3(0.):j==1?vec3(1,0,0):j==2?vec3(-1,0,0):j==3?vec3(0,1,0):j==4?vec3(0,-1,0):j==5?vec3(0,0,1):vec3(0,0,-1)); float h=h1(q+graine+float(k)*31.); if(h<.955)continue; vec3 o=normalize(q+.5+h3(q+5.)*.3); vec3 X=normalize(cross(vec3(.02,1.,.01),o)),Y=cross(o,X); if(dot(d,o)<.9)continue; vec2 p=vec2(dot(d,X),dot(d,Y))*(k==0?90.:150.); float r=length(p); float f=exp(-r*2.2)*2.6+exp(-abs(p.x)*9.)*exp(-abs(p.y)*.75)*.6+exp(-abs(p.y)*9.)*exp(-abs(p.x)*.75)*.6; s+=mix(vec3(1.,.8,.6),vec3(.7,.86,1.),h1(q+9.))*f*(.5+(h-.955)*14.); } } return s; }
vec4 peindre(vec3 d){
  vec3 F=normalize(vec3(.34,.30,-1.)),X=normalize(cross(F,vec3(0.,1.,0.))),Y=cross(X,F); float av=dot(d,F); vec2 p=vec2(dot(d,X),dot(d,Y))/max(av,.05); float devant=lisse(.05,.35,av);
  float libre=1.; vec3 c=fond(d); vec3 q=d*2.3+graine; vec3 w=vec3(fbm(q,4),fbm(q+4.,4),fbm(q+8.,4));
  if(genre==0){ // nébuleuse annulaire : un œil de gaz, son anneau en feu, ses rayons
    c*=.42; float an=atan(p.y,p.x); mat2 t=mat2(.94,-.34,.34,.94); vec2 e=t*p*vec2(1.,1.28)/.62; float r=length(e)+w.x*.22; vec3 pn=vec3(p*7.,graine); float fil=crete(pn+w*2.,6),gr=fbm(pn*2.6,5)+.5;
    float rays=pow(max(0.,gn(vec3(cos(an)*9.,sin(an)*9.,graine))+.55),3.); float anneau=exp(-carre((r-.80)/.17)),ourlet=exp(-carre((r-1.02)/.085)),oeil=lisse(.86,.1,r);
    vec3 froid=mix(ca*2.4,cc,.35+.3*w.y); c=mix(c,froid*(.22+.42*gr),oeil*.85*devant); c+=devant*(mix(cc,ce,.55)*anneau*(.18+fil*.95)*.95+cb*ourlet*(.4+fil*1.1)*1.25+cb*rays*lisse(2.3,1.05,r)*lisse(.95,1.1,r)*.22); c+=ce*exp(-dot(e,e)*900.)*2.*devant; }
  else if(genre==1){ // nuage dense, percé par une étoile qui explose
    float n=fbm(q*.8+w*1.7,8)+.5,f=crete(q*1.3+w*1.4,7),n2=fbm(q*1.9-w*2.,7)+.5; float m=lisse(.3,.82,n); c=c*(.55+.5*(1.-m))+mix(ca*1.3,cb,lisse(.35,.7,n2))*m*(.16+f*.95)*.95+cc*pow(lisse(.5,.95,n2),2.)*f*.75; c*=1.-.8*lisse(.52,.78,fbm(q*1.5+w*2.6+20.,7)+.5);
    float r=length(p); float an=atan(p.y,p.x); vec3 pe=vec3(p*9.,graine); float bo=lisse(.17,.03,r+w.x*.09)*(.4+1.5*crete(pe,5)); float jet=exp(-carre((p.y-p.x*-.32+w.y*.05)*17.))*lisse(1.7,.08,abs(p.x)); float traits=pow(max(0.,gn(vec3(cos(an)*16.,sin(an)*16.,graine))+.5),5.)*exp(-r*1.5);
    c+=devant*(ce*(exp(-r*r*900.)*3.+bo*.6)+cc*(exp(-r*5.)*.5+jet*(.25+.7*crete(vec3(p*vec2(3.,11.)+w.xy,graine),5)))+mix(cb,cc,.4)*traits*.8); }
  else if(genre==2){ // bande de poussière, en travers du ciel
    vec3 N=normalize(vec3(.22,1.,.12)); float h=dot(d,N)+w.x*.05+.06; float b=exp(-carre(h*7.5)); float g=crete(vec3(d.x*5.,h*34.,d.z*5.)+graine,6); float po=0.; for(int k=0;k<2;k++){ vec3 z=cellule(d*(k==0?46.:85.)+graine); po+=lisse(.27,.1,z.x)*step(.45,z.z)*(k==0?.7:.45); } c=c*(.7-.35*b)+b*(mix(cb,cc,.35)*(.10+.32*g)+mix(cc,vec3(.8),.5)*po*.34); }
  else if(genre==3){ // les anneaux d'une géante traversent tout le ciel
    vec3 N=normalize(vec3(-.30,1.,.22)); float dn=dot(d,N); if(dn<-.012){ vec3 P=d*(-.42/dn)-vec3(-3.4,0.,-2.2); float r=length(P-N*dot(P,N)); float l=lisse(1.6,1.85,r)*lisse(6.6,5.4,r); float s=.5+.5*gn(vec3(r*9.,graine,1.)),t=.5+.5*mix(gn(vec3(r*13.,graine,4.)),gn(vec3(r*41.,graine,4.)),.5*lisse(.03,.25,-dn)); float o=l*lisse(.18,.62,s*.65+t*.5)*(1.-.85*lisse(.05,0.,abs(r-3.35))); o*=lisse(-.012,-.05,dn); float fi=.5+.5*gn(vec3(r*150.,graine,9.)); vec3 k=mix(vec3(.80,.72,.62),mix(cc,vec3(1.),.45),lisse(.25,.8,s)); k=mix(k,vec3(.42,.36,.33),lisse(.55,.3,t)*.55); float net=lisse(.03,.22,-dn); fi=mix(.5,fi,net); float gr=1.+.16*gn(P*46.)*net; float av3=pow(max(0.,dot(d,normalize(vec3(.8,-.06,-.55)))),6.); o*=1.-.8*lisse(.035,.0,abs(r-4.45)); c=mix(c,mix(k,vec3(dot(k,vec3(.33))),.3)*(.13+.24*t)*(.8+.2*fi)*gr*(.34+.32*lisse(6.2,2.,r)+1.1*av3),o*.93); libre=1.-o*.9; } }
  else if(genre==4){ // champ de bataille : fumées noires, braises au loin
    // de grands piliers de gaz sombre, ourlés par la lumière d'un amas d'étoiles juste au-dessus
    float f=fbm(q*1.2+w*2.2,6)+.5; vec2 am=vec2(.30,.62); float r=length(p-am); vec3 lu=mix(cc,ce,.45); c=c*.75+devant*(mix(cb,cc,exp(-r*1.4))*exp(-r*1.15)*(.18+.62*f*f)+lu*exp(-r*5.)*.5);
    float M[2]; for(int k=0;k<2;k++){ vec2 o=p+(k==1?normalize(am-p)*.035:vec2(0.)); vec3 z=vec3(o.x*2.3+.5*gn(vec3(o.y*1.7,graine,2.)),o.y*.42,graine*.37); float co=fbm(z,3)*1.25+fbm(vec3(o*5.5+w.xy*.5,graine),6)*.42+crete(vec3(o*3.1,graine+3.),5)*.12; M[k]=co+.10-o.y*.62-.25*lisse(.5,1.5,abs(o.x-.1)); }
    float mas=lisse(.05,.15,M[0])*devant, ou=clamp((M[0]-M[1])*3.2+.12,0.,1.); vec3 corps=mix(ca*.16,cb*.30,f*.7)*(.3+.9*crete(vec3(p*7.+w.xy,graine),5)); corps+=lu*pow(ou,2.)*exp(-r*.6)*1.35+lu*lisse(.30,.06,M[0])*ou*.9*exp(-r*.6); c=mix(c,corps,mas*.96); libre=1.-mas;
  }
  else if(genre==6){ // une galaxie géante, dans un berceau de gaz cyan, magenta et or
    c*=.30; vec2 o=p-vec2(-.04,-.10); mat2 t=mat2(.90,-.44,.44,.90); vec2 g=t*o*vec2(1.,1.85)/.98; float r=length(g),an=atan(g.y,g.x); vec3 dr=mix(cc,ce,.62);
    // le berceau : de grandes draperies de gaz qui s'ouvrent autour d'elle, cyan d'un côté, magenta de l'autre, dorées au bord
    float n=fbm(q*.75+w*1.5,7)+.5,f=crete(q*1.15+w*1.2,7),n2=fbm(q*1.6-w*1.7+11.,6)+.5; float loin=lisse(.38,1.05,length(o*vec2(.72,1.3))+w.x*.35+(1.-devant)*.6); float cote=lisse(-.45,.55,dot(d,normalize(vec3(.75,-.35,.1)))+w.y*.5);
    float de=lisse(.34,.80,n)*loin; vec3 gz=mix(vec3(.02,.62,.95),vec3(.95,.06,.52),cote),orr=vec3(1.,.56,.12); vec3 nu=gz*de*(.10+.62*f)+mix(ca,cb,.4)*de*n2*.3+orr*pow(lisse(.36,.80,n2),1.6)*(.2+f)*de*.85; float nl=max(nu.r,max(nu.g,nu.b)); nu*=.80*(1.-exp(-nl*1.5))/max(nl,.001); c=c*(1.-.6*de)+nu; c*=1.-.78*lisse(.56,.80,fbm(q*1.35+w*2.3+30.,7)+.5)*loin;
    // la galaxie : cœur doré, deux grands bras et leurs branches, poussière sombre au bord intérieur, nurseries roses
    float ph=an*2.-log(r+.03)*5.6+w.x*1.1,b=.5+.5*cos(ph),b2=.5+.5*cos(an*4.-log(r+.03)*6.4+1.3+w.y*1.6); vec3 gg=vec3(g*7.,graine); float gr=fbm(gg*2.2+w,6)+.5,fi=crete(gg*1.3+w,6); float bord=lisse(1.25,.35,r),dis=exp(-r*2.5);
    float bras=pow(b,2.4)*(.35+.9*fi)+.32*pow(b2,3.)*fi; float pous=lisse(.50,.86,.5+.5*cos(ph+1.05))*lisse(.10,.24,r)*lisse(.32,.62,gr);
    vec3 ga=mix(vec3(.55,.80,1.),cc,.35)*bras*dis*1.55+vec3(.75,.80,1.)*dis*.16*gr; ga+=mix(cb,vec3(1.,.5,.7),.35)*pow(b,5.)*lisse(.62,.9,fbm(gg*4.5+3.,4)+.55)*dis*2.3; ga*=1.-.80*pous; ga+=ce*vec3(1.,.82,.55)*(exp(-r*r*150.)*.75+exp(-r*8.5)*.50)*(1.-.55*pous); ga+=vec3(1.,.93,.80)*exp(-r*r*1500.)*1.1;
    vec3 z=d*430.,i=floor(z); float h=h1(i+graine); ga+=vec3(.9,.95,1.)*step(.80,h)*lisse(.42,0.,length(z-i-.5-h3(i)*.2))*(.25+bras)*dis*2.2; c=c*(1.-.85*devant*bord*lisse(.02,.30,dis))+ga*devant*bord;
    // au loin, une étoile naissante et son disque vu par la tranche
    vec2 k=mat2(.96,.28,-.28,.96)*(p-vec2(-.92,-.34)); float kr=length(k*vec2(1.,4.6)); c+=devant*(ce*exp(-dot(k,k)*2600.)*2.2+dr*exp(-abs(k.y)*150.)*exp(-abs(k.x)*13.)*.9+dr*lisse(.15,.05,kr)*(.35+.5*gn(vec3(kr*90.,1.,graine)))*(.8)); c*=1.-.75*devant*exp(-carre(k.y*190.))*lisse(.13,.02,abs(k.x))*lisse(.004,.02,abs(k.x));
  }
  else { // le vide : presque rien, mais des milliers d'étoiles et une galaxie posée au loin
    c*=.36; vec2 g=mat2(.85,-.53,.53,.85)*(p-vec2(.05,.05))*vec2(1.,3.1); float r=length(g),an=atan(g.y,g.x); float br=.5+.5*cos(an*2.-log(r+.02)*5.2+w.x*3.); c+=devant*(ce*exp(-r*r*95.)*1.3+mix(cb,cc,.6)*exp(-r*4.6)*(.12+.9*pow(br,2.)*(.4+crete(vec3(g*8.,graine),5)))); for(int k=0;k<2;k++){ vec3 z=d*(k==0?165.:300.),i=floor(z); float h=h1(i+graine+float(k)*7.); if(h>.93) c+=vec3(.85,.92,1.)*lisse(.24,0.,length(z-i-.5-h3(i)*.25))*(h-.93)*11.; } }
  c+=phares(d)*libre*(genre==5?.95:genre==6?.5:.7);
  return vec4(sqrt(clamp(c*(.55+c*1.5)+mix(ca,vec3(.4),.3)*.012,0.,1.)),1.);
}`;
const plan = new THREE.Mesh(new THREE.PlaneGeometry(2, 2)); plan.frustumCulled = false; const sceneC = new THREE.Scene(), camC = new THREE.OrthographicCamera(-1, 1, 1, -1, 0, 1); sceneC.add(plan);

// ---- la matière autour du joueur : elle se retire quand on s'approche, jamais de choc injuste
function semis(n, geo, mat, un, poser) {
  const I = new THREE.InstancedMesh(geo, mat, n), M = new THREE.Matrix4(), q = new THREE.Quaternion(), c = new THREE.Color(); for (let i = 0; i < n; i++) { const [p, s, k] = poser(i); q.setFromEuler(new THREE.Euler(Math.random() * 6, Math.random() * 6, Math.random() * 6)); M.compose(p, q, s); I.setMatrixAt(i, M); I.setColorAt(i, c.setScalar(k)); } I.frustumCulled = false;
  const pho = mat.userData.pierre ? [{ value: photo('roche_c') }, { value: photo('roche_n') }] : null; mat.onBeforeCompile = s => { Object.assign(s.uniforms, un); if (pho) { [s.uniforms.pC, s.uniforms.pN] = pho; s.vertexShader = 'varying vec3 vQ, vM;\n' + s.vertexShader.replace('#include <beginnormal_vertex>', '#include <beginnormal_vertex>\n vQ = position; vM = normal;'); s.fragmentShader = 'varying vec3 vQ, vM; uniform sampler2D pC, pN;\n' + s.fragmentShader.replace('#include <color_fragment>', '#include <color_fragment>\n vec3 pd=pow(abs(normalize(vM)),vec3(4.)); pd/=pd.x+pd.y+pd.z; vec3 qa=vQ*.85; { vec3 k=texture2D(pC,qa.zy).rgb*pd.x+texture2D(pC,qa.xz).rgb*pd.y+texture2D(pC,qa.xy).rgb*pd.z; vec3 k2=texture2D(pC,qa.zy*3.7).rgb*pd.x+texture2D(pC,qa.xz*3.7).rgb*pd.y+texture2D(pC,qa.xy*3.7).rgb*pd.z; k=mix(vec3(dot(k,vec3(.333))),k,.45); k2=vec3(dot(k2,vec3(.333))); diffuseColor.rgb*=k*(.35+1.3*k2)*2.1; }').replace('#include <normal_fragment_maps>', '#include <normal_fragment_maps>\n { vec3 a=texture2D(pN,qa.zy*2.).xyz*2.-1., b=texture2D(pN,qa.xz*2.).xyz*2.-1., c=texture2D(pN,qa.xy*2.).xyz*2.-1.; normal=normalize(normal+mat3(viewMatrix)*(vec3(0.,a.y,a.x)*pd.x+vec3(b.x,0.,b.y)*pd.y+vec3(c.x,c.y,0.)*pd.z)*.9); }'); } s.vertexShader = 'uniform float vis,t;\n' + s.vertexShader.replace('#include <begin_vertex>', `vec3 transformed=position; { vec3 ce=(modelMatrix*instanceMatrix*vec4(0.,0.,0.,1.)).xyz; float a=t*.05*(fract(ce.x*.013)-.5); float co=cos(a),si=sin(a); transformed.xz=mat2(co,-si,si,co)*transformed.xz; transformed*=vis*smoothstep(320.,1050.,distance(ce,cameraPosition)); }`); }; return I;
}
const blocs = (n, fin, plat, mat, un, poser, k0) => { const G = new THREE.Group(); for (let k = 0; k < 3; k++) G.add(semis(Math.round(n / 3), roc(k0 + k, fin, [1.15, plat, 1], 4), mat, un, poser)); return G; };
function matiere(amb, petit) { // rend { g, maj(dt, t), vis }
  const P = PALETTES[amb.pal], G = new THREE.Group(), un = { vis: u(0), t: u(0) }, l = []; const bande = (R0, R1, e, s0, s1) => () => { const a = Math.random() * 6.283, r = R0 + (R1 - R0) * Math.sqrt(Math.random()), k = s0 + (s1 - s0) * Math.random() ** 3; return [V(Math.cos(a) * r, (Math.random() - .5) * e + Math.sin(a) * r * .11, Math.sin(a) * r), V(k, k, k), .6 + Math.random() * .7]; };
  if (amb.mat === 'ceinture') G.add(blocs(petit ? 280 : 720, petit ? 2 : 4, .8, Object.assign(new THREE.MeshStandardMaterial({ vertexColors: true, color: C(0x8a8078).lerp(C(P.haut), .2), roughness: .95, metalness: .05 }), { userData: { pierre: 1 } }), un, bande(1100, 6200, 620, 9, 130), 11));
  if (amb.mat === 'anneaux') G.add(blocs(petit ? 380 : 900, petit ? 1 : 3, .62, Object.assign(new THREE.MeshStandardMaterial({ vertexColors: true, color: C(0xe8e4dc).lerp(C(P.c), .3), roughness: .42, metalness: .1, envMapIntensity: 1.4 }), { userData: { pierre: 1 } }), un, bande(900, 5200, 130, 3, 26), 21));
  if (amb.mat === 'galaxie') { const g = new THREE.OctahedronGeometry(1, 0); g.scale(.42, 1.5, .42); const m = new THREE.MeshPhysicalMaterial({ color: C(0xe4f6ff).lerp(C(P.c), .25), roughness: .08, metalness: 0, envMapIntensity: 2.6, flatShading: true, transparent: true, opacity: .62, emissive: C(P.c), emissiveIntensity: .10 }); G.add(semis(petit ? 150 : 420, g, m, un, (() => { const f = bande(150, 2300, 1050, 1.4, 24); return i => { const q = f(i); q[0].y += 330; return q; }; })())); }
  if (amb.mat === 'epaves') { G.add(semis(petit ? 170 : 420, new THREE.BoxGeometry(1, .12, .7), new THREE.MeshStandardMaterial({ color: 0x5c5a60, roughness: .7, metalness: .7 }), un, bande(800, 4600, 900, 6, 70))); G.add(semis(petit ? 60 : 130, new THREE.CylinderGeometry(.12, .16, 2.4, 6), new THREE.MeshStandardMaterial({ color: 0x4c4a50, roughness: .7, metalness: .7 }), un, bande(900, 4200, 900, 14, 80))); }
  if (amb.mat === 'nuage' || amb.mat === 'annulaire') { const f = amb.mat === 'nuage'; for (const [r, x, y, z] of f ? [[1500, 900, 200, -2700], [1100, -1500, -300, -1500]] : [[1000, 1500, -200, -2600]]) { const o = construire({ t: 'nebuleuse', r, a: C(P.a).lerp(C(P.b), .4).getHex(), b: C(P.b).lerp(C(P.c), .55).getHex() }, petit); o.g.position.set(x, y, z); o.un.v = un.vis; G.add(o.g); const m = o.g.children[0].material; m.uniforms.v = un.vis; l.push(o); } }
  return { g: G, un, maj(dt, t) { un.t.value = t; for (const o of l) o.maj(dt, t); }, jeter() { G.removeFromParent(); G.traverse(m => { if (m.geometry) { m.geometry.dispose(); m.material.dispose(); if (m.isInstancedMesh) m.dispose(); } }); } };
}

export class Cieux {
  // X : { rendu, scene, pmrem, taille, petit, jour, contre, appoint, poudre, hyper }
  constructor(X) { Object.assign(this, X); this.S = null; this.amb = null; this.proch = null; this.mat = null; this.fini = null; this.L = { jour: C(0xffffff), haut: C(0xa8c8ff), bas: C(0x4a4650), dos: C(0xd4e2ff), grain: C(0xbfe0ff), ga: C(0x223344), gb: C(0x667788) }; this.gaz = []; this.B = null; this.k = 1; this.n = 0; this.t = 0; }
  // cuisson d'un ciel en 96 tuiles : une par image quand on joue, d'un coup s'il le faut
  lancer() { const amb = choisir(), P = PALETTES[amb.pal], rt = new THREE.WebGLCubeRenderTarget(this.taille, { generateMipmaps: false, minFilter: THREE.LinearFilter, magFilter: THREE.LinearFilter, depthBuffer: false }); rt.scissorTest = true;
    const m = new THREE.ShaderMaterial({ depthTest: false, depthWrite: false, blending: THREE.NoBlending, toneMapped: false, uniforms: { face: u(0), ca: u(C(P.a)), cb: u(C(P.b)), cc: u(C(P.c)), ce: u(C(P.e)), graine: u(amb.graine), genre: u(GENRE.indexOf(amb.mat)) }, vertexShader: 'varying vec2 s; void main(){ s=position.xy; gl_Position=vec4(position.xy,0.,1.); }', fragmentShader: `precision highp float; varying vec2 s; uniform int face; ${BRUIT}${FACES}${CIEL2}\nvoid main(){ gl_FragColor=peindre(normalize(versFace(face,s))); }` });
    return this.proch = { amb, rt, m, i: 0, env: null }; }
  tuile(p) { const N = 4, T = this.taille / N, f = Math.floor(p.i / (N * N)), k = p.i % (N * N), R = this.rendu, avant = R.getRenderTarget(); p.rt.scissor.set((k % N) * T, Math.floor(k / N) * T, T, T); p.m.uniforms.face.value = f; plan.material = p.m; R.setRenderTarget(p.rt, f); R.render(sceneC, camC); R.setRenderTarget(avant); p.i++; if (p.i === 96) p.m.dispose(); }
  finir(p) { while (p.i < 96) this.tuile(p); p.env ??= this.pmrem.fromCubemap(p.rt.texture); return p; }
  async premier(souffle) { const p = this.proch || this.lancer(); while (p.i < 96) { for (let k = 0; k < 16 && p.i < 96; k++) this.tuile(p); await souffle(); } this.finir(p); this.proch = null; return p; }
  // le maillage du ciel : deux cubes, pour passer de l'un à l'autre en fondu
  dome(p) { const un = { t: u(p.rt.texture), t2: u(p.rt.texture), m: u(0), y: u(0), y2: u(0), vie: u(0) }, mat = new THREE.ShaderMaterial({ side: THREE.BackSide, depthWrite: false, depthTest: false, uniforms: un, vertexShader: 'varying vec3 d; void main(){ d=position; vec4 p=projectionMatrix*mat4(mat3(viewMatrix))*vec4(position,1.); gl_Position=p.xyww; }',
    fragmentShader: 'varying vec3 d; uniform samplerCube t,t2; uniform float vie,m,y,y2; vec3 to(vec3 v,float a){ float c=cos(a),s=sin(a); return vec3(c*v.x-s*v.z,v.y,s*v.x+c*v.z); } void main(){ vec3 e=normalize(d); vec3 c=textureCube(t,to(e,y)).rgb; c*=c; if(m>.001){ vec3 b=textureCube(t2,to(e,y2)).rgb; c=mix(c,b*b,m); } ' + ETALON + ' gl_FragColor=vec4(c*(.66+.3*vie),1.); }' });
    const o = new THREE.Mesh(new THREE.BoxGeometry(2, 2, 2), mat); o.frustumCulled = false; o.renderOrder = -10; o.userData.rt = p.rt; return o; }
  installer(S, cap, p) { this.arreter(); this.S = S; this.amb = S.amb; this.n++; this.orienter(S.ciel.material.uniforms, 'y', cap); this.reflets(cap); this.matiere(S.amb, p, cap, 1); this.L = this.cible(S.amb); this.k = 1; this.poser(); this.att = 2.5; }
  placer(p, cap) { if (!this.S) return; this.arreter(); this.poser(); this.orienter(this.S.ciel.material.uniforms, 'y', cap); this.reflets(cap); const g = this.mat.g; g.position.copy(p); if (!['nuage', 'annulaire'].includes(this.amb.mat)) g.position.y -= 420; g.rotation.y = cap; g.updateMatrixWorld(true); }
  orienter(un, k, cap) { un[k].value = cap; for (const y of this.S.lentilles || []) y.value = cap; }
  reflets(cap) { this.scene.environment = this.S.env.texture; this.scene.environmentRotation.set(0, cap, 0); this.scene.environmentIntensity = 1.05; }
  matiere(amb, p, cap, vis = 0) { if (this.mat) this.mat.jeter(); this.mat = matiere(amb, this.petit); this.mat.g.position.copy(p); this.mat.g.position.y -= amb.mat === 'nuage' || amb.mat === 'annulaire' ? 0 : 420; this.mat.g.rotation.y = cap; this.mat.un.vis.value = vis; this.S.g.add(this.mat.g); this.mat.g.updateMatrixWorld(true); }
  cible(a) { const P = PALETTES[a.pal]; const B = C(0xffffff); /* lumière teintée, pas trempée : la roche et les coques gardent leur couleur */ return { jour: C(P.jour).lerp(B, .35), haut: C(P.haut).lerp(B, .45), bas: C(P.bas).lerp(C(0x3c4048), .35), dos: C(P.dos).lerp(B, .4), grain: C(P.grain), ga: C(P.a).lerp(C(P.b), .4), gb: C(P.b).lerp(C(P.c), .5) }; }
  // la lumière du décor sur les coques ; jour0 vient de l'état du soleil
  poser() { const { L, jour, contre, appoint, poudre } = this; if (this.jour0) jour.color.copy(this.jour0).lerp(L.jour, .6); contre.color.copy(L.haut); contre.groundColor.copy(L.bas); contre.intensity = .62; appoint.color.copy(L.dos).lerp(C(0xffffff), .25); poudre.c.value.copy(L.grain); for (const g of this.gaz) { g.a.value.copy(L.ga); g.b.value.copy(L.gb); g.v.value = .42; } if (this.S) for (const p of this.S.planetes) p.userData.com.lum.value.copy(jour.color); }
  soleil(c) { (this.jour0 ??= C(0)).copy(c); this.poser(); }
  get pret() { return !!this.proch && !!this.proch.env; }
  couleurSaut() { const p = this.proch || this.lancer(); return PALETTES[p.amb.pal].couloir; }
  // vite : on est caché par le couloir ou un fondu ; sinon les deux ciels se fondent en deux secondes
  basculer(p, cap, vite = false) { const S = this.S; if (!S) return null; this.arreter(); const n = this.finir(this.proch || this.lancer()); this.proch = null; const un = S.ciel.material.uniforms; this.n++; this.att = 3; S.amb = this.amb = n.amb; this.vieux = { rt: S.ciel.userData.rt, env: S.env }; S.ciel.userData.rt = n.rt; S.env = n.env; this.F = { cap, p: p.clone(), L0: this.L, L1: this.cible(n.amb), t: 0, d: vite ? .001 : 2.2, mi: false }; un.t2.value = n.rt.texture; this.orienter(un, 'y2', cap); if (vite) this.fondre(1); return n.amb; }
  fondre(dt) { const F = this.F, un = this.S.ciel.material.uniforms; F.t += dt; const k = doux(borne(F.t / F.d, 0, 1)); un.m.value = k; const l = {}; for (const c in F.L0) l[c] = F.L0[c].clone().lerp(F.L1[c], k); this.L = l; this.poser(); if (this.mat && !F.mi) this.mat.un.vis.value = 1 - Math.min(1, k * 2); if (k >= .5 && !F.mi) { F.mi = true; this.reflets(F.cap); this.matiere(this.amb, F.p, F.cap); if (this.S.lent) for (const x of this.S.lent) x.value = this.S.ciel.userData.rt.texture; } if (F.mi) this.mat.un.vis.value = Math.min(1, k * 2 - 1); if (k >= 1) this.arreter(); }
  arreter() { const F = this.F; if (!F) return; if (!F.mi) { F.t = F.d; F.mi = true; this.reflets(F.cap); this.matiere(this.amb, F.p, F.cap, 1); if (this.S.lent) for (const x of this.S.lent) x.value = this.S.ciel.userData.rt.texture; } const un = this.S.ciel.material.uniforms; un.t.value = un.t2.value; un.y.value = un.y2.value; un.m.value = 0; this.mat.un.vis.value = 1; this.L = F.L1; this.poser(); this.vieux.rt.dispose(); this.vieux.env.dispose(); this.vieux = this.F = null; }
  oublier(S) { if (this.S !== S) return; this.arreter(); if (this.mat) { this.mat.jeter(); this.mat = null; } this.S = null; }
  // une image : on prépare le prochain décor en douce
  avancer(dt) { this.t += dt; if (this.F) this.fondre(dt); if (this.mat) this.mat.maj(dt, this.t); this.att -= dt; if (this.att > 0 || !this.S || this.F) return; const p = this.proch || this.lancer(); if (p.i < 96) this.tuile(p); else p.env ??= this.pmrem.fromCubemap(p.rt.texture); }
}
