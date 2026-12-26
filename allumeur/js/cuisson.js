// Cuisson : les ciels et les planètes sont calculés une fois par la carte graphique, dans des textures en cube.
import * as THREE from '../lib/three.module.min.js';
// lisse remplace smoothstep : le sens inversé (a > b) n'est pas garanti sur toutes les puces de téléphone
export const LISSE = 'float lisse(float a,float b,float x){ float t=clamp((x-a)/(b-a),0.,1.); return t*t*(3.-2.*t); }';
export const BRUIT = /* glsl */`${LISSE}

float carre(float x){ return x*x; }
vec3 h3(vec3 p){ p=fract(p*vec3(.1031,.1030,.0973)); p+=dot(p,p.yxz+33.33); return fract((p.xxy+p.yxx)*p.zyx)*2.-1.; }
float h1(vec3 p){ p=fract(p*.1031); p+=dot(p,p.zyx+31.32); return fract((p.x+p.y)*p.z); }
float gn(vec3 p){ vec3 i=floor(p),f=p-i,u=f*f*f*(f*(f*6.-15.)+10.);
  return mix(mix(mix(dot(h3(i),f),dot(h3(i+vec3(1,0,0)),f-vec3(1,0,0)),u.x),mix(dot(h3(i+vec3(0,1,0)),f-vec3(0,1,0)),dot(h3(i+vec3(1,1,0)),f-vec3(1,1,0)),u.x),u.y),
             mix(mix(dot(h3(i+vec3(0,0,1)),f-vec3(0,0,1)),dot(h3(i+vec3(1,0,1)),f-vec3(1,0,1)),u.x),mix(dot(h3(i+vec3(0,1,1)),f-vec3(0,1,1)),dot(h3(i+vec3(1,1,1)),f-vec3(1,1,1)),u.x),u.y),u.z); }
const mat3 M=mat3(0.,.8,.6,-.8,.36,-.48,-.6,-.48,.64);
float fbm(vec3 p,int n){ float s=0.,a=.5; for(int i=0;i<9;i++){ if(i>=n)break; s+=a*gn(p); p=M*p*2.03+7.1; a*=.5; } return s; }
float crete(vec3 p,int n){ float s=0.,a=.5,q=1.; for(int i=0;i<9;i++){ if(i>=n)break; float r=1.-abs(gn(p))*1.9; r*=r; s+=a*r*q; q=clamp(r*1.4,0.,1.); p=M*p*2.07+3.3; a*=.5; } return s; }
vec3 cellule(vec3 p){ vec3 i=floor(p),f=p-i; float a=9.,b=9.,id=0.; for(int x=-1;x<=1;x++)for(int y=-1;y<=1;y++)for(int z=-1;z<=1;z++){ vec3 g=vec3(x,y,z),o=h3(i+g)*.42+.5; float d=length(g+o-f); if(d<a){b=a;a=d;id=h1(i+g+3.);}else if(d<b)b=d; } return vec3(a,b,id); }
`;
export const FACES = `vec3 versFace(int f,vec2 s){ if(f==0)return vec3(1.,-s.y,-s.x); if(f==1)return vec3(-1.,-s.y,s.x); if(f==2)return vec3(s.x,1.,s.y); if(f==3)return vec3(s.x,-1.,-s.y); if(f==4)return vec3(s.x,-s.y,1.); return vec3(-s.x,-s.y,-1.); }`;
const cam = new THREE.OrthographicCamera(-1, 1, 1, -1, 0, 1), scene = new THREE.Scene(), quad = new THREE.Mesh(new THREE.PlaneGeometry(2, 2));
quad.frustumCulled = false; scene.add(quad);

