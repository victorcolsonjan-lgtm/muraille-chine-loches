// Ciel, soleils, trou noir, planètes et anneaux.
import * as THREE from '../lib/three.module.min.js';
import { cuire, BRUIT, LISSE, CIEL, COULEUR, NORMALE, NUAGES } from './cuisson.js';
const C = h => new THREE.Color(h), V = (x, y, z) => new THREE.Vector3(x, y, z);
const u = v => ({ value: v });
export const ECHELLE = 1.9, ECART = 2.5; // taille des planètes, distance entre elles

const leger = matchMedia('(pointer:coarse)').matches || location.search.includes('petit'); // téléphone : calculs allégés
export async function faireCiel(rendu, sys, taille, souffle) {
  const rt = await cuire(rendu, CIEL, { ca: u(C(sys.ciel.a)), cb: u(C(sys.ciel.b)), cc: u(C(sys.ciel.c)), graine: u(sys.ciel.graine) }, taille, souffle);
  const mat = new THREE.ShaderMaterial({ side: THREE.BackSide, depthWrite: false, depthTest: false, uniforms: { t: u(rt.texture), vie: u(0) },
    vertexShader: 'varying vec3 d; void main(){ d=position; vec4 p=projectionMatrix*mat4(mat3(viewMatrix))*vec4(position,1.); gl_Position=p.xyww; }',
    fragmentShader: 'varying vec3 d; uniform samplerCube t; uniform float vie; void main(){ vec3 c=textureCube(t,normalize(d)).rgb; c*=c; gl_FragColor=vec4(c*(.62+.3*vie),1.); }' });
  const m = new THREE.Mesh(new THREE.BoxGeometry(2, 2, 2), mat); m.frustumCulled = false; m.renderOrder = -10;
  m.userData.rt = rt; return m;
}

export function faireSoleil(s) {
  const g = new THREE.Group(), un = { vie: u(0), temps: u(0), mort: u(C(s.mort)), vif: u(C(s.vif)) };
  const boule = new THREE.Mesh(new THREE.SphereGeometry(s.r, 64, 48), new THREE.ShaderMaterial({ uniforms: un,
    vertexShader: 'varying vec3 p,n,v; void main(){ p=normalize(position); n=normalize(mat3(modelMatrix)*normal); vec4 w=modelMatrix*vec4(position,1.); v=normalize(cameraPosition-w.xyz); gl_Position=projectionMatrix*viewMatrix*w; }',
    fragmentShader: `precision highp float; varying vec3 p,n,v; uniform float vie,temps; uniform vec3 mort,vif; ${BRUIT}
    void main(){ vec3 q=p*3.2+vec3(0.,temps*.03,0.); float a=fbm(q+fbm(q*2.+temps*.05,4)*1.6,6)+.5, f=crete(q*1.7+temps*.02,5); float m=clamp(dot(n,v),0.,1.);
      vec3 vieux=mort*(.25+1.5*pow(f,2.5))+vec3(1.,.35,.1)*pow(f,7.)*2.; float gr=fbm(p*26.+temps*.12,4)+.5, ta=lisse(.30,.44,fbm(p*2.1+vec3(temps*.004),5)+.5); vec3 prof=vif*vif*vec3(1.,.62,.36); vec3 chaud=mix(vif,vec3(1.,.96,.88),.55); vec3 neuf=mix(mix(vif,prof,.35)*1.1,chaud*3.1,pow(m,.6))*(.80+.34*(gr-.5)+.30*(a-.5))*(.62+.38*ta)+chaud*pow(f,6.)*.7*(1.15-m); vec3 c=mix(vieux*1.6,neuf+vif*pow(1.-m,4.)*1.5,vie); c*=mix(.55+.6*pow(m,.5),1.,vie); gl_FragColor=vec4(c,1.); }` }));
  // la couronne : des filaments qui bougent autour du disque
  const cour = new THREE.Mesh(new THREE.PlaneGeometry(2, 2), new THREE.ShaderMaterial({ uniforms: { ...un, r: u(s.r) }, transparent: true, depthWrite: false, blending: THREE.AdditiveBlending,
    vertexShader: 'uniform float r; varying vec2 k; void main(){ k=position.xy*3.4; vec3 o=(modelMatrix*vec4(0.,0.,0.,1.)).xyz,a=normalize(cameraPosition-o),x=normalize(cross(vec3(0.,1.,.001),a)),y=cross(a,x); gl_Position=projectionMatrix*viewMatrix*vec4(o+(x*k.x+y*k.y)*r,1.); }',
    fragmentShader: `precision highp float; varying vec2 k; uniform float vie,temps; uniform vec3 mort,vif; ${BRUIT} void main(){ float q=length(k); if(q<.9||q>3.4)discard; vec2 d=k/q; float f=crete(vec3(d*2.2,q*.35-temps*.03),4), fin=crete(vec3(d*8.,q*.5-temps*.05),4); float e=q-1.; float a=exp(-e*7.)*1.5+exp(-e*1.7)*(.16+1.05*f*f+.35*fin*f); a*=lisse(3.4,2.2,q)*lisse(.94,1.0,q); vec3 c=mix(mort*1.4+vec3(.25,.05,0.),mix(vif,vec3(1.),exp(-e*7.)*.6),vie); gl_FragColor=vec4(c*a*(.35+.75*vie),1.); }` })); cour.frustumCulled = false; g.add(cour);
  g.add(boule); g.userData = { un, boule, r: s.r }; return g;
}

