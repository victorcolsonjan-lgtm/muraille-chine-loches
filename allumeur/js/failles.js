// Les failles temporelles : une sphère où l'espace se replie. On y voit un autre ciel ; les flottes en sortent, puis elle se referme.
import * as THREE from '../lib/three.module.min.js';
import { BRUIT } from './cuisson.js';
const V = (x = 0, y = 0, z = 0) => new THREE.Vector3(x, y, z), u = v => ({ value: v }), doux = t => t * t * (3 - 2 * t), b01 = v => Math.max(0, Math.min(1, v));
const VS = 'uniform vec3 centre; uniform float R; varying vec2 k; varying vec3 w; void main(){ vec3 a=normalize(cameraPosition-centre); vec3 x=normalize(cross(vec3(0.,1.,.001),a)),y=cross(a,x); k=position.xy*3.; w=centre+(x*k.x+y*k.y)*R; gl_Position=projectionMatrix*viewMatrix*vec4(w,1.); }';
const FS = `precision highp float; varying vec2 k; varying vec3 w; uniform samplerCube ciel; uniform vec3 centre,teinte; uniform float ouv,temps,cap,onde,graine; ${BRUIT}
vec3 tourneY(vec3 v,float a){ float c=cos(a),s=sin(a); return vec3(c*v.x-s*v.z,v.y,s*v.x+c*v.z); }
vec3 vu(vec3 d){ vec3 s=textureCube(ciel,tourneY(d,cap)).rgb; return s*s; }
void main(){ vec3 a=normalize(cameraPosition-centre),x=normalize(cross(vec3(0.,1.,.001),a)),y=cross(a,x),v=normalize(w-cameraPosition); float r=length(k)/max(ouv,.001), an=atan(k.y,k.x);
  float f=gn(vec3(cos(an)*2.4,sin(an)*2.4,temps*1.9+graine))*.5+gn(vec3(cos(an)*7.,sin(an)*7.,temps*3.1+graine))*.24; float bord=r-1.-f*.16;
  vec3 c=vec3(0.); float al=0.;
  if(bord<0.){ // dedans : l'autre côté, replié comme dans une bille de verre et entraîné par un tourbillon
    float q=clamp(r,0.,1.),z=sqrt(1.-q*q); float to=2.6*(1.-q)*(1.-q)+temps*.35; float ca=cos(to),sa=sin(to); vec2 e=mat2(ca,-sa,sa,ca)*k/max(ouv,.001); vec3 n=normalize(x*e.x+y*e.y+a*max(z,.05)); vec3 d=reflect(v,n); c=vu(normalize(d*vec3(1.,-1.,1.)))*2.4*(.5+teinte*.8);
    float l=log(max(q,.02)); float bras=pow(max(0.,sin(an*3.+l*5.-temps*4.+gn(vec3(e*3.,temps))*2.)),3.); c+=teinte*bras*q*q*1.1; c+=mix(teinte,vec3(1.),.6)*exp(-q*q*26.)*(1.6+.5*sin(temps*9.)); al=1.; }
  else { // dehors : le ciel se courbe autour du bord
    float g=exp(-bord*2.4)*lisse(2.0,1.1,r); vec3 o=normalize(x*k.x+y*k.y); c=vu(normalize(v-o*.75*exp(-bord*2.)))*.95; al=g*.9; }
  float an1=exp(-abs(bord)*32.),an2=exp(-abs(bord)*6.5); c+=mix(teinte,vec3(1.),.7)*an1*2.1+teinte*an2*.7; al=max(al,clamp(an1+an2*.55,0.,1.));
  float fil=pow(max(0.,1.-abs(gn(vec3(k*2.6/max(ouv,.001),temps*2.6+graine)))*7.),5.)*lisse(1.75,1.,r)*step(1.,r); c+=mix(teinte,vec3(1.),.5)*fil*2.4; al=max(al,fil);
  if(onde>0.&&onde<1.){ float o=length(k)-onde*2.9, t=exp(-abs(o)*(18.-10.*onde))*(1.-onde)*(1.-onde); c+=mix(teinte,vec3(1.),.4)*t*2.2; al=max(al,t); }
  al*=lisse(3.,2.5,length(k)); gl_FragColor=vec4(c,al*b0); }`.replace('uniform float ouv', 'uniform float b0,ouv');
export class Failles {
  constructor(sc, petit) {
    this.max = petit ? 3 : 6; this.l = []; const geo = new THREE.PlaneGeometry(2, 2);
    this.libres = Array.from({ length: this.max }, () => { const un = { centre: u(V()), R: u(1), ciel: u(null), teinte: u(new THREE.Color()), ouv: u(0), temps: u(0), cap: u(0), onde: u(0), graine: u(Math.random() * 90), b0: u(1) }, m = new THREE.Mesh(geo, new THREE.ShaderMaterial({ transparent: true, depthWrite: false, uniforms: un, vertexShader: VS, fragmentShader: FS })); m.frustumCulled = false; m.visible = false; m.renderOrder = -2; sc.add(m); return m; });
  }
  // o : { p, r, c (couleur), d (durée ouverte), quand(phase) }
  ouvrir(o) { const m = this.libres.pop(); if (!m) return null; const un = m.material.uniforms, f = { m, un, t: 0, d: o.d ?? 1.6, r: o.r || 60, p: o.p.clone(), sort: o.sort, fin: o.fin }; un.centre.value.copy(f.p); un.R.value = f.r; un.teinte.value.set(o.c ?? 0x5aa8ff); un.ouv.value = 0; m.visible = true; this.l.push(f); return f; }
  avancer(dt, ciel) { for (let i = this.l.length - 1; i >= 0; i--) { const f = this.l[i]; f.t += dt; const A = .42, F = .5, t = f.t, un = f.un; let o = t < A ? doux(t / A) * (1 + .22 * Math.sin(t / A * Math.PI)) : t < A + f.d ? 1 + .035 * Math.sin(t * 11) : 1 - doux(b01((t - A - f.d) / F)); un.ouv.value = Math.max(.001, o); un.temps.value += dt; un.onde.value = t > A + f.d + F * .6 ? b01((t - A - f.d - F * .6) / .8) : b01((t - A * .7) / .8); if (ciel) { un.ciel.value = ciel.tex; un.cap.value = ciel.cap; } if (f.sort && t > A) { f.sort(); f.sort = null; } if (t > A + f.d + F * .6 + .8) this.fermer(i); } }
  fermer(i) { const f = this.l.splice(i, 1)[0]; f.m.visible = false; if (f.fin) f.fin(); this.libres.push(f.m); }
  vider() { while (this.l.length) this.fermer(0); }
  // un point est-il encore de l'autre côté ? (les vaisseaux ne se voient qu'une fois sortis)
}