export async function cuire(rendu, corps, uniformes, taille, souffle = null) {
  const rt = new THREE.WebGLCubeRenderTarget(taille, { generateMipmaps: true, minFilter: THREE.LinearMipmapLinearFilter, magFilter: THREE.LinearFilter, depthBuffer: false });
  const mat = new THREE.ShaderMaterial({ depthTest: false, depthWrite: false, blending: THREE.NoBlending, toneMapped: false, uniforms: { face: { value: 0 }, ...uniformes },
    vertexShader: 'varying vec2 s; void main(){ s=position.xy; gl_Position=vec4(position.xy,0.,1.); }',
    fragmentShader: `precision highp float; varying vec2 s; uniform int face; ${BRUIT}${FACES}${corps}\nvoid main(){ gl_FragColor=peindre(normalize(versFace(face,s))); }` });
  for (let f = 0; f < 6; f++) {
    quad.material = mat; mat.uniforms.face.value = f;
    rendu.setRenderTarget(rt, f); rendu.render(scene, cam);
    rendu.setRenderTarget(null);
    if (souffle) await souffle();
  }
  mat.dispose();
  return rt;
}
const leger = matchMedia('(pointer:coarse)').matches || location.search.includes('petit'); // téléphone : deux nappes de gaz au lieu de trois, un peu moins fines
export const CIEL = /* glsl */`
uniform vec3 ca,cb,cc; uniform float graine;
// le gaz : un seul champ de densité, relu un peu plus loin vers la lumière pour savoir quel flanc est éclairé
vec3 remous(vec3 p){ return vec3(fbm(p,3),fbm(p+4.7,3),fbm(p+9.1,3)); }
float gaz(vec3 p,vec3 w){ vec3 q=p+w; return fbm(q,${leger ? 6 : 7})+.5+.13*(crete(q*1.9+3.,${leger ? 3 : 5})-.35); }
// des étoiles en masse : petites et serrées dans la voie lactée, rares et colorées ailleurs
vec3 semis(vec3 d,float voie){ vec3 c=vec3(0.); for(int k=0;k<4;k++){ float e=k==0?60.:k==1?120.:k==2?210.:330.; vec3 g=d*e+float(k)*3.7,i=floor(g); float h=h1(i+float(k)*17.+graine); float seuil=(k==0?.990:k==1?.968:k==2?.93:.90)-voie*(k<2?.02:.16); if(h>seuil){ vec3 o=h3(i+5.)*.3+.5; float r=length(g-i-o),f=(h-seuil)/(1.-seuil),z=h1(i+9.); vec3 t=z<.18?vec3(1.,.55,.34):z<.45?vec3(1.,.84,.64):z<.75?vec3(1.,.97,.95):vec3(.62,.78,1.); c+=t*lisse(k==0?.17:k==1?.24:.36,0.,r)*(k==0?.5+5.5*pow(f,4.):k==1?.35+2.2*f*f*f:.12+.75*f*f); } } return c; }
// quelques galaxies minuscules, chacune penchée à sa façon
vec3 galaxies(vec3 d){ vec3 c=vec3(0.); vec3 g=d*6.5,i=floor(g); for(int x=0;x<2;x++)for(int y=0;y<2;y++)for(int z=0;z<2;z++){ vec3 q=i+vec3(x,y,z)-step(fract(g),vec3(.5)); float h=h1(q+graine*1.3); if(h<.86)continue; vec3 o=normalize(q+.5+h3(q+2.)*.25); if(dot(o,d)<.98)continue; vec3 X=normalize(cross(o,h3(q+7.)+.01)),Y=cross(o,X); vec2 p=vec2(dot(d,X),dot(d,Y)*(1.6+3.*h1(q+3.)))*(38.+60.*h1(q+4.)); float r=length(p); if(r>3.)continue; float a=atan(p.y,p.x),b=.5+.5*cos(a*2.-log(r+.05)*4.5); c+=(mix(cc,vec3(1.,.86,.7),.7)*exp(-r*r*7.)*1.1+mix(cb,vec3(.6,.75,1.),.6)*exp(-r*2.)*(.1+.5*b))*(.35+(h-.86)*4.); } return c; }
vec4 peindre(vec3 d){
  vec3 axe=normalize(vec3(sin(graine),1.2,cos(graine*1.7))),S=normalize(vec3(cos(graine*2.),.25,sin(graine*2.))); float bande=dot(d,axe);
  vec3 w=remous(d*2.9+graine+5.);
  // la voie lactée : une bande claire, un renflement chaud, des rivières de poussière qui la découpent
  float bo=bande+.10*w.x+.05*w.y,voie=exp(-carre(bo*3.4)),mince=exp(-carre(bo*8.)),bulbe=pow(max(0.,dot(d,normalize(S-axe*dot(S,axe)))),7.)*voie;
  float riv=lisse(.47,.70,fbm(d*3.3+w*1.1+axe*bande*9.,7)+.5)*exp(-carre((bo+.02)*6.)),gr=fbm(d*13.+w*3.,5)+.5;
  // le gaz : trois nappes l'une derrière l'autre, chacune éclairée de côté et faisant de l'ombre aux suivantes
  float place=lisse(.34,.68,fbm(d*1.05+graine*.7,4)+.5+.14*dot(d,S)+.13*dot(d,vec3(.32,.28,-.9))); vec3 T=normalize(S-d*dot(S,d)+1e-4); vec3 neb=vec3(0.); float reste=1.,n=0.;
  for(int k=0;k<${leger ? 2 : 3};k++){ float e=1.5+float(k)*.75; vec3 p=d*e+graine+float(k)*6.3,r=remous(p*.9)*(1.7-.3*float(k)); float a=gaz(p,r),b=gaz(p+T*.16,r); float de=lisse(.40,.98,a)*mix(.12,1.,place); float jour=clamp(.42+(a-b)*2.6,0.,1.); jour*=jour*1.35; float mi=exp(-max(0.,a-.5)*2.4);
    vec3 t=mix(ca*.55,mix(cb,cc,lisse(.35,1.05,jour+.25*float(2-k)*.5)),clamp(jour*1.25+.12,0.,1.)); neb+=reste*de*t*(.2+1.75*jour)*(.45+.55*mi)*(k==0?1.:.8); reste*=1.-de*.72; n=max(n,de); }
  vec3 c=ca*.014; float dens=1.-reste;
  vec3 lait=mix(mix(vec3(.72,.80,1.),cc,.3),vec3(1.,.83,.6),lisse(.1,.8,bulbe+mince*.3)); c+=lait*(voie*.09+mince*.24+bulbe*.42)*(.3+1.4*gr*gr);
  c*=1.-.88*riv; c=c*reste+neb;
  c+=mix(cc,vec3(1.),.35)*pow(max(0.,dot(d,S)),22.)*(.25+gr*.5)*reste;
  float cache=(1.-.8*riv)*reste; c+=(semis(d,voie*(1.-riv))+galaxies(d)*(1.-voie))*max(.12,cache);
  return vec4(sqrt(clamp(c*(.55+c*1.6)+vec3(.003,.004,.008),0.,1.)),1.);
}`;