// Le trou noir : la lumière est vraiment courbée, pas à pas, et le disque se voit au-dessus et en dessous.
export function faireTrou(s, ciel, vu) { // vu : direction d'où on le regarde, pour pencher le disque
  const R = new THREE.Matrix3().set(.94, .34, 0, -.34, .94, 0, 0, 0, 1); if (vu) { const d = V().crossVectors(V(0, 1, 0), vu).normalize(), h = V().crossVectors(vu, d), n = vu.clone().multiplyScalar(.4).addScaledVector(h, .84).addScaledVector(d, -.36).normalize(), x = V().crossVectors(n, vu).normalize(), z = V().crossVectors(x, n); R.set(x.x, x.y, x.z, n.x, n.y, n.z, z.x, z.y, z.z); }
  const un = { t: u(ciel), y: u(0), temps: u(0), centre: u(V(0, 0, 0)), rs: u(s.r * .5), vie: u(0), R: u(R) };
  const m = new THREE.Mesh(new THREE.PlaneGeometry(1, 1), new THREE.ShaderMaterial({ uniforms: un, transparent: true, depthWrite: false, defines: leger ? { PAS: 44, FIN: '.2' } : { PAS: 70, FIN: '.13' },
    vertexShader: `uniform vec3 centre; uniform float rs; varying vec3 w; void main(){ vec3 a=normalize(cameraPosition-centre); vec3 x=normalize(cross(vec3(0.,1.,.001),a)),y=cross(a,x); w=centre+(x*position.x+y*position.y)*rs*34.; gl_Position=projectionMatrix*viewMatrix*vec4(w,1.); }`,
    fragmentShader: `precision highp float; varying vec3 w; uniform samplerCube t; uniform vec3 centre; uniform float rs,temps,vie,y; uniform mat3 R; vec3 tourneY(vec3 v,float a){ float c=cos(a),s=sin(a); return vec3(c*v.x-s*v.z,v.y,s*v.x+c*v.z); } ${BRUIT}
    void main(){ vec3 o=(cameraPosition-centre)/rs, d=normalize(w-cameraPosition); float bord=length(w-centre)/rs; float saut=max(0.,-dot(o,d)-17.); o+=d*saut; o=R*o; vec3 v=R*d; vec3 c=vec3(0.); float reste=1.; vec3 hv=cross(o,v); float h2=dot(hv,hv); bool pris=false;
      for(int i=0;i<PAS;i++){ float r=length(o); if(r<1.){pris=true;break;} if(r>19.&&dot(o,v)>0.)break; float pas=clamp(r*FIN,.05,1.6); vec3 a=-1.5*h2*o/pow(r,5.); v+=a*pas; vec3 n=o+v*pas;
        if(o.y*n.y<0.){ vec3 k=mix(o,n,o.y/(o.y-n.y)); float q=length(k); if(q>2.4&&q<11.){ float an=atan(k.z,k.x); float tour=temps*3./pow(q,1.5); vec3 z=vec3(cos(an-tour)*q,q*1.5,sin(an-tour)*q); float f=.35+1.1*crete(z*vec3(.45,2.4,.45),${leger ? 3 : 5}); float bd=lisse(2.4,3.3,q)*lisse(11.,5.,q); float dop=1.+.75*dot(normalize(vec3(-k.z,0.,k.x)),-normalize(v)); vec3 te=mix(vec3(1.,.28,.08),vec3(1.,.9,.75),lisse(7.5,2.6,q)); float al=clamp(bd*f*1.1,0.,1.); c+=reste*te*f*f*bd*.62*dop*dop; reste*=1.-al*.8; } }
        o=n; }
      if(!pris){ vec3 s=textureCube(t,tourneY(normalize(v*R),y)).rgb; c+=reste*s*s; } float al=lisse(14.5,10.,bord); gl_FragColor=vec4(c,al); }` }));
  m.frustumCulled = false; m.renderOrder = -5; m.userData.un = un; return m;
}

