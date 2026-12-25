// L'hyperespace : un couloir de lumière autour du vaisseau, le temps d'un saut.
import * as THREE from '../lib/three.module.min.js';
export class Hyper {
  constructor(sc) {
    this.un = { t: { value: 0 }, a: { value: 0 }, c: { value: new THREE.Color(.12, .42, 1.5) } };
    const vs = 'varying vec3 p; void main(){ p=position; gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.); }', m = fs => new THREE.ShaderMaterial({ side: THREE.DoubleSide, transparent: true, depthWrite: true, uniforms: this.un, vertexShader: vs, fragmentShader: 'precision highp float; varying vec3 p; uniform float t,a; uniform vec3 c; float h(vec2 q){ return fract(sin(dot(q,vec2(41.3,289.1)))*43758.5453); }' + fs });
    // des traits qui filent, en trois couches de finesse
    const tube = new THREE.Mesh(new THREE.CylinderGeometry(46, 46, 1500, 64, 1, true).rotateX(Math.PI / 2).translate(0, 0, -690), m(`
      float couche(float an,float z,float n,float l,float v){ float k=floor(an*n), r=h(vec2(k,n)); float q=z/l+t*v*(.7+.6*r)+r*37.; float g=h(vec2(k,floor(q))), f=fract(q), x=abs(fract(an*n)-.5)*2.; return step(.66,g)*smoothstep(0.,.12,f)*smoothstep(1.,.35,f)*(1.-x*x)*g; }
      void main(){ float an=atan(p.y,p.x)/6.28318+.5, z=-p.z+t*0.; an=fract(an+z*.00012+t*.02); float s=couche(an,p.z,90.,260.,7.)+couche(an,p.z,170.,170.,10.)*.8+couche(an,p.z,46.,420.,5.)*.6; float loin=smoothstep(60.,1250.,-p.z);
        vec3 col=c*(.02+.16*loin)+mix(c,vec3(1.),.3*s*s)*s*(.62+1.5*loin)+vec3(.8,1.,1.4)*loin*loin*1.5; gl_FragColor=vec4(col,a); }`));
    const bout = new THREE.Mesh(new THREE.CircleGeometry(47, 48).translate(0, 0, -1430), m('void main(){ float r=length(p.xy)/46.; gl_FragColor=vec4(mix(vec3(3.2,3.4,3.8),c*1.4+vec3(1.4),r),a); }'));
    this.g = new THREE.Group(); this.g.add(tube, bout); this.g.visible = false; for (const o of [tube, bout]) { o.frustumCulled = false; o.renderOrder = -5; } sc.add(this.g);
  }
  // a : 0 rien, 1 le couloir cache tout
  montrer(a, dt, p, q) { this.g.visible = a > .003; this.un.a.value = a; this.un.t.value += dt; if (this.g.visible) { this.g.position.copy(p); this.g.quaternion.copy(q); } }
}