const MONDE = /* glsl */`
uniform int type; uniform vec3 c0,c1,c2,c3; uniform float graine,relief;
float crateres(vec3 p){ float s=0.,e=2.1,a=1.; p+=vec3(gn(p*5.),gn(p*5.+7.),gn(p*5.+13.))*.05; for(int k=0;k<5;k++){ vec3 c=cellule(p*e+float(k)*9.); float t=.1+.34*c.z*c.z,q=c.x/t; float use=.35+.65*fract(c.z*7.3); s+=step(.35,fract(c.z*13.7))*use*a*(lisse(1.,.45,q)*-.9+lisse(.72,1.,q)*lisse(1.7,1.,q)*.55+lisse(.2,.0,q)*.35*step(.3,t)); e*=2.15; a*=.56; } return s; }
// falaises en strates, ravines creusées par l'érosion
float strates(float x,float n){ float i=floor(x*n),f=fract(x*n); return (i+lisse(.55,.95,f))/n; }
uniform float bio;
float dent(float x){ return abs(fract(x)-.5)*2.; }
// cristal : de grandes facettes planes, chacune penchée à sa façon
vec2 facettes(vec3 p,vec3 d){ vec3 w=vec3(gn(p*2.3),gn(p*2.3+4.),gn(p*2.3+8.))*.35; vec3 a=cellule(p*1.7+w),b=cellule(p*5.2+w*2.),c=cellule(p*13.); vec3 ta=normalize(h3(vec3(a.z*91.7,3.1,a.z*17.))),tb=normalize(h3(vec3(b.z*53.1,7.7,b.z*31.))),tc=normalize(h3(vec3(c.z*77.,1.7,c.z*13.)));
  float h=.1+.3*a.z+.34*dent(dot(ta,d)*3.1+a.z)+.16*dent(dot(tb,d)*9.+b.z)+.06*dent(dot(tc,d)*26.+c.z); return vec2(h*lisse(0.,.07,a.y-a.x)+.02,min((a.y-a.x)*1.,(b.y-b.x)*1.9)); }
// forteresse : des blindages emboîtés, une tranchée à l'équateur, des enceintes aux pôles
vec4 blinde(vec3 d){ vec3 a=abs(d); vec2 q=a.x>a.y&&a.x>a.z?d.yz/a.x:a.y>a.z?d.xz/a.y+3.:d.xy/a.z+7.; float h=.5,joint=1.,id=0.; float e=5.; for(int k=0;k<4;k++){ vec2 g=q*e+float(k)*1.7; float r=h1(vec3(floor(g.y)*3.1,float(k)+graine,1.)); g.x=g.x*(r>.5?.5:1.)+r*5.; vec2 i=floor(g),f=g-i; id=h1(vec3(i,float(k)*5.+graine)); float b=min(min(f.x,1.-f.x)*(r>.5?2.:1.),min(f.y,1.-f.y)); float am=k==0?.16:k==1?.11:k==2?.07:.035; h+=(id-.5)*am*2.*lisse(.0,.035,b); joint=min(joint,lisse(.0,.05,b)+float(k)*.12); e*=k==0?2.7:2.9; }
  float y=abs(d.y); float tr=lisse(.045,.036,y); h=mix(h,.12+.1*step(.5,fract(atan(d.z,d.x)*38.)),tr); float mur=0.; for(int k=0;k<3;k++){ float r=.70+float(k)*.09; mur=max(mur,lisse(.016,.009,abs(y-r))); } h=mix(h,.92,mur); return vec4(h,joint,id,tr); }
float haut(vec3 d){
  if(type==7) return clamp(facettes(d*2.+graine,d).x,0.,1.);
  if(type==8){ float n=fbm(d*2.4+graine,6); return clamp(blinde(d).x-lisse(.10,.24,n)*.42,0.,1.); }
  vec3 p=d*2.+graine; vec3 w=vec3(fbm(p*1.3,4),fbm(p*1.3+5.,4),fbm(p*1.3+9.,4));
  if(type==0){ float c=fbm(p*1.35+w*1.15,8)*1.3+.40; float m=crete(p*3.6+w*1.2,7); return clamp(max(.4,c+lisse(.45,.75,c)*(m-.25)*.75),0.,1.); }
  if(type==1){ float m=crete(p*2.7+w*1.1,8),k=fbm(p*1.1+w*.6,5); return clamp(.17+m*.72+k*.34-.22*lisse(.055,0.,abs(fbm(p*3.6+w*1.4,6))),0.,1.); }
  if(type==2) return 0.;
  if(type==3){ vec3 c=cellule(p*2.5+w*1.3),c2=cellule(p*7.+w*2.); float f=lisse(.0,.05+.07*c.z,c.y-c.x); return clamp(.17+.27*f*(.4+c.z)-.05*lisse(.05,0.,c2.y-c2.x)+crete(p*4.6+w,7)*.42*(.35+c.z*.65),0.,1.); }
  if(type==4){ float m=fbm(p*1.4+w*1.2,7)+.5; return clamp(pow(m,1.4)*.8+crete(p*5.,5)*.14,0.,1.); }
  if(type==5){ float t=fbm(p*1.1+w*.7,7)+.5; float plaine=lisse(.56,.4,t); vec3 v=p+w*.55; float dune=1.-abs(sin(dot(v,vec3(23.,9.,15.))+gn(p*6.)*2.5)); float mesa=strates(lisse(.5,.74,t+fbm(p*7.,5)*.07),4.)*.3; float ravin=pow(crete(p*2.7+w*1.3,7),2.)*.16*(1.-plaine); return clamp(.27+t*.2+dune*dune*.018*plaine*lisse(-.05,.2,fbm(p*3.+4.,4))+mesa-ravin+crateres(p*.8)*.075+fbm(p*14.,5)*.05,0.,1.); }
  vec3 c=cellule(p*2.1+w*.95),c2=cellule(p*5.7+w*1.8+3.); float large=.05+.10*lisse(-.25,.3,fbm(p*1.3+7.,4)); return clamp(.13+lisse(0.,large,c.y-c.x)*(.27+c.z*.3)-.055*lisse(.06,0.,c2.y-c2.x)+crete(p*4.6,7)*.2+crateres(p*1.2)*.11,0.,1.);
}
vec3 rampe(float t){ return t<.33?mix(c0,c1,t*3.):t<.66?mix(c1,c2,(t-.33)*3.):mix(c2,c3,clamp((t-.66)*3.,0.,1.)); }`;
export const COULEUR = MONDE + /* glsl */`
float b1(vec3 d){ vec3 b=cellule((d*2.+graine)*5.2); return b.z; }
vec4 peindre(vec3 d){ float h=haut(d); vec3 p=d*2.+graine; vec3 c; float g=fbm(p*11.,5);
  if(type==0){ float cote=lisse(.4,.43,h); float fond=fbm(p*.9,6)+.5; c=mix(mix(c0,c1,pow(lisse(.25,.75,fond),2.)*.6),vec3(0.),0.); float lat=abs(d.y); vec3 terre=mix(vec3(.46,.38,.24),c2,lisse(.405,.43,h)); terre=mix(terre,c2*.45,lisse(-.1,.35,g)); terre=mix(terre,vec3(.36,.31,.28),lisse(.62,.75,h+g*.1)); terre=mix(terre,c3,lisse(.76,.84,h+g*.12+lat*.12)); c=mix(c,terre,cote); c=mix(c,c3,lisse(.83,.9,lat+g*.12)); }
  else if(type==2){ vec3 w=vec3(fbm(d*vec3(2.,5.,2.)+graine,6),fbm(d*vec3(3.,9.,3.)+graine+4.,6),0.); float y=d.y+w.x*.10; float b=sin(y*17.+graine)+.6*sin(y*41.+w.y*3.)+w.y*1.4; c=rampe(.5+b*.26); c*=.88+.3*fbm(d*vec3(6.,34.,6.)+w*5.,6);
    vec3 o=normalize(vec3(cos(graine),-.32,sin(graine))); vec3 q=d-o; float r=length(q*vec3(1.,1.9,1.)); c=mix(c,mix(c3,c0,.5+.5*sin(r*70.+atan(q.y*1.9,q.x)*2.)),lisse(.24,.12,r)*.75); }
  else if(type==7){ vec2 f=facettes(p,d); vec3 a=cellule(p*1.7+vec3(gn(p*2.3),gn(p*2.3+4.),gn(p*2.3+8.))*.35); c=rampe(clamp(h*1.15+g*.06,0.,1.)); c=mix(c,c.gbr,lisse(.55,.95,a.z)*.5); c=mix(c,c.brg,lisse(.4,.05,a.z)*.35); c*=.5+.6*fbm(p*vec3(9.,3.,9.),4)+.1; c*=.55+.6*b1(d); c=mix(c0*.35,c,lisse(.0,.06,f.y)); }
  else if(type==8){ vec4 b=blinde(d); float n=fbm(d*2.4+graine,6),br=lisse(.10,.24,n); c=mix(c1,c2,b.z); c=mix(c,c3,step(.93,b.z)*.6); c*=(.45+.55*b.y)*(.8+.6*fbm(p*7.,5)); c=mix(c,c0*1.6+vec3(.03),br*.85); c*=1.-.3*lisse(.0,.2,fbm(p*vec3(14.,2.,14.),4)); }
  else { c=rampe(clamp((h-.12)*1.25+g*.22,0.,1.)); if(type==5){ c*=.66+.45*fbm(p*vec3(3.,22.,3.),5)+.6*fbm(p*2.2+3.,6); c=mix(c,vec3(dot(c,vec3(.3,.55,.15)))*vec3(.92,.8,.7),lisse(-.05,.3,fbm(p*1.7+11.,6))*.6); } if(type==3){ c=mix(c0,c,lisse(.17,.36,h)); c*=.62+.5*fbm(p*2.1+5.,6)+.42*crete(p*6.,5); c*=vec3(.78,.91,1.); } }
  return vec4(sqrt(clamp(c,0.,1.)),h); }`;
