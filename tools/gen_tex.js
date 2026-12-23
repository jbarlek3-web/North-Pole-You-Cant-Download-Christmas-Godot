// Paints the tileable world textures. Run: node tools/gen_tex.js
const sharp=require(process.env.SHARP || "sharp");const path=require('path');
const OUT=path.join(__dirname,'../assets/tex/');const N=512;
function rnd(x,y,s){let h=(x*374761393+y*668265263+s*1274126177)|0;h=Math.imul(h^(h>>>13),1274126177);return((h^(h>>>16))>>>0)/4294967295}
const sm=t=>t*t*(3-2*t),mix=(a,b,t)=>a+(b-a)*t,cl=(x,a=0,b=1)=>x<a?a:x>b?b:x;
function vn(u,v,p,q,s){const x=u*p,y=v*q,i=Math.floor(x),j=Math.floor(y),f=sm(x-i),g=sm(y-j),m=(a,n)=>((a%n)+n)%n;return mix(mix(rnd(m(i,p),m(j,q),s),rnd(m(i+1,p),m(j,q),s),f),mix(rnd(m(i,p),m(j+1,q),s),rnd(m(i+1,p),m(j+1,q),s),f),g)}
function fbm(u,v,p,q,s,o=4){let a=.5,r=0,t=0;for(let k=0;k<o;k++){r+=a*vn(u,v,p,q,s+k);t+=a;a*=.5;p*=2;q*=2}return r/t}
const hex=h=>[parseInt(h.slice(1,3),16),parseInt(h.slice(3,5),16),parseInt(h.slice(5,7),16)];
const mx=(a,b,t)=>a.map((c,i)=>mix(c,b[i],t)),mul=(a,k)=>a.map(c=>c*k);
async function paint(name,fn,w=N,h=N,ch=3){const b=Buffer.alloc(w*h*ch);for(let y=0;y<h;y++)for(let x=0;x<w;x++){const c=fn((x+.5)/w,(y+.5)/h);for(let k=0;k<ch;k++)b[(y*w+x)*ch+k]=cl(Math.round(c[k]),0,255)}await sharp(b,{raw:{width:w,height:h,channels:ch}}).png().toFile(OUT+name+'.png')}
// planks: rows across v
function planks(base,rows,seed,o={}){const B=base.map(hex);return(u,v)=>{const r=Math.floor(v*rows),f=v*rows-r;const off=rnd(r,1,seed),cuts=o.cuts||1;const uu=(u+off)%1,seg=Math.floor(uu*cuts),fu=uu*cuts-seg;const t=rnd(r,seg+7,seed);let c=mx(B[0],B[1],t);
 const g=fbm(u,v,4,rows*8,seed+r*3,4),g2=vn(u,v,3,rows*22,seed+9);c=mul(c,.80+.34*g);c=mul(c,.93+.14*g2);
 const e=Math.min(f,1-f)*rows>0?Math.min(f,1-f):0;if(o.round)c=mul(c,.55+.62*Math.sin(Math.PI*cl(f)));else{c=mul(c,f<.09?1.18:1);c=mul(c,mix(.42,1,sm(cl(e/.055))))}
 if(cuts>1){const ed=Math.min(fu,1-fu)/cuts;c=mul(c,mix(.45,1,sm(cl(ed/.006))))}
 return c}}
function bricks(cols,rows,pal,mort,seed,o={}){const P=pal.map(hex),M=hex(mort);return(u,v)=>{const wob=(fbm(u,v,6,6,seed+50,3)-.5)*(o.wob||.01);let uu=u+wob,vv=v+wob;const r=Math.floor(vv*rows);uu+=(((r%2)+2)%2)*.5/cols;const c0=Math.floor(uu*cols);const fu=uu*cols-c0,fv=vv*rows-r;const id=((c0%cols)+cols)%cols,rr=((r%rows)+rows)%rows;const t=rnd(id,rr,seed),t2=rnd(id,rr,seed+1);let c=mx(P[Math.floor(t*P.length)%P.length],P[Math.floor(t2*P.length)%P.length],.4);c=mul(c,.84+.3*fbm(u,v,16,16,seed+2,3));
 const dx=Math.min(fu,1-fu)/cols,dy=Math.min(fv,1-fv)/rows;const R=o.r||.012,G=o.g||.006;const d=Math.min(dx,dy)-Math.max(0,R-Math.hypot(Math.max(0,R-dx)<R?dx:R,dy))*0;const corner=dx<R&&dy<R?R-Math.hypot(R-dx,R-dy):Math.min(dx,dy);
 c=mul(c,1+.22*cl(1-fv*2.2)-.2*cl(fv*2-1.1));const k=sm(cl((corner-G)/.004));return mx(mul(M,.85+.3*vn(u,v,60,60,seed+4)),c,k)}}
