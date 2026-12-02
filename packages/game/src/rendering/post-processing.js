import { CUTU } from "./materials.js";
import { sessionState } from "../gameplay/session.js";
import { nightK } from "./lighting.js";
import { postFog } from "./post-fog.js";
import { renderer } from "./scene.js";
import { THREE } from "./three.js";

/* ================= ARCANE POST-PROCESS =================
   pass 1: the scene into a colour + depth target; pass 2: black ink outlines where the depth bends or jumps (silhouettes AND creases),
   painted sky, painterly grade (cool shadows, warm light, rich colour, soft S-curve, vignette); pass 3: FXAA, with the bloom added.
   Bloom (v109, "glow"): the bright and warm parts of the graded picture (fire, lamps, glow sprites, blasts, magic) are taken into a quarter
   size target, blurred twice each way, and laid back on top; stronger at night, where light pools must read. Off with the option
   "Glow" (pref glow) or when the screen is small. */
export let POST;
/* the glow of light (settings: "Glow", pref glow, on by default on screens wider than 700 px) */
export const BLOOM = { on: true };

let _pv;
let _pm;

export function postRender(scn, cmr, sky) {
  const P = POST;
  if (!P.ok) {
    renderer.render(scn, cmr);
    return;
  }
  renderer.getDrawingBufferSize(_pv);
  const w = _pv.x | 0,
    h = _pv.y | 0;
  if (w !== P.w || h !== P.h || !P.rt) {
    P.w = w;
    P.h = h;
    if (P.rt) {
      P.rt.depthTexture.dispose();
      P.rt.dispose();
      P.rt2.dispose();
    }
    P.rt = new THREE.WebGLRenderTarget(w, h, {
      minFilter: THREE.NearestFilter,
      magFilter: THREE.NearestFilter,
      format: THREE.RGBAFormat,
      depthBuffer: true,
      stencilBuffer: false,
    });
    P.rt.depthTexture = new THREE.DepthTexture(w, h);
    P.rt.depthTexture.type = renderer.capabilities.isWebGL2 ? THREE.FloatType : THREE.UnsignedIntType;
    P.rt2 = new THREE.WebGLRenderTarget(w, h, {
      minFilter: THREE.LinearFilter,
      magFilter: THREE.LinearFilter,
      format: THREE.RGBAFormat,
      depthBuffer: false,
      stencilBuffer: false,
    });
    P.U.tC.value = P.rt.texture;
    P.U.tD.value = P.rt.depthTexture;
    P.U2.tC.value = P.rt2.texture;
    P.U.px.value.set(1 / w, 1 / h);
    if (P.bA) {
      P.bA.dispose();
      P.bB.dispose();
    }
    const bw = Math.max(16, w >> 2),
      bh = Math.max(16, h >> 2),
      bo = {
        minFilter: THREE.LinearFilter,
        magFilter: THREE.LinearFilter,
        format: THREE.RGBAFormat,
        depthBuffer: false,
        stencilBuffer: false,
      };
    P.bA = new THREE.WebGLRenderTarget(bw, bh, bo);
    P.bB = new THREE.WebGLRenderTarget(bw, bh, bo);
    P.UB.bpx.value.set(1 / bw, 1 / bh);
    P.U2.tB.value = P.bA.texture;
  }
  const U = P.U;
  U.nf.value.set(cmr.near, cmr.far);
  U.lw.value = Math.max(1.25, renderer.getPixelRatio() * 1.2);
  U.uN.value = typeof nightK === "number" ? nightK : 0;
  U.uT.value = sessionState.clockT;
  U.uSky.value = sky ? 1 : 0;
  U.uInk.value = 1;
  if (postFog.u) {
    U.tFow.value = postFog.u.tFow.value;
    U.fowP.value.copy(postFog.u.fowP.value);
  }
  if (scn.fog) {
    U.fogR.value.set(scn.fog.near, scn.fog.far);
    U.uHor.value.copy(scn.fog.color);
  } else U.fogR.value.set(1e4, 2e4);
  U.uZen.value.copy(U.uHor.value).multiply(_zenK.setRGB(0.5 + 0.12 * U.uN.value, 0.64 - 0.1 * U.uN.value, 0.94));
  cmr.updateMatrixWorld();
  _pm.multiplyMatrices(cmr.projectionMatrix, cmr.matrixWorldInverse);
  U.uIPV.value.copy(_pm).invert();
  U.uCam.value.setFromMatrixPosition(cmr.matrixWorld);
  renderer.setRenderTarget(P.rt);
  renderer.render(scn, cmr);
  renderer.setRenderTarget(P.rt2);
  renderer.render(P.sc, P.cam);
  const N = U.uN.value,
    bk = BLOOM.on ? 0.3 + 0.7 * N : 0;
  P.U2.uBl.value = bk;
  if (bk > 0) {
    const B = P.UB;
    /* bright pass: what is above the threshold, warm and saturated light favoured over white walls in the sun */
    B.tS.value = P.rt2.texture;
    B.uTh.value = 0.8 - 0.32 * N;
    B.uMode.value = 0;
    renderer.setRenderTarget(P.bA);
    renderer.render(P.scB, P.cam);
    for (let i = 0; i < 2; i++) {
      B.uMode.value = 1;
      B.tS.value = P.bA.texture;
      B.uDir.value.set(1 + i, 0);
      renderer.setRenderTarget(P.bB);
      renderer.render(P.scB, P.cam);
      B.tS.value = P.bB.texture;
      B.uDir.value.set(0, 1 + i);
      renderer.setRenderTarget(P.bA);
      renderer.render(P.scB, P.cam);
    }
  }
  renderer.setRenderTarget(null);
  renderer.render(P.sc2, P.cam);
}

