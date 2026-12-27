// L'étage cinéma : ombres de contact, rayons du soleil, reflets d'objectif, flou de vitesse ; puis couleurs, grain et bords sombres.
import * as THREE from '../lib/three.module.min.js';
import { Pass, FullScreenQuad } from '../lib/Pass.js';
const u = value => ({ value }), VS = 'varying vec2 v; void main(){ v=uv; gl_Position=vec4(position.xy,0.,1.); }';
const PROF = `uniform sampler2D tc; uniform highp sampler2D tp; uniform vec2 tan2, bords, soleil; uniform float vu, pied, ratio; varying vec2 v;
  float loin(vec2 p){ float d=texture2D(tp,p).r; return bords.x*bords.y/(bords.y-d*(bords.y-bords.x)); }`;
export class Cinema extends Pass {
  constructor(petit) {
    super(); this.petit = petit; this.riche = true; this.demi = new THREE.WebGLRenderTarget(4, 4, { type: THREE.HalfFloatType, depthBuffer: false });
    this.un = { tc: u(null), tp: u(null), td: u(null), tan2: u(new THREE.Vector2(1, 1)), bords: u(new THREE.Vector2(.1, 100)), soleil: u(new THREE.Vector2()), vu: u(0), pied: u(0), ratio: u(2), vite: u(0), pas: u(new THREE.Vector2()), teinte: u(new THREE.Color(1, .85, .65)), riche: u(1), sol: u(0), monde: u(new THREE.Matrix4()), lp: u([0, 1, 2, 3].map(() => new THREE.Vector4())), lc: u([0, 1, 2, 3].map(() => new THREE.Vector3())), air: u(0) };
    const N = petit ? 7 : 14, R = petit ? 12 : 28;
    // demi-définition : a = ombre de contact, rgb = rayons
    this.q1 = new FullScreenQuad(new THREE.ShaderMaterial({ uniforms: this.un, vertexShader: VS, depthTest: false, depthWrite: false, fragmentShader: `precision highp float; ${PROF} uniform float sol, air; uniform mat4 monde; uniform vec4 lp[4]; uniform vec3 lc[4]; float gr(vec2 p){ vec2 i=floor(p),f=fract(p); f=f*f*(3.-2.*f); vec4 a=fract(sin(vec4(dot(i,vec2(127.1,311.7)),dot(i+vec2(1,0),vec2(127.1,311.7)),dot(i+vec2(0,1),vec2(127.1,311.7)),dot(i+vec2(1,1),vec2(127.1,311.7))))*43758.5); return mix(mix(a.x,a.y,f.x),mix(a.z,a.w,f.x),f.y); }
      vec3 lieu(vec2 p){ float z=loin(p); return vec3((p*2.-1.)*tan2*z,z); }
      void main(){ float br=fract(52.9829189*fract(dot(gl_FragCoord.xy,vec2(.06711056,.00583715)))); vec3 P=lieu(v); float ao=1., fin=pied>.5?160.:7000.;
        if(P.z<fin){ vec3 n=normalize(cross(dFdy(P),dFdx(P))); if(n.z>0.) n=-n; float r=pied>.5?min(.75,P.z*.22):P.z*.05, s=0.; float e=r/(P.z*tan2.y*2.);
          for(int i=0;i<${N};i++){ float k=(float(i)+br)/float(${N}), a=(float(i)*2.399963+br*6.2831853); vec2 p=v+vec2(cos(a)/ratio,sin(a))*e*sqrt(k); vec3 w=lieu(p)-P; float l=dot(w,w); s+=max(0.,dot(w,n)-.03*r-.0018*P.z)*max(0.,1.-l/(r*r))/(l+.0004*r)*r; }
          ao=clamp(1.-s*1.35/float(${N}),0.,1.); ao=mix(ao,1.,smoothstep(fin*.4,fin,P.z)); }
        vec3 c=vec3(0.); if(vu>.01){ vec2 d=(soleil-v)*.82/float(${R}), p=v+d*br; float k=1.; for(int i=0;i<${R};i++){ if(p.x>0.&&p.x<1.&&p.y>0.&&p.y<1.){ vec3 q=texture2D(tc,p).rgb; float l=max(q.r,max(q.g,q.b)); if(l>=0.&&l<6e4) c+=q/max(l,.001)*min(max(l-1.15,0.),2.2)*k*smoothstep(.28,.08,length((p-soleil)*vec2(ratio,1.)*.75)); } k*=${petit ? '.9' : '.955'}; p+=d; } c*=vu*${petit ? '.09' : '.042'}; }
        // le sol des vaisseaux est ciré : il renvoie l'image de ce qui est devant, plus net dans les zones humides
        if(sol>.5&&P.z<40.){ vec3 W=(monde*vec4(P.xy,-P.z,1.)).xyz, U=(vec4(0.,1.,0.,0.)*monde).xyz; if(abs(W.y)<.09&&dot(normalize(vec3(P.xy,-P.z)),U)<-.02){ vec3 E=normalize(vec3(P.xy,-P.z)); float eau=smoothstep(.42,.72,gr(W.xz*.55)*.65+gr(W.xz*1.9)*.35); vec3 nU=normalize(U+(vec3(gr(W.xz*9.),gr(W.xz*9.+31.),gr(W.xz*9.+77.))-.5)*mix(.07,.012,eau)); vec3 R=reflect(E,nU); float t=.12+.1*br, pas=.14; vec3 tr=vec3(0.); float k=0.;
          for(int i=0;i<${petit ? 16 : 34};i++){ vec3 q=vec3(P.xy,-P.z)+R*t; if(q.z>-.05) break; vec2 p=q.xy/(-q.z*tan2)*.5+.5; if(p.x<0.||p.x>1.||p.y<0.||p.y>1.) break; float e=-q.z-loin(p); if(e>0.&&e<pas*1.6+.12){ vec2 b=smoothstep(vec2(0.),vec2(.09),p)*smoothstep(vec2(0.),vec2(.09),1.-p); tr=min(texture2D(tc,p).rgb,vec3(3.)); k=b.x*b.y*exp(-t*.09); break; } pas*=${petit ? '1.24' : '1.11'}; t+=pas; }
          float fr=pow(1.-max(0.,dot(-E,U)),3.); c+=tr*k*(.10+.62*fr)*mix(.5,1.15,eau)*smoothstep(40.,24.,P.z); } }
        // l'air des salles prend la lumière : halo doux autour de chaque lampe, arrêté par ce qui est devant
        if(air>.001){ vec3 E=normalize(vec3(P.xy,-P.z)); float D=min(length(P),45.); for(int i=0;i<4;i++){ if(lp[i].w<=0.) continue; float b=dot(lp[i].xyz,E), h=sqrt(max(dot(lp[i].xyz,lp[i].xyz)-b*b,.16)); c+=lc[i]*(atan((D-b)/h)+atan(b/h))/h*air; } }
        gl_FragColor=vec4(c,ao); }` }));
    this.q2 = new FullScreenQuad(new THREE.ShaderMaterial({ uniforms: this.un, vertexShader: VS, depthTest: false, depthWrite: false, fragmentShader: `precision highp float; ${PROF} uniform sampler2D td; uniform vec2 pas; uniform float vite, riche; uniform vec3 teinte;
      float disque(vec2 p,vec2 c,float r){ return smoothstep(r,r*.55,length((p-c)*vec2(ratio,1.))); }
      void main(){ vec3 c=texture2D(tc,v).rgb; if(!(c.r+c.g+c.b>=0.&&c.r+c.g+c.b<2e5)) c=vec3(0.); float z=loin(v);
        if(vite>.01){ vec2 d=(vec2(.5,.52)-v)*vite*.085*smoothstep(.12,.7,length(v-.5)); if(z>45.||pied>.5){ vec3 s=c; float w=1.; for(int i=1;i<7;i++){ vec2 p=v+d*float(i)/6.; float q=pied>.5?1.:step(45.,loin(p)); s+=texture2D(tc,p).rgb*q; w+=q; } c=s/w; } }
        if(riche>.5){ vec3 ray=vec3(0.); float ao=0., W=0.; for(int j=0;j<2;j++) for(int i=0;i<2;i++){ vec2 p=v+(vec2(float(i),float(j))*2.-1.)*pas; vec4 q=texture2D(td,p); float w=1./(.02+abs(loin(p)-z)/z); ray+=q.rgb*.25; ao+=q.a*w; W+=w; } ao/=W; float cl=max(c.r,max(c.g,c.b)); ao=mix(ao,1.,smoothstep(.9,2.,cl)); c*=mix(vec3(ao),vec3(1.),vec3(.1,.13,.17)); c+=ray; }
        if(vu>.01){ float o=0.; for(int i=0;i<5;i++){ float a=float(i)*1.2566; vec2 p=soleil+vec2(cos(a)/ratio,sin(a))*.012; vec3 q=texture2D(tc,clamp(p,.001,.999)).rgb; o+=smoothstep(1.2,2.4,max(q.r,max(q.g,q.b)))*.2; } o*=vu*smoothstep(-.02,.03,min(min(soleil.x,1.-soleil.x),min(soleil.y,1.-soleil.y)));
          if(o>.01){ vec2 g=vec2(.5)-soleil, f=(v-soleil)*vec2(ratio,1.); c+=teinte*o*(.32*exp(-abs(f.y)*95.)*exp(-abs(f.x)*2.1)+.05*exp(-length(f)*3.));
            c+=o*(vec3(.05,.09,.14)*disque(v,soleil+g*1.35,.05)+vec3(.10,.05,.03)*disque(v,soleil+g*1.7,.028)+vec3(.03,.07,.05)*disque(v,soleil+g*2.15,.085)); } }
        { float h=max(c.r,max(c.g,c.b)); if(h>1.4) c*=(1.4+(h-1.4)*2.2/(h+.8))/h; } // une lumière trop forte éclaire, elle n'efface pas l'image
        gl_FragColor=vec4(c,1.); }` }));
    this.D = new THREE.Vector3();
  }
  setSize(w, h) { this.demi.setSize(Math.max(1, w >> 1), Math.max(1, h >> 1)); this.un.pas.value.set(1.1 / w, 1.1 / h); this.un.ratio.value = w / h; }
  // soleil : une direction (pied) ou un lieu ; fort : 0 le cache ; vite : 0 à 1
  regler(cam, { soleil, direction, fort = 1, pied = false, sol = false, vite = 0, teinte }) {
    const U = this.un, D = this.D; U.pied.value = pied ? 1 : 0; U.sol.value = sol ? 1 : 0; cam.updateMatrixWorld(); U.monde.value.copy(cam.matrixWorld); U.vite.value += (vite - U.vite.value) * .12; const t = Math.tan(cam.fov * Math.PI / 360); U.tan2.value.set(t * cam.aspect, t); U.bords.value.set(cam.near, cam.far); if (teinte) U.teinte.value.copy(teinte); let vu = 0;
    if (fort > 0 && (soleil || direction)) { cam.updateMatrixWorld(); if (direction) D.copy(direction).multiplyScalar(100).add(cam.position); else D.copy(soleil); D.applyMatrix4(cam.matrixWorldInverse); if (D.z < 0) { D.applyMatrix4(cam.projectionMatrix); U.soleil.value.set(D.x * .5 + .5, D.y * .5 + .5); const b = Math.max(Math.abs(D.x), Math.abs(D.y)); vu = fort * Math.max(0, Math.min(1, (1.35 - b) / .35)); } }
    U.vu.value = vu; U.air.value = 0;
  }
  // lampes : des PointLight, dans la salle où l'on se trouve
  brume(cam, lampes, k) {
    const U = this.un; U.air.value = k; for (let i = 0; i < 4; i++) { const l = lampes[i], q = U.lp.value[i]; if (!l || l.intensity <= 0 || !l.visible) { q.w = 0; continue; } const p = this.D.copy(l.position).applyMatrix4(cam.matrixWorldInverse); q.set(p.x, p.y, p.z, 1); U.lc.value[i].set(l.color.r, l.color.g, l.color.b).multiplyScalar(Math.min(l.intensity, 90)); }
  }
  render(rendu, ecrit, lit) {
    const U = this.un; U.tc.value = lit.texture; U.tp.value = lit.depthTexture; const riche = this.riche && !this.sans; U.riche.value = riche ? 1 : 0; U.td.value = this.demi.texture; const a = rendu.autoClear; rendu.autoClear = false;
    if (riche) { U.td.value = null; rendu.setRenderTarget(this.demi); this.q1.render(rendu); U.td.value = this.demi.texture; }
    rendu.setRenderTarget(this.renderToScreen ? null : ecrit); this.q2.render(rendu); rendu.autoClear = a;
  }
}
// dernière touche, posée sur la passe de sortie
export function finition(s) {
  const m = s.material; Object.assign(s.uniforms, { fT: u(0), fMal: u(0) }); m.uniforms = s.uniforms; const avant = m.fragmentShader;
  m.fragmentShader = m.fragmentShader.replace('uniform vec2 pas;', 'uniform vec2 pas; uniform float fT, fMal;').replace('vec4 o = texture2D(tDiffuse, vUv);', 'vec2 fq = vUv - .5; float fr = dot(fq, fq); vec4 o = texture2D(tDiffuse, vUv); { vec2 k = fq * fr * (.006 + .035 * fMal); o.r = texture2D(tDiffuse, vUv + k).r; o.b = texture2D(tDiffuse, vUv - k).b; }');
  const i = m.fragmentShader.lastIndexOf('}'); m.fragmentShader = m.fragmentShader.slice(0, i) + `{ vec3 c = gl_FragColor.rgb; float l = dot(c, vec3(.299, .587, .114)); c = mix(vec3(l), c, 1.12); c = mix(c, c * c * (3. - 2. * c), .14); c += vec3(-.010, .002, .016) * (1. - smoothstep(0., .45, l)) + vec3(.014, .005, -.010) * smoothstep(.5, 1., l); c *= 1. - 1.5 * fr * fr;
    float g = fract(sin(dot(floor(gl_FragCoord.xy) + fract(fT) * 97., vec2(12.9898, 78.233))) * 43758.5453) - .5; c += g * .022 * (1. - l * .7); gl_FragColor.rgb = c; } }`;
  if (m.fragmentShader === avant || !/fMal\)/.test(m.fragmentShader)) console.warn('finition non posée'); return s;
}