export async function fairePlanete(rendu, p, taille, bruit2, souffle) {
  const r = p.r * ECHELLE, un = { type: u(p.type), graine: u(p.graine), relief: u({ 0: .09, 1: .1, 2: 0, 3: .08, 4: .1, 5: .1, 6: .1, 7: .15, 8: .05 }[p.type]), bio: u(p.bio || 0), c0: u(C(p.c[0])), c1: u(C(p.c[1])), c2: u(C(p.c[2])), c3: u(C(p.c[3])) };
  const col = await cuire(rendu, COULEUR, un, taille, souffle), nor = await cuire(rendu, NORMALE, un, taille, souffle), nua = p.nuages ? await cuire(rendu, NUAGES, { graine: u(p.graine) }, taille >> 1, souffle) : null;
  const g = new THREE.Group(); g.position.set(...p.pos).multiplyScalar(ECART);
  const soleil = g.position.clone().negate().normalize(), air = C(p.air || 0);
  const com = { centre: u(g.position), R: u(r), soleil: u(soleil), lum: u(C(0xffffff)), force: u(.8), air: u(air), aAir: u(p.air ? 1 : 0), temps: u(0), appoint: u(V(0, 1, 0)) };
  const sol = new THREE.Mesh(new THREE.SphereGeometry(r, 160, 100), new THREE.ShaderMaterial({ uniforms: { ...com, tc: u(col.texture), tn: u(nor.texture), tu: u(nua ? nua.texture : null), grain: u(bruit2), bio: u(p.bio || 0), foudre: u(p.foudre || 0), cn: u(C(p.brume || 0xffffff)), lueur: u(C(p.lueur)), nuages: u(p.nuages), type: u(p.type) },
    defines: nua ? { NUAGE: 1 } : {},
    vertexShader: 'varying vec3 d,w; void main(){ d=normalize(position); vec4 q=modelMatrix*vec4(position,1.); w=q.xyz; gl_Position=projectionMatrix*viewMatrix*q; }',
    fragmentShader: `precision highp float; ${LISSE} varying vec3 d,w; uniform samplerCube tc,tn,tu; uniform sampler2D grain; uniform vec3 soleil,lum,air,lueur,appoint; uniform vec3 cn; uniform float force,aAir,nuages,R,temps,bio,foudre; uniform int type; float hz(vec3 p){ p=fract(p*.1031); p+=dot(p,p.zyx+31.32); return fract((p.x+p.y)*p.z); }
    float carre2(float x){ return x*x; } vec3 tourne(vec3 p,float a){ float c=cos(a),s=sin(a); return vec3(c*p.x+s*p.z,p.y,c*p.z-s*p.x); }
    void main(){ vec3 n=normalize(d); vec4 k=textureCube(tc,n); vec3 c=k.rgb*k.rgb; c/=1.+1.5*dot(c,vec3(.3,.5,.2)); /* les sols clairs ne brûlent plus */ vec4 m=textureCube(tn,n); vec3 nn=normalize(m.xyz*2.-1.); vec3 v=normalize(cameraPosition-w); float dist=length(cameraPosition-w);
      vec3 an=abs(n); vec2 q=an.y>an.x&&an.y>an.z?n.xz:an.x>an.z?n.yz:n.xy; float g=texture2D(grain,q*26.).r*.6+texture2D(grain,q*97.).r*.4; c*=mix(1.,.55+.9*g,lisse(R*2.2,R*.25,dist)*(type==2?.12:.8));
      bool mer=type==0&&k.a<.415; if(mer) nn=normalize(n+(vec3(texture2D(grain,q*60.+temps*.004).rg,texture2D(grain,q*51.-temps*.003).r)-.5)*.05);
      float j=dot(nn,soleil), J=dot(n,soleil); float jour=lisse(-.06,.5,j)*lisse(-.12,.12,J); vec3 couchant=mix(vec3(1.,.42,.18),vec3(1.),lisse(-.02,.42,J));
      float ombre=0.,nu=0.;
      #ifdef NUAGE
      vec3 dn=tourne(n,temps*.0016); float s0=1.-nuages; nu=lisse(s0-.03,s0+.24,textureCube(tu,dn).r); ombre=lisse(s0-.02,s0+.26,textureCube(tu,normalize(dn+tourne(soleil-n*J,temps*.0016)*.012)).r);
      #endif
      vec3 L=lum*couchant*force; float ap=max(0.,dot(nn,appoint)*.85+.15)*(1.-jour*.7); vec3 AP=vec3(.62,.74,1.)*ap; vec3 r=c*(L*jour*2.15*(1.-ombre*.72)+AP*.8*(1.-ombre*.5)+air*.05+.01);
      if(mer){ vec3 h=normalize(v+soleil); r+=L*pow(max(0.,dot(nn,h)),220.)*2.*(1.-nu)*step(0.,J); r+=air*.10*pow(1.-max(0.,dot(n,v)),4.)*jour; }
      float nuit=type==0?lisse(.12,-.12,J):type==4?mix(.35,1.,lisse(.3,-.1,J)):1.; vec3 LU=lueur; float el=type==0?1.5:type==1?3.2:2.2;
      if(type==1){ float o=texture2D(grain,q*5.+vec2(temps*.0021,-temps*.0013)).r*texture2D(grain,q*11.-temps*.0017).r; el*=.65+1.5*o; LU=mix(lueur,vec3(1.,.72,.28),clamp(m.a*o*1.6,0.,1.)); }
      if(mer&&bio>0.){ LU=mix(vec3(.02,.55,1.),vec3(.12,1.,.72),texture2D(grain,q*3.+.3).r); nuit=mix(.16,1.,lisse(.35,-.1,J)); el=2.6*(.7+.6*sin(temps*.35+q.x*40.+q.y*23.)*.5+.3); }
      if(type==7){ vec3 h=normalize(v+soleil); float sp=pow(max(0.,dot(nn,h)),46.)+pow(max(0.,dot(nn,h)),420.)*5.; r*=.72; r+=L*sp*1.8*step(-.05,J)*(1.-nu); vec3 iris=.5+.5*cos(6.283*(dot(nn,v)*2.2+vec3(0.,.33,.67))); r=mix(r,r*iris*1.9,.55)+c*iris*(L*jour*.45+.10); nuit=mix(.4,1.,lisse(.3,-.1,J)); el=2.1; }
      if(type==8){ vec3 h=normalize(v+soleil); r+=L*c*pow(max(0.,dot(nn,h)),18.)*3.*step(0.,J); nuit=mix(.4,1.,lisse(.25,-.1,J)); el=2.3; }
      r+=LU*m.a*nuit*el*(1.-nu*.8);
      if(type==3){ float la=abs(n.y),lo=atan(n.z,n.x); float on=texture2D(grain,vec2(lo*.9,temps*.003)).r; float bd=exp(-carre2((la-.78-on*.10)/.035)); float st=.35+.65*texture2D(grain,vec2(lo*9.,la*.7+temps*.01)).r; r+=mix(vec3(.1,1.,.55),vec3(.45,.35,1.),lisse(.8,.9,la))*bd*st*lisse(.25,-.25,J)*1.5; }
      float relief=.65+.7*clamp(nu-.35*ombre+.3,0.,1.); r=mix(r,cn*(L*lisse(-.12,.45,J)*1.5*relief+AP*.32*relief)+air*.02,nu*.9);
      if(foudre>0.){ for(int k=0;k<3;k++){ float tk=floor(temps*(1.3+float(k)*.37)+float(k)*7.3),fk=fract(temps*(1.3+float(k)*.37)+float(k)*7.3); vec3 o=normalize(vec3(hz(vec3(tk,1.,float(k))),hz(vec3(tk,5.,float(k)))*.8+.1,hz(vec3(tk,9.,float(k))))*2.-1.); if(dot(o,v)<0.)o=normalize(o+v*1.2); float a=max(0.,1.-length(n-o)/.30); float cl=exp(-fk*7.)*(.6+.4*step(.5,fract(fk*9.))); float tx=texture2D(grain,q*7.+tk*.13).r; r+=mix(vec3(.75,.85,1.),cn,.35)*foudre*cl*a*a*(.25+1.9*tx*tx)*2.4*(type==2?1.:.35+nu); } }
      float rase=1.-max(0.,dot(n,v)); vec3 ciel=mix(air,vec3(dot(air,vec3(.33))),.28); r=mix(r,(ciel*L*lisse(-.2,.35,J)+ciel*.08)*.95,aAir*clamp(pow(rase,3.6)*.8+.05,0.,1.)); gl_FragColor=vec4(r,1.); }` }));
  g.add(sol);
  if (p.air) g.add(new THREE.Mesh(new THREE.SphereGeometry(r * 1.06, 96, 64), new THREE.ShaderMaterial({ side: THREE.BackSide, transparent: true, depthWrite: false, blending: THREE.CustomBlending, blendSrc: THREE.OneFactor, blendDst: THREE.OneMinusSrcAlphaFactor, uniforms: com,
    vertexShader: 'varying vec3 w; void main(){ vec4 q=modelMatrix*vec4(position,1.); w=q.xyz; gl_Position=projectionMatrix*viewMatrix*q; }',
    fragmentShader: `precision highp float; ${LISSE} varying vec3 w; uniform vec3 centre,soleil,lum,air; uniform float R,force; void main(){ vec3 o=cameraPosition-centre,d=normalize(w-cameraPosition); float t=max(0.,-dot(o,d)); vec3 p=o+d*t; float b=length(p); float h=clamp((b-R)/(R*.06),0.,1.); float dens=pow(1.-h,3.2); float J=dot(normalize(p),soleil); float jour=max(.07,lisse(-.28,.3,J));
      float vers=max(0.,dot(d,soleil)); vec3 c=mix(mix(air*1.2,vec3(1.,.4,.16),lisse(-.45,-.1,J)),mix(air,vec3(1.),pow(1.-h,8.)*.55),lisse(-.12,.25,J)); c+=vec3(1.,.72,.42)*pow(vers,24.)*2.6; c=mix(c,vec3(dot(c,vec3(.33))),.22); c*=lum*force*jour*dens*1.25; gl_FragColor=vec4(c,clamp(dens*jour*.8,0.,1.)); }` })));
  let an = null;
  if (p.anneaux) {
    an = new THREE.Mesh(new THREE.RingGeometry(r * 1.32, r * 2.25, 200, 1), new THREE.ShaderMaterial({ side: THREE.DoubleSide, transparent: true, depthWrite: false, uniforms: { ...com, c: u(C(p.anneaux)), g: u(p.graine) },
      vertexShader: 'varying vec3 w; void main(){ vec4 q=modelMatrix*vec4(position,1.); w=q.xyz; gl_Position=projectionMatrix*viewMatrix*q; }',
      fragmentShader: `precision highp float; ${LISSE} varying vec3 w; uniform vec3 centre,soleil,lum,c; uniform float R,force,g; float h(float x){ return fract(sin(x*91.7+g)*4375.5); } float b(float x){ float i=floor(x),f=x-i; return mix(h(i),h(i+1.),f*f*(3.-2.*f)); }
      void main(){ vec3 p=w-centre; float r=length(p)/R; float a=b(r*28.)*.45+b(r*90.)*.35+b(r*310.)*.2; a=lisse(.22,.85,a)*lisse(1.32,1.4,r)*lisse(2.25,2.1,r)*(1.-.92*lisse(.02,.005,abs(r-1.86))); float s=dot(p,soleil); float o=length(p-soleil*s)/R; float om=s<0.?lisse(.96,1.03,o):1.; vec3 d=normalize(w-cameraPosition); float tr=1.+2.2*pow(max(0.,dot(d,soleil)),10.);
        float pres=lisse(20.,260.,length(w-cameraPosition)); gl_FragColor=vec4(c*lum*force*om*tr*(.55+.6*b(r*47.))+c*.12,a*.86*pres); }` }));
    an.rotation.set(-Math.PI / 2 + .32, .18, 0); g.add(an);
  }
  g.userData = { p, r, com, sol, anneau: an, soleil, rts: [col, nor, nua].filter(Boolean) };
  return g;
}

