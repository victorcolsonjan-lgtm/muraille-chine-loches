// Le passage : une porte de lumière s'ouvre, on plonge dans un tunnel de membranes percées, on ressort dans une lueur dorée.
import * as THREE from '../lib/three.module.min.js';
const BRUIT = `precision highp float; float h(vec2 q){ q=fract(q*vec2(123.34,456.21)); q+=dot(q,q+45.32); return fract(q.x*q.y); }
float n2(vec2 p){ vec2 i=floor(p),f=fract(p); f=f*f*(3.-2.*f); return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+vec2(1,1)),f.x),f.y); }
float fb(vec2 p){ float s=0.,a=.5; for(int i=0;i<4;i++){ s+=a*n2(p); p=p*2.03+7.1; a*=.5; } return s; }`;
// le tunnel ondule ; il passe toujours par le vaisseau
const VS = `varying vec3 p; varying float z; uniform float t,tord; vec2 axe(float d){ return vec2(sin(d*.0042+t*.55)+.5*sin(d*.0091-t*.4),cos(d*.0035-t*.47)+.45*sin(d*.0083+t*.33)); }
void main(){ p=position; z=position.z; float d=max(0.,-z-30.), k=tord*d*d/(d+420.)*.17; vec3 q=position; q.xy+=(axe(d)-axe(0.)*.6)*k; gl_Position=projectionMatrix*modelViewMatrix*vec4(q,1.); }`;
export class Hyper {
  constructor(sc, petit) {
    this.un = { t: { value: 0 }, a: { value: 0 }, w: { value: 0 }, tord: { value: 1 }, c: { value: new THREE.Color(.03, .36, .8) }, b: { value: new THREE.Color(.9, .33, .05) } }; this.g = new THREE.Group(); this.g.visible = false;
    const couche = (r, nb, long, seuil, sombre, plein, ordre) => { const m = new THREE.Mesh(new THREE.CylinderGeometry(r, r, 1500, petit ? 40 : 64, petit ? 50 : 90, true).rotateX(Math.PI / 2).translate(0, 0, -680), new THREE.ShaderMaterial({ side: THREE.DoubleSide, transparent: true, depthWrite: plein, uniforms: this.un, vertexShader: VS, fragmentShader: BRUIT + `varying vec3 p; varying float z; uniform float t,a,w; uniform vec3 c,b;
      const float N=${nb.toFixed(1)};
      void main(){ float an=atan(p.y,p.x)/6.28318+.5; vec2 cr=vec2(cos(an*6.28318),sin(an*6.28318)); vec2 q=vec2(an*N,(z-t*430.)/${long.toFixed(1)}); q.x+=q.y*.35; q.y+=.22*sin(an*6.28318*2.+z*.004); vec2 i=floor(q),f=q-i; float s=0.;
        for(int y=-1;y<=1;y++) for(int x=-1;x<=1;x++){ vec2 o=vec2(x,y),k=i+o; k.x-=0.; float bx=mod(k.x,N); vec2 g=vec2(bx,k.y); vec2 e=o+.5+.5*(vec2(h(g),h(g+17.3))-.5)-f; float gr=.75+.7*h(g+5.7); s+=exp(-13.*length(e*vec2(1.,.92))/gr); }
        float d=-log(s)/13.; float mur=smoothstep(${seuil.toFixed(2)},${(seuil + .035).toFixed(3)},d), rive=exp(-max(0.,d-${seuil.toFixed(2)})*9.), loin=smoothstep(120.,1150.,-z); vec3 lum=mix(c,b,w)+w*(1.-w)*vec3(2.6,2.1,1.7), clair=lum*1.05;
        float pli=fb(cr*2.2+vec2(0.,q.y*2.4)); float voile=pow(max(0.,sin(d*26.+pli*5.)),6.)*.12;
        vec3 paroi=lum*(${sombre.toFixed(3)}+.05*pli+voile*rive)+clair*rive*rive*${plein ? '.3' : '.22'};
        vec3 trou=${plein ? 'mix(lum*.55,lum*1.35+vec3(.04,.13,.12),smoothstep(.36,.12,d))*(.8+.35*n2(cr*2.6+vec2(t,q.y*1.7)))' : 'vec3(0.)'};
        vec3 col=mix(trou,paroi,mur); col=mix(col,lum*.95+vec3(.03,.09,.08),loin*loin*.85); float o=${plein ? '1.' : 'max(mur,loin)'}; gl_FragColor=vec4(col,o*a); }` })); m.frustumCulled = false; m.renderOrder = ordre; this.g.add(m); return m; };
    couche(74, 6, 150, .36, .1, true, -6); if (!petit) couche(52, 5, 120, .4, .035, false, -5); couche(33, 4, 105, .43, .012, false, -4);
    const bout = new THREE.Mesh(new THREE.CircleGeometry(420, 40).translate(0, 0, -1425), new THREE.ShaderMaterial({ transparent: true, depthWrite: true, uniforms: this.un, vertexShader: 'varying vec3 p; void main(){ p=position; gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.); }', fragmentShader: 'precision highp float; varying vec3 p; uniform float a,w; uniform vec3 c,b; void main(){ vec3 l=mix(c,b,w)+w*(1.-w)*vec3(2.6,2.1,1.7); gl_FragColor=vec4(l+vec3(.04,.11,.1),a); }' })); bout.frustumCulled = false; bout.renderOrder = -7; this.g.add(bout); sc.add(this.g);
    // la porte : un anneau de foudre et de brume qui tourne, un puits sombre, une lueur au fond
    this.up = { t: this.un.t, c: this.un.c, o: { value: 0 } }; this.porte = new THREE.Mesh(new THREE.PlaneGeometry(2, 2), new THREE.ShaderMaterial({ side: THREE.DoubleSide, transparent: true, depthWrite: false, uniforms: this.up, vertexShader: 'varying vec2 u; void main(){ u=position.xy; gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.); }', fragmentShader: BRUIT + `varying vec2 u; uniform float t,o; uniform vec3 c;
      void main(){ float r=length(u),an=atan(u.y,u.x); if(r>1.) discard; vec3 cl=c*1.1+vec3(0.,.09,.05); float sp=an+2.6*(1.-r)+t*1.1; vec2 cs=vec2(cos(sp),sin(sp)); float f=fb(cs*2.6+vec2(r*5.-t*1.3,t*.3)), f2=fb(cs*5.+vec2(-r*7.+t*1.7,3.)); float R=.5+.05*(f-.5)*2.;
        float anneau=exp(-abs(r-R)*(r<R?15.:7.))*(.45+1.5*f), bras=smoothstep(1.,.45,r)*pow(f,2.2)*1.5*smoothstep(.36,.56,r), eclair=pow(1.-abs(f2*2.-1.),16.)*smoothstep(.95,.5,r)*smoothstep(.34,.5,r);
        float puits=smoothstep(R-.01,R-.09,r), coeur=exp(-pow(length(u*vec2(1.,1.35))/.17,2.)), cercles=pow(max(0.,sin(26.*r-t*5.+f*4.)),8.)*puits*.16;
        vec3 col=cl*anneau*1.25+(cl+vec3(.25))*eclair*1.5+c*bras+puits*(c*.05+cercles*c)+(cl+vec3(.02,.12,.1))*coeur*1.1; float al=clamp(anneau*1.3+bras+eclair+puits*.97,0.,1.)*smoothstep(1.,.82,r); gl_FragColor=vec4(col,al*o); }` })); this.porte.visible = false; this.porte.renderOrder = 3; sc.add(this.porte);
  }
  // la teinte du secteur nuance le bleu, sans jamais l'éteindre
  teinter(r, v, b) { const m = Math.max(r, v, b, .001); this.un.c.value.setRGB(r / m, v / m, b / m).multiplyScalar(.75).lerp(new THREE.Color(0, .4, .8), .8); }
  // o : ouverture de 0 à 1
  ouvrir(o, p, q, r) { this.porte.visible = o > .003; if (!this.porte.visible) return; this.up.o.value = Math.min(1, o * 1.4); this.porte.position.copy(p); this.porte.quaternion.copy(q); this.porte.scale.setScalar(r * (.12 + .88 * o)); }
  // a : 0 rien, 1 le tunnel cache tout ; w : lueur dorée de la sortie
  montrer(a, dt, p, q, w = 0) { this.g.visible = a > .003; this.un.a.value = a; this.un.w.value = w; this.un.t.value = (this.un.t.value + dt) % 600; if (a <= .003 && !p) this.porte.visible = false; if (this.g.visible && p) { this.g.position.copy(p); this.g.quaternion.copy(q); } }
}