let _zenK;

export function initializePostProcessing() {
  POST = (() => {
    const VS = "varying vec2 vUv;void main(){vUv=uv;gl_Position=vec4(position.xy,0.,1.);}";
    const FS = `uniform sampler2D tC,tD,tFow;uniform vec4 fowP;uniform vec2 px,nf,fogR;uniform float lw,uN,uT,uSky,uInk;uniform vec4 uCut;uniform mat4 uIPV;uniform vec3 uCam,uHor,uZen;varying vec2 vUv;
 float W(vec2 u){float d=texture2D(tD,u).x;return(nf.y-d*(nf.y-nf.x))/(nf.x*nf.y);}
 /* the hole cut before the King (materials.js): 1 where the pixel shows a surface in the dithered part of that cut. No ink is drawn
    there nor beside it: every pixel of the rim is a jump of depth, and the rim came out as a thick black ring (v104) */
 float CB(vec2 u){float d=texture2D(tD,u).x;vec4 p=uIPV*vec4(u*2.-1.,d*2.-1.,1.);vec3 P=p.xyz/p.w;if(P.y<=uCut.y+1.7)return 0.;
  vec3 cb=uCut.xyz-uCam;float ct=dot(P-uCam,cb)/dot(cb,cb);if(ct<=0.||ct>=.94)return 0.;
  float cr=length(P-(uCam+cb*ct))/(uCut.w*(.05+.95*ct));return step(cr,1.12);}
 float hs2(vec2 p){p=fract(p*vec2(.1031,.103));p+=dot(p,p.yx+33.33);return fract((p.x+p.y)*p.x);}
 float vn2(vec2 x){vec2 i=floor(x),f=fract(x);f=f*f*(3.-2.*f);return mix(mix(hs2(i),hs2(i+vec2(1.,0.)),f.x),mix(hs2(i+vec2(0.,1.)),hs2(i+vec2(1.,1.)),f.x),f.y);}
 void main(){vec3 c=texture2D(tC,vUv).rgb;float d0=texture2D(tD,vUv).x;
  if(d0>=.99999){if(uSky>.5){vec4 pw=uIPV*vec4(vUv*2.-1.,1.,1.);vec3 rd=normalize(pw.xyz/pw.w-uCam);float el=clamp(rd.y,0.,1.);
    vec3 sky=mix(uHor,uZen,smoothstep(0.,.55,el));vec2 cp=rd.xz/(rd.y+.18)*1.4+vec2(uT*.012,uT*.004);
    float cl=vn2(cp)*.58+vn2(cp*2.3+3.)*.3+vn2(cp*5.2+7.)*.12;float cm=smoothstep(.5,.66,cl)*smoothstep(.02,.22,el);
    sky=mix(sky,mix(uHor*1.1+vec3(.07,.05,.03),vec3(1.,.92,.84),.45),cm*.7);float ce=(1.-smoothstep(0.,.05,abs(cl-.5)))*smoothstep(.02,.22,el);sky=mix(sky,sky*.55,ce*.5);c=sky;}}
  else if(uInk>.5){vec2 o=px*lw;
   float w0=W(vUv),wl=W(vUv-vec2(o.x,0.)),wr=W(vUv+vec2(o.x,0.)),wd=W(vUv-vec2(0.,o.y)),wu=W(vUv+vec2(0.,o.y)),wa=W(vUv+o),wb=W(vUv-o),wc=W(vUv+vec2(o.x,-o.y)),we=W(vUv+vec2(-o.x,o.y));
   float lap=abs(wl+wr-2.*w0)+abs(wd+wu-2.*w0)+.5*(abs(wa+wb-2.*w0)+abs(wc+we-2.*w0));
   float jmp=max(max(abs(wl-w0),abs(wr-w0)),max(abs(wd-w0),abs(wu-w0)));
   float z=1./w0,e=max(smoothstep(.0035,.011,lap/w0),smoothstep(.02,.06,jmp/w0));
   e*=1.-smoothstep(fogR.x,mix(fogR.x,fogR.y,.7),z);
   if(uCut.w>0.&&e>0.){e*=1.-max(CB(vUv),max(max(CB(vUv-vec2(o.x,0.)),CB(vUv+vec2(o.x,0.))),max(CB(vUv-vec2(0.,o.y)),CB(vUv+vec2(0.,o.y)))));}
   if(fowP.w>.5){vec4 fw=uIPV*vec4(vUv*2.-1.,d0*2.-1.,1.);vec2 fq=(fw.xz/fw.w)*fowP.xy;e*=smoothstep(.02,.25,texture2D(tFow,fq).r);}
   c=mix(c,c*vec3(.07,.06,.09),e*.95);}
  float L=dot(c,vec3(.299,.587,.114));c=mix(vec3(L),c,1.08);
  vec3 cool=mix(vec3(.85,.96,1.1),vec3(.8,.78,1.16),uN),warm=mix(vec3(1.06,1.,.9),vec3(1.14,.9,.86),uN);
  c*=mix(cool,warm,smoothstep(.12,.72,L));c=clamp(c,0.,1.);c=mix(c,c*c*(3.-2.*c),.32);
  vec2 q=vUv-.5;c*=1.-dot(q,q)*.5;gl_FragColor=vec4(c,1.);}`;
    const FX = `uniform sampler2D tC,tB;uniform vec2 px;uniform float uVig,uBl;varying vec2 vUv;
 void main(){vec3 nw=texture2D(tC,vUv+vec2(-1.,-1.)*px).rgb,ne=texture2D(tC,vUv+vec2(1.,-1.)*px).rgb,sw=texture2D(tC,vUv+vec2(-1.,1.)*px).rgb,se=texture2D(tC,vUv+vec2(1.,1.)*px).rgb,m=texture2D(tC,vUv).rgb;
  vec3 lu=vec3(.299,.587,.114);float a=dot(nw,lu),b=dot(ne,lu),c=dot(sw,lu),d=dot(se,lu),e=dot(m,lu),mn=min(e,min(min(a,b),min(c,d))),mx=max(e,max(max(a,b),max(c,d)));
  vec2 dir=vec2(-((a+b)-(c+d)),((a+c)-(b+d)));float rd=max((a+b+c+d)*.03125,1./128.),rcp=1./(min(abs(dir.x),abs(dir.y))+rd);dir=clamp(dir*rcp,vec2(-8.),vec2(8.))*px;
  vec3 A=.5*(texture2D(tC,vUv+dir*(1./3.-.5)).rgb+texture2D(tC,vUv+dir*(2./3.-.5)).rgb),B=A*.5+.25*(texture2D(tC,vUv-dir*.5).rgb+texture2D(tC,vUv+dir*.5).rgb);
  float l=dot(B,lu);vec3 o=(l<mn||l>mx)?A:B;if(uVig>0.){vec2 rs=1./px,p=(vUv-.5)*rs;float r0=min(rs.x,rs.y)*.45,r1=length(rs)*.62;o=mix(o,vec3(.0314,.0235,.0627),.38*uVig*clamp((length(p)-r0)/(r1-r0),0.,1.));}
  if(uBl>0.){vec3 bl=texture2D(tB,vUv).rgb;o=o+bl*uBl*(1.-o*.55);}gl_FragColor=vec4(o,1.);}`;
    /* bloom: mode 0 bright pass (soft knee on luminance, warm colours weighted up), mode 1 a 9-tap gaussian along uDir */
    const FB = `uniform sampler2D tS;uniform vec2 bpx,uDir;uniform float uTh,uMode;varying vec2 vUv;
 void main(){if(uMode<.5){vec3 c=texture2D(tS,vUv).rgb;float L=dot(c,vec3(.299,.587,.114)),mx=max(c.r,max(c.g,c.b)),sat=mx>0.?(mx-min(c.r,min(c.g,c.b)))/mx:0.;
   float warm=clamp((c.r-c.b)*1.6,0.,1.);float k=smoothstep(uTh,uTh+.22,L+sat*.18+warm*.12);gl_FragColor=vec4(c*k*(.55+.45*sat+.35*warm),1.);}
  else{vec2 d=uDir*bpx;vec3 o=texture2D(tS,vUv).rgb*.227;o+=(texture2D(tS,vUv+d*1.385).rgb+texture2D(tS,vUv-d*1.385).rgb)*.316;
   o+=(texture2D(tS,vUv+d*3.23).rgb+texture2D(tS,vUv-d*3.23).rgb)*.07;gl_FragColor=vec4(o,1.);}}`;
    const U = {
      tC: { value: null },
      tD: { value: null },
      px: { value: new THREE.Vector2(1, 1) },
      nf: { value: new THREE.Vector2(0.3, 420) },
      fogR: { value: new THREE.Vector2(50, 140) },
      lw: { value: 1 },
      uN: { value: 0 },
      uT: { value: 0 },
      uSky: { value: 1 },
      uInk: { value: 1 },
      uCut: CUTU,
      tFow: { value: null },
      fowP: { value: new THREE.Vector4() },
      uIPV: { value: new THREE.Matrix4() },
      uCam: { value: new THREE.Vector3() },
      uHor: { value: new THREE.Color() },
      uZen: { value: new THREE.Color() },
    };
    const geo = new THREE.PlaneGeometry(2, 2),
      mk = (fs, u) => {
        const m = new THREE.Mesh(
          geo,
          new THREE.ShaderMaterial({
            uniforms: u,
            vertexShader: VS,
            fragmentShader: fs,
            depthTest: false,
            depthWrite: false,
          }),
        );
        m.frustumCulled = false;
        const sc = new THREE.Scene();
        sc.add(m);
        return sc;
      };
    const U2 = { tC: { value: null }, tB: { value: null }, px: U.px, uVig: { value: 0 }, uBl: { value: 0 } };
    const UB = {
      tS: { value: null },
      bpx: { value: new THREE.Vector2(1, 1) },
      uDir: { value: new THREE.Vector2(1, 0) },
      uTh: { value: 0.75 },
      uMode: { value: 0 },
    };
    return {
      U,
      U2,
      sc: mk(FS, U),
      sc2: mk(FX, U2),
      UB,
      scB: mk(FB, UB),
      bA: null,
      bB: null,
      cam: new THREE.OrthographicCamera(-1, 1, 1, -1, 0, 1),
      rt: null,
      rt2: null,
      w: 0,
      h: 0,
      ok: renderer.capabilities.isWebGL2 || !!renderer.extensions.get("WEBGL_depth_texture"),
    };
  })();
  _pv = new THREE.Vector2();
  _pm = new THREE.Matrix4();
  _zenK = new THREE.Color();
}