// petite image de bruit qui se répète, pour le grain des sols
export function grain(n = 256) {
  const a = new Float32Array(n * n * 2), h = (x, y, s) => { const q = Math.sin(x * 127.1 + y * 311.7 + s * 74.7) * 43758.5453; return q - Math.floor(q); };
  for (let k = 0; k < 2; k++) for (let o = 0, f = 8, m = .5; o < 5; o++, f *= 2, m *= .55) for (let j = 0; j < n; j++) for (let i = 0; i < n; i++) {
    const x = i / n * f, y = j / n * f, X = x | 0, Y = y | 0, e = x - X, g = y - Y, s = e * e * (3 - 2 * e), t = g * g * (3 - 2 * g), q = o * 13 + k * 99;
    a[(j * n + i) * 2 + k] += m * ((h(X, Y, q) * (1 - s) + h((X + 1) % f, Y, q) * s) * (1 - t) + (h(X, (Y + 1) % f, q) * (1 - s) + h((X + 1) % f, (Y + 1) % f, q) * s) * t);
  }
  const d = new Uint8Array(n * n * 4); for (let i = 0; i < n * n; i++) { d[i * 4] = Math.min(255, a[i * 2] * 225); d[i * 4 + 1] = Math.min(255, a[i * 2 + 1] * 225); d[i * 4 + 3] = 255; }
  const t = new THREE.DataTexture(d, n, n); t.wrapS = t.wrapT = THREE.RepeatWrapping; t.minFilter = THREE.LinearMipmapLinearFilter; t.magFilter = THREE.LinearFilter; t.generateMipmaps = true; t.needsUpdate = true; return t;
}