export const NORMALE = MONDE + /* glsl */`
vec4 peindre(vec3 d){ vec3 t=normalize(cross(abs(d.y)<.9?vec3(0.,1.,0.):vec3(1.,0.,0.),d)),b=cross(d,t); float e=.0032; float h=haut(d),x=haut(normalize(d+t*e))-h,y=haut(normalize(d+b*e))-h; vec3 n=normalize(d-(t*x+b*y)/e*relief); vec3 p=d*2.+graine; float l=0.;
  if(type==1) l=pow(lisse(.30,.10,h),1.6)*(.35+1.15*crete(p*11.,6));
  if(type==3) l=lisse(.27,.2,h)*.8;
  if(type==4){ vec3 c=cellule(p*17.); l=lisse(.34,.05,c.x)*step(.45,c.z)*lisse(.2,.45,h)+pow(crete(p*3.2,6),5.)*1.3; }
  if(type==6) l=pow(lisse(.25,.13,h),1.5)*(.55+.6*crete(p*9.,4));
  if(type==0){ vec3 c=cellule(p*26.); l=lisse(.3,.04,c.x)*step(.55,c.z)*lisse(.44,.47,h)*lisse(.66,.55,h)*lisse(.0,.25,fbm(p*3.+2.,4)); }
  if(type==0&&bio>0.&&h<.415){ vec3 w=vec3(fbm(p*1.6,5),fbm(p*1.6+4.,5),fbm(p*1.6+8.,5)); float f=pow(crete(p*1.5+w*1.8,7),2.2),pl=lisse(-.12,.3,fbm(p*.9+w,5)); vec3 c=cellule(p*34.+w*3.); l=bio*(f*1.5*pl+lisse(.3,.02,c.x)*step(.62,c.z)*pl*.9+lisse(.405,.4145,fbm(p*.9,3)*.0+h)*.0); }
  if(type==7){ vec2 f=facettes(p,d); l=lisse(.055,.0,f.y)*(.45+.8*lisse(-.1,.3,fbm(p*1.3,4)))+pow(crete(p*4.,5),7.)*.8; }
  if(type==8){ vec4 b=blinde(d); vec3 a=abs(d); vec2 q=a.x>a.y&&a.x>a.z?d.yz/a.x:a.y>a.z?d.xz/a.y:d.xy/a.z; vec2 g=q*230.; float br=lisse(.10,.24,fbm(d*2.4+graine,6)); float fen=step(.72,h1(vec3(floor(g),2.)))*step(.45,b.z)*step(.3,fract(g.y))*(1.-br); l=fen*.6+(1.-b.y)*.35*step(.6,h1(vec3(floor(q*9.),4.)))+b.w*.75*step(.35,fract(atan(d.z,d.x)*19.))+br*pow(crete(d*9.+graine,6),2.6)*1.6; }
  return vec4(n*.5+.5,clamp(l,0.,1.)); }`;
export const NUAGES = /* glsl */`
uniform float graine; vec4 peindre(vec3 d){ vec3 p=d*2.6+graine; vec3 w=vec3(fbm(p,5),fbm(p+3.,5),fbm(p+7.,5)); float n=fbm(p*vec3(1.,1.7,1.)+w*2.2,8)+.5; return vec4(vec3(n),n); }`;
