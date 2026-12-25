// Ciel, soleils, trou noir, planètes et anneaux.
import * as THREE from '../lib/three.module.min.js';
import { cuire, BRUIT, CIEL, COULEUR, NORMALE, NUAGES } from './cuisson.js';
const C = h => new THREE.Color(h), V = (x, y, z) => new THREE.Vector3(x, y, z);
const u = v => ({ value: v });
export const ECHELLE = 1.9, ECART = 2.5; // taille des planètes, distance entre elles

export async function faireCiel(rendu, sys, taille, souffle) {
  const rt = await cuire(rendu, CIEL, { ca: u(C(sys.ciel.a)), cb: u(C(sys.ciel.b)), cc: u(C(sys.ciel.c)), graine: u(sys.ciel.graine) }, taille, souffle);
  const mat = new THREE.ShaderMaterial({ side: THREE.BackSide, depthWrite: false, depthTest: false, uniforms: { t: u(rt.texture), vie: u(0) },
    vertexShader: 'varying vec3 d; void main(){ d=position; vec4 p=projectionMatrix*mat4(mat3(viewMatrix))*vec4(position,1.); gl_Position=p.xyww; }',
    fragmentShader: 'varying vec3 d; uniform samplerCube t; uniform float vie; void main(){ vec3 c=textureCube(t,normalize(d)).rgb; c*=c; gl_FragColor=vec4(c*(.75+.35*vie),1.); }' });
  const m = new THREE.Mesh(new THREE.BoxGeometry(2, 2, 2), mat); m.frustumCulled = false; m.renderOrder = -10;
  m.userData.rt = rt; return m;
}

export function faireSoleil(s) {
  const g = new THREE.Group(), un = { vie: u(0), temps: u(0), mort: u(C(s.mort)), vif: u(C(s.vif)) };
  const boule = new THREE.Mesh(new THREE.SphereGeometry(s.r, 64, 48), new THREE.ShaderMaterial({ uniforms: un,
    vertexShader: 'varying vec3 p,n,v; void main(){ p=normalize(position); n=normalize(mat3(modelMatrix)*normal); vec4 w=modelMatrix*vec4(position,1.); v=normalize(cameraPosition-w.xyz); gl_Position=projectionMatrix*viewMatrix*w; }',
    fragmentShader: `precision highp float; varying vec3 p,n,v; uniform float vie,temps; uniform vec3 mort,vif; ${BRUIT}
    void main(){ vec3 q=p*3.2+vec3(0.,temps*.03,0.); float a=fbm(q+fbm(q*2.+temps*.05,4)*1.6,6)+.5, f=crete(q*1.7+temps*.02,5); float m=clamp(dot(n,v),0.,1.);
      vec3 vieux=mort*(.25+1.5*pow(f,2.5))+vec3(1.,.35,.1)*pow(f,7.)*2.; vec3 neuf=vif*(1.6+1.6*a)+vec3(1.,.9,.7)*pow(f,3.)*1.6; vec3 c=mix(vieux*1.6,neuf*.95,vie); c*=.55+.6*pow(m,.5); gl_FragColor=vec4(c,1.); }` }));
  g.add(boule); g.userData = { un, boule, r: s.r }; return g;
}

// Le trou noir : la lumière est vraiment courbée, pas à pas, et le disque se voit au-dessus et en dessous.
export function faireTrou(s, ciel) {
  const un = { t: u(ciel), temps: u(0), centre: u(V(0, 0, 0)), rs: u(s.r * .5), vie: u(0) };
  const m = new THREE.Mesh(new THREE.PlaneGeometry(1, 1), new THREE.ShaderMaterial({ uniforms: un, transparent: true, depthWrite: false,
    vertexShader: `uniform vec3 centre; uniform float rs; varying vec3 w; void main(){ vec3 a=normalize(cameraPosition-centre); vec3 x=normalize(cross(vec3(0.,1.,.001),a)),y=cross(a,x); w=centre+(x*position.x+y*position.y)*rs*34.; gl_Position=projectionMatrix*viewMatrix*vec4(w,1.); }`,
    fragmentShader: `precision highp float; varying vec3 w; uniform samplerCube t; uniform vec3 centre; uniform float rs,temps,vie; ${BRUIT}
    void main(){ vec3 o=(cameraPosition-centre)/rs, d=normalize(w-cameraPosition); float bord=length(w-centre)/rs; float saut=max(0.,-dot(o,d)-17.); o+=d*saut; mat3 R=mat3(.94,.34,0.,-.34,.94,0.,0.,0.,1.); o=R*o; vec3 v=R*d; vec3 c=vec3(0.); float reste=1.; vec3 hv=cross(o,v); float h2=dot(hv,hv); bool pris=false;
      for(int i=0;i<70;i++){ float r=length(o); if(r<1.){pris=true;break;} if(r>19.&&dot(o,v)>0.)break; float pas=clamp(r*.13,.05,1.6); vec3 a=-1.5*h2*o/pow(r,5.); v+=a*pas; vec3 n=o+v*pas;
        if(o.y*n.y<0.){ vec3 k=mix(o,n,o.y/(o.y-n.y)); float q=length(k); if(q>2.4&&q<11.){ float an=atan(k.z,k.x); float tour=temps*3./pow(q,1.5); vec3 z=vec3(cos(an-tour)*q,q*1.5,sin(an-tour)*q); float f=.35+1.1*crete(z*vec3(.45,2.4,.45),5); float bd=smoothstep(2.4,3.3,q)*smoothstep(11.,5.,q); float dop=1.+.75*dot(normalize(vec3(-k.z,0.,k.x)),-normalize(v)); vec3 te=mix(vec3(1.,.28,.08),vec3(1.,.9,.75),smoothstep(7.5,2.6,q)); float al=clamp(bd*f*.9,0.,1.); c+=reste*te*f*bd*.95*dop*dop; reste*=1.-al*.8; } }
        o=n; }
      if(!pris){ vec3 s=textureCube(t,normalize(v*R)).rgb; c+=reste*s*s; } float al=smoothstep(16.,11.,bord); gl_FragColor=vec4(c,al); }` }));
  m.frustumCulled = false; m.renderOrder = -5; m.userData.un = un; return m;
}