// une étoile minuscule qui balaie l'espace de deux faisceaux
export function fairePulsar(r) {
  const g = new THREE.Group(), axe = new THREE.Group(); g.add(new THREE.Mesh(new THREE.SphereGeometry(r, 32, 24), new THREE.MeshBasicMaterial({ color: new THREE.Color(.8, .92, 1).multiplyScalar(6) })));
  for (const s of [1, -1]) { const c = new THREE.CylinderGeometry(r * 7, r * .5, r * 60, 32, 1, true); c.translate(0, r * 30, 0); const m = new THREE.Mesh(c, new THREE.ShaderMaterial({ transparent: true, depthWrite: false, side: THREE.DoubleSide, blending: THREE.AdditiveBlending, vertexShader: 'varying float k; varying vec3 n,v; void main(){ k=uv.y; vec4 w=modelViewMatrix*vec4(position,1.); n=normalMatrix*normal; v=-w.xyz; gl_Position=projectionMatrix*w; }', fragmentShader: 'varying float k; varying vec3 n,v; void main(){ float f=abs(dot(normalize(n),normalize(v))); float a=max(0.,1.-k); gl_FragColor=vec4(vec3(.35,.62,1.)*a*a*f*f*1.3,1.); }' })); m.rotation.z = s > 0 ? 0 : Math.PI; axe.add(m); }
  axe.rotation.z = .5; g.add(axe); g.userData.axe = axe; return g;
}