function voronoi(n,pal,mort,seed,gap){const P=pal.map(hex),M=hex(mort);return(u,v)=>{const x=u*n,y=v*n,i=Math.floor(x),j=Math.floor(y);let a=9,b=9,id=0,ax=0,ay=0;for(let dy=-1;dy<2;dy++)for(let dx=-1;dx<2;dx++){const X=i+dx,Y=j+dy,m=k=>((k%n)+n)%n;const px=X+.5+(rnd(m(X),m(Y),seed)-.5)*.62,py=Y+.5+(rnd(m(X),m(Y),seed+1)-.5)*.62,d=Math.hypot(px-x,py-y);if(d<a){b=a;a=d;id=m(X)*97+m(Y);ax=x-px;ay=y-py}else if(d<b)b=d}
 const e=b-a;let c=P[Math.floor(rnd(id,3,seed)*P.length)%P.length];c=mul(c,.82+.3*rnd(id,5,seed));c=mul(c,.88+.24*fbm(u,v,14,14,seed+5,3));c=mul(c,1-.25*(ax+ay));return mx(M,c,sm(cl((e-gap)/.12)))}}
(async()=>{const J=[];
J.push(paint('planks',planks(['#e8d3b0','#cfae80'],8,1,{cuts:2})));           // light, tinted per building
J.push(paint('timber',planks(['#7a4a2a','#5b3520'],4,2)));
J.push(paint('logs',planks(['#a86a3c','#84502c'],6,3,{round:1})));
J.push(paint('floor',planks(['#a86f42','#8a5530'],8,4,{cuts:2})));
J.push(paint('brick',bricks(6,12,['#a8483a','#8f3a30','#bb5a44','#7e3630'],'#d8cbbb',5)));
J.push(paint('stone',bricks(4,8,['#8d93a6','#a2a5b4','#787f95','#b0aeb6'],'#5d6276',6,{wob:.03,r:.022,g:.007})));
J.push(paint('cream',bricks(4,8,['#ecd9b4','#e3cb9f','#f2e3c4'],'#c9a978',16,{wob:.004,r:.006,g:.003})));
J.push(paint('cobble',voronoi(10,['#8f95ab','#a7a9ba','#7d849d','#b7b2b8'],'#dfe8f6',7,.07)));
J.push(paint('gingerbread',(u,v)=>{let c=mx(hex('#b06a34'),hex('#c98044'),fbm(u,v,6,6,8,5));const s=vn(u,v,90,90,3);return mul(c,s>.86?.72:1)}));
J.push(paint('metal',(u,v)=>{const n=4,x=u*n,y=v*n,fx=x%1,fy=y%1;const id=rnd(x|0,y|0,9);let c=mx(hex('#b9423e'),hex('#a23436'),id);c=mul(c,.86+.25*fbm(u,v,5,18,11,4));const e=Math.min(fx,1-fx,fy,1-fy);c=mul(c,mix(.5,1,sm(cl(e/.025))));c=mul(c,e>.025&&e<.045?1.15:1);for(const a of[.1,.9])for(const b of[.1,.5,.9]){const d=Math.hypot(fx-a,fy-b);if(d<.034)c=mul(hex('#e8c27a'),1.15-d*14+(fy-b<0?.15:-.1))}return c}));
J.push(paint('steel',(u,v)=>{const n=4,x=u*n,y=v*n,fx=x%1,fy=y%1;let c=mx(hex('#7e8aa6'),hex('#6a7592'),rnd(x|0,y|0,19));c=mul(c,.85+.28*fbm(u,v,5,20,21,4));const e=Math.min(fx,1-fx,fy,1-fy);c=mul(c,mix(.5,1,sm(cl(e/.02))));for(const a of[.09,.91])for(const b of[.09,.91]){const d=Math.hypot(fx-a,fy-b);if(d<.03)c=mul(hex('#c9d2e6'),1.1-d*12)}return c}));
J.push(paint('stripe',(u,v)=>{const s=((u+v)*2)%1;const e=Math.min(Math.abs(s-.5),Math.min(s,1-s));let c=s<.5?hex('#d2202c'):hex('#fff4ea');const o=s<.5?hex('#fff4ea'):hex('#d2202c');c=mx(mx(c,o,.5),c,sm(cl(e/.012)));return mul(c,.94+.1*fbm(u,v,8,8,12,3))},256,256));
J.push(paint('needles',(u,v)=>{const a=fbm(u,v,20,20,13,4),s=vn(u+v*.5-Math.floor(u+v*.5),v,64,26,14);let c=mx(hex('#174a35'),hex('#3f8a55'),cl(a*1.3-.2));return mul(c,.7+.55*s)},256,256));
J.push(paint('snow',(u,v)=>{const a=fbm(u,v,4,4,15,6),b=fbm(u,v,24,24,30,3),s=rnd((u*N)|0,(v*N)|0,2);return[a*255,b*255,s>.985?255:s*60]}));
J.push(paint('noise',(u,v)=>[fbm(u,v,6,6,41,6)*255,fbm(u,v,6,6,57,6)*255,fbm(u,v,12,12,73,5)*255]));
// windows: rgb = colour, alpha = how much it glows
const win=(arch)=>(u,v)=>{const fr=hex('#6b3d22');const X=Math.abs(u-.5)*2;const top=arch?.5:0;let inside,edge;if(arch&&v<.5){const d=Math.hypot((u-.5)*2,(v-.5)*2);inside=d<1;edge=1-d}else{inside=true;edge=Math.min(1-X,(1-v)*2,arch?9:v*2)}
 if(!inside)return[0,0,0,0];const wood=.8+.3*fbm(u,v,8,8,61,3);if(edge<.11)return[...mul(fr,wood*(edge<.03?.6:1.2)),40];
 const mw=.022;const bars=arch?[Math.abs(u-.5),Math.abs(v-.5),Math.abs(v-.75),v>.5?9:Math.abs(Math.abs(u-.5)-(.5-v))*.7]:[Math.abs(u-.5),Math.abs(v-.36),Math.abs(v-.68)];if(Math.min(...bars)<mw)return[...mul(fr,wood),60];
 const g=cl(1.25-Math.hypot(u-.5,(v-.72)*.9)*1.5);let c=mx(hex('#f08a2a'),hex('#fff0b0'),g);c=mul(c,.86+.25*fbm(u,v,5,5,62,3));if(v>.86)c=mx(c,hex('#a4521c'),cl((v-.86)*4));return[...c,255]};
J.push(paint('window_arch',win(true),256,384,4));J.push(paint('window',win(false),256,320,4));
J.push(paint('door',(u,v)=>{const d=v<.33?Math.hypot((u-.5)*2,(v-.33)*3):0;if(d>1)return[0,0,0,0];const ed=v<.33?1-d:Math.min(1-Math.abs(u-.5)*2,1);if(ed<.1)return[...mul(hex('#e2b45a'),.7+ed*4),20];const p=(u*6)%1;let c=mul(hex('#b0282c'),.72+.4*fbm(u,v,24,3,63,4));c=mul(c,mix(.55,1,sm(cl(Math.min(p,1-p)/.07))));if(Math.abs(v-.42)<.025||Math.abs(v-.82)<.025)c=mul(hex('#4a3a3a'),1.1);if(Math.hypot((u-.8)*1,(v-.62)*2)<.045)c=hex('#ffd76a');
 const w=Math.hypot(u-.5,(v-.26)*2);if(w<.2&&w>.1)c=mul(hex('#2f7a48'),.7+.6*vn(u,v,40,40,3));return[...c,12]},192,384,4));
J.push(paint('glow',(u,v)=>{const d=Math.hypot(u-.5,v-.5)*2;const a=Math.pow(cl(1-d),2.2);return[255,255,255,a*255]},128,128,4));
J.push(paint('blob',(u,v)=>{const d=Math.hypot(u-.5,v-.5)*2;return[20,30,70,sm(cl(1.25-d*1.25))*170]},64,64,4));
J.push(paint('flake',(u,v)=>{const x=u-.5,y=v-.5,d=Math.hypot(x,y)*2;return[255,255,255,sm(cl((1-d)*1.6))*255]},32,32,4));
await Promise.all(J);
const names=['planks','timber','logs','floor','brick','stone','cream','cobble','gingerbread','metal','steel','stripe','needles','snow','window_arch','window','door'];const c=[];let i=0;for(const n of names){c.push({input:await sharp(OUT+n+'.png').resize(300,300,{fit:'inside'}).png().toBuffer(),left:(i%6)*305,top:(i/6|0)*305});i++}
await sharp({create:{width:1830,height:915,channels:3,background:'#456'}}).composite(c).jpeg().toFile(path.join(__dirname,'../../np-work/tex.jpg'))})()