export async function fairePlanete(rendu, p, taille, bruit2, souffle) {
  const r = p.r * ECHELLE, un = { type: u(p.type), graine: u(p.graine), relief: u({ 0: .09, 1: .13, 2: 0, 3: .08, 4: .1, 5: .1, 6: .16 }[p.type]), c0: u(C(p.c[0])), c1: u(C(p.c[1])), c2: u(C(p.c[2])), c3: u(C(p.c[3])) };
  const col = await cuire(rendu, COULEUR, un, taille, souffle), nor = await cuire(rendu, NORMALE, un, taille, souffle), nua = p.nuages ? await cuire(rendu, NUAGES, { graine: u(p.graine) }, taille >> 1, souffle) : null;
  const g = new THREE.Group(); g.position.set(...p.pos).multiplyScalar(ECART);
  const soleil = g.position.clone().negate().normalize(), air = C(p.air || 0);
  const com = { centre: u(g.position), R: u(r), soleil: u(soleil), lum: u(C(0xffffff)), force: u(.8), air: u(air), aAir: u(p.air ? 1 : 0), temps: u(0) };
  const sol = new THREE.Mesh(new THREE.SphereGeometry(r, 160, 100), new THREE.ShaderMaterial({ uniforms: { ...com, tc: u(col.texture), tn: u(nor.texture), tu: u(nua ? nua.texture : null), grain: u(bruit2), lueur: u(C(p.lueur)), nuages: u(p.nuages), type: u(p.type) },
    defines: nua ? { NUAGE: 1 } : {},
    vertexShader: 'varying vec3 d,w; void main(){ d=normalize(position); vec4 q=modelMatrix*vec4(position,1.); w=q.xyz; gl_Position=projectionMatrix*viewMatrix*q; }',
    fragmentShader: `precision highp float; varying vec3 d,w; uniform samplerCube tc,tn,tu; uniform sampler2D grain; uniform vec3 soleil,lum,air,lueur; uniform float force,aAir,nuages,R,temps; uniform int type;
    vec3 tourne(vec3 p,float a){ float c=cos(a),s=sin(a); return vec3(c*p.x+s*p.z,p.y,c*p.z-s*p.x); }
    void main(){ vec3 n=normalize(d); vec4 k=textureCube(tc,n); vec3 c=k.rgb*k.rgb; vec4 m=textureCube(tn,n); vec3 nn=normalize(m.xyz*2.-1.); vec3 v=normalize(cameraPosition-w); float dist=length(cameraPosition-w);
      vec3 an=abs(n); vec2 q=an.y>an.x&&an.y>an.z?n.xz:an.x>an.z?n.yz:n.xy; float g=texture2D(grain,q*26.).r*.6+texture2D(grain,q*97.).r*.4; c*=mix(1.,.55+.9*g,smoothstep(R*2.2,R*.25,dist)*(type==2?.12:.8));
      bool mer=type==0&&k.a<.415; if(mer) nn=normalize(n+(vec3(texture2D(grain,q*60.+temps*.004).rg,texture2D(grain,q*51.-temps*.003).r)-.5)*.10);
      float j=dot(nn,soleil), J=dot(n,soleil); float jour=smoothstep(-.06,.5,j)*smoothstep(-.12,.12,J); vec3 couchant=mix(vec3(1.,.42,.18),vec3(1.),smoothstep(-.02,.42,J));
      float ombre=0.,nu=0.;
      #ifdef NUAGE
      vec3 dn=tourne(n,temps*.0016); float s0=1.-nuages; nu=smoothstep(s0-.03,s0+.24,textureCube(tu,dn).r); ombre=smoothstep(s0-.02,s0+.26,textureCube(tu,normalize(dn+tourne(soleil-n*J,temps*.0016)*.012)).r);
      #endif
      vec3 L=lum*couchant*force; vec3 r=c*(L*jour*2.5*(1.-ombre*.6)+air*.03+.006);
      if(mer){ vec3 h=normalize(v+soleil); r+=L*pow(max(0.,dot(nn,h)),130.)*3.5*(1.-nu)*step(0.,J); r+=air*.10*pow(1.-max(0.,dot(n,v)),4.)*jour; }
      float nuit=type==0?smoothstep(.12,-.12,J):type==4?mix(.35,1.,smoothstep(.3,-.1,J)):1.; r+=lueur*m.a*nuit*(type==0?1.5:type==1?3.2:2.2)*(1.-nu*.8);
      float relief=.65+.7*clamp(nu-.35*ombre+.3,0.,1.); r=mix(r,vec3(1.)*L*smoothstep(-.12,.45,J)*1.5*relief+air*.012,nu*.93);
      float rase=1.-max(0.,dot(n,v)); r=mix(r,air*L*smoothstep(-.2,.35,J)*1.35,aAir*clamp(pow(rase,3.2)*.95+.05,0.,1.)); gl_FragColor=vec4(r,1.); }` }));
  g.add(sol);
  if (p.air) g.add(new THREE.Mesh(new THREE.SphereGeometry(r * 1.06, 96, 64), new THREE.ShaderMaterial({ side: THREE.BackSide, transparent: true, depthWrite: false, blending: THREE.CustomBlending, blendSrc: THREE.OneFactor, blendDst: THREE.OneMinusSrcAlphaFactor, uniforms: com,
    vertexShader: 'varying vec3 w; void main(){ vec4 q=modelMatrix*vec4(position,1.); w=q.xyz; gl_Position=projectionMatrix*viewMatrix*q; }',
    fragmentShader: `precision highp float; varying vec3 w; uniform vec3 centre,soleil,lum,air; uniform float R,force; void main(){ vec3 o=cameraPosition-centre,d=normalize(w-cameraPosition); float t=max(0.,-dot(o,d)); vec3 p=o+d*t; float b=length(p); float h=clamp((b-R)/(R*.06),0.,1.); float dens=pow(1.-h,3.2); float J=dot(normalize(p),soleil); float jour=smoothstep(-.28,.3,J);
      float vers=max(0.,dot(d,soleil)); vec3 c=mix(vec3(1.,.4,.16),mix(air,vec3(1.),pow(1.-h,8.)*.55),smoothstep(-.12,.25,J)); c+=vec3(1.,.72,.42)*pow(vers,24.)*2.6; c*=lum*force*jour*dens*1.9; gl_FragColor=vec4(c,clamp(dens*jour*.8,0.,1.)); }` })));
  let an = null;
  if (p.anneaux) {
    an = new THREE.Mesh(new THREE.RingGeometry(r * 1.32, r * 2.25, 200, 1), new THREE.ShaderMaterial({ side: THREE.DoubleSide, transparent: true, depthWrite: false, uniforms: { ...com, c: u(C(p.anneaux)), g: u(p.graine) },
      vertexShader: 'varying vec3 w; void main(){ vec4 q=modelMatrix*vec4(position,1.); w=q.xyz; gl_Position=projectionMatrix*viewMatrix*q; }',
      fragmentShader: `precision highp float; varying vec3 w; uniform vec3 centre,soleil,lum,c; uniform float R,force,g; float h(float x){ return fract(sin(x*91.7+g)*4375.5); } float b(float x){ float i=floor(x),f=x-i; return mix(h(i),h(i+1.),f*f*(3.-2.*f)); }
      void main(){ vec3 p=w-centre; float r=length(p)/R; float a=b(r*28.)*.45+b(r*90.)*.35+b(r*310.)*.2; a=smoothstep(.22,.85,a)*smoothstep(1.32,1.4,r)*smoothstep(2.25,2.1,r)*(1.-.92*smoothstep(.02,.005,abs(r-1.86))); float s=dot(p,soleil); float o=length(p-soleil*s)/R; float om=s<0.?smoothstep(.96,1.03,o):1.; vec3 d=normalize(w-cameraPosition); float tr=1.+2.2*pow(max(0.,dot(d,soleil)),10.);
        float pres=smoothstep(20.,260.,length(w-cameraPosition)); gl_FragColor=vec4(c*lum*force*om*tr*(.55+.6*b(r*47.))+c*.012,a*.86*pres); }` }));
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
