// Upscales + cleans the painted game sprites and slices the reindeer sheet.
// Run: node tools/prep_sprites.js   (needs sharp; path below)
const sharp=require(process.env.SHARP || "sharp");
const fs=require('fs'),path=require('path');
const SRC=path.join(__dirname,'src/sprites'),OUT=path.join(__dirname,'../assets/sprites');
const PAD=6,S=3;
async function raw(p){const {data,info}=await sharp(p).ensureAlpha().raw().toBuffer({resolveWithObject:true});return{d:data,w:info.width,h:info.height}}
// remove the leftover pale shadow blotches: neutral bright pixels near the feet, reachable from transparency
function cleanFeet(im){const{d,w,h}=im;const y0=Math.floor(h*0.62);const seen=new Uint8Array(w*h),q=[];
 const pale=i=>{const r=d[i*4],g=d[i*4+1],b=d[i*4+2];const mx=Math.max(r,g,b),mn=Math.min(r,g,b);return d[i*4+3]>0&&mn>150&&(mx-mn)<20};
 for(let y=y0;y<h;y++)for(let x=0;x<w;x++){const i=y*w+x;if(!pale(i))continue;let edge=x==0||x==w-1||y==h-1;
  if(!edge)for(const n of[i-1,i+1,i-w,i+w])if(d[n*4+3]<40)edge=true;if(edge){seen[i]=1;q.push(i)}}
 while(q.length){const i=q.pop();d[i*4+3]=0;const x=i%w,y=(i/w)|0;for(const[a,b]of[[1,0],[-1,0],[0,1],[0,-1]]){const X=x+a,Y=y+b;if(X<0||X>=w||Y<y0||Y>=h)continue;const n=Y*w+X;if(!seen[n]&&pale(n)){seen[n]=1;q.push(n)}}}}
// remove enclosed patches of leftover white backdrop between the legs
function cleanHoles(im){const{d,w,h}=im;const y0=Math.floor(h*0.68);const seen=new Uint8Array(w*h);
 const pale=i=>{const r=d[i*4],g=d[i*4+1],b=d[i*4+2];const mx=Math.max(r,g,b),mn=Math.min(r,g,b);return d[i*4+3]>0&&mn>188&&(mx-mn)<16};
 for(let s=y0*w;s<w*h;s++){if(seen[s]||!pale(s))continue;const c=[s],q=[s];seen[s]=1;while(q.length){const i=q.pop();for(const n of[i-1,i+1,i-w,i+w])if(n>=y0*w&&n<w*h&&!seen[n]&&pale(n)){seen[n]=1;q.push(n);c.push(n)}}
  if(c.length>45)for(const i of c)d[i*4+3]=0}}
// shave the outermost pixel ring if it is paler than what lies inside it
function defringe(im,passes){const{d,w,h}=im;const L=i=>d[i*4]+d[i*4+1]+d[i*4+2];for(let p=0;p<passes;p++){const kill=[];for(let y=0;y<h;y++)for(let x=0;x<w;x++){const i=y*w+x;if(d[i*4+3]<40)continue;let ex=0,ey=0,e=false;for(const[a,b]of[[1,0],[-1,0],[0,1],[0,-1]]){const X=x+a,Y=y+b;if(X<0||Y<0||X>=w||Y>=h||d[(Y*w+X)*4+3]<40){e=true;ex-=a;ey-=b}}
   if(!e)continue;const X=x+Math.sign(ex)*2,Y=y+Math.sign(ey)*2;if(X<0||Y<0||X>=w||Y>=h)continue;const j=Y*w+X;if(d[j*4+3]>40&&L(i)>L(j)+60)kill.push(i)}for(const i of kill)d[i*4+3]=0}}
// drop specks not connected to the main figure
function despeck(im,minFrac){const{d,w,h}=im;const id=new Int32Array(w*h).fill(-1);const sz=[];for(let s=0;s<w*h;s++){if(id[s]>=0||d[s*4+3]<30)continue;const k=sz.length;let c=0;const q=[s];id[s]=k;while(q.length){const i=q.pop();c++;const x=i%w;for(const n of[x>0?i-1:-1,x<w-1?i+1:-1,i-w,i+w])if(n>=0&&n<w*h&&id[n]<0&&d[n*4+3]>=30){id[n]=k;q.push(n)}}sz.push(c)}
 const m=Math.max(...sz);for(let i=0;i<w*h;i++)if(id[i]<0||sz[id[i]]<m*minFrac)d[i*4+3]=0}
// bleed colour into transparent pixels so filtering has no dark/bright fringe
function bleed(im,n,inner){const{d,w,h}=im;const ok=new Uint8Array(w*h);for(let i=0;i<w*h;i++)ok[i]=d[i*4+3]>120?1:0;if(inner){const o2=ok.slice();for(let y=0;y<h;y++)for(let x=0;x<w;x++){const i=y*w+x;if(o2[i]&&(x==0||y==0||x==w-1||y==h-1||!o2[i-1]||!o2[i+1]||!o2[i-w]||!o2[i+w]))ok[i]=0}}for(let p=0;p<n;p++){const add=[];for(let y=0;y<h;y++)for(let x=0;x<w;x++){const i=y*w+x;if(ok[i])continue;let r=0,g=0,b=0,c=0;for(let dy=-1;dy<2;dy++)for(let dx=-1;dx<2;dx++){const X=x+dx,Y=y+dy;if(X<0||Y<0||X>=w||Y>=h)continue;const j=Y*w+X;if(ok[j]){r+=d[j*4];g+=d[j*4+1];b+=d[j*4+2];c++}}if(c)add.push([i,r/c,g/c,b/c])}for(const[i,r,g,b]of add){d[i*4]=r;d[i*4+1]=g;d[i*4+2]=b;ok[i]=1}}}
async function finish(im,out,scale){bleed(im,5,scale>1);const{w,h}=im;
 const rgb=await sharp(im.d,{raw:{width:w,height:h,channels:4}}).removeAlpha().resize(Math.round(w*scale),Math.round(h*scale),{kernel:'lanczos3'}).sharpen({sigma:1.4,m1:0.6,m2:1.6}).raw().toBuffer({resolveWithObject:true});
 const W=rgb.info.width,H=rgb.info.height;
 const al=await sharp(im.d,{raw:{width:w,height:h,channels:4}}).extractChannel(3).resize(W,H,{kernel:'cubic'}).blur(scale>1?scale*1.05:0.5).raw().toBuffer();
 const PW=W+PAD*2,PH=H+PAD; // no bottom padding: feet sit on the ground line
 const o=Buffer.alloc(PW*PH*4);for(let y=0;y<H;y++)for(let x=0;x<W;x++){const s=y*W+x,t=((y+PAD)*PW+x+PAD)*4;o[t]=rgb.data[s*3];o[t+1]=rgb.data[s*3+1];o[t+2]=rgb.data[s*3+2];let a=(al[s]/255-(scale>1?0.42:0.38))/(scale>1?0.22:0.3);o[t+3]=Math.max(0,Math.min(1,a))*255}
 const f={d:o,w:PW,h:PH};for(let i=0;i<PW*PH;i++)if(o[i*4+3]==0){} bleed(f,8);
 await sharp(o,{raw:{width:PW,height:PH,channels:4}}).png({compressionLevel:9}).toFile(out)}
function crop(im){const{d,w,h}=im;let x0=w,x1=0,y0=h,y1=0;for(let y=0;y<h;y++)for(let x=0;x<w;x++)if(d[(y*w+x)*4+3]>60){x0=Math.min(x0,x);x1=Math.max(x1,x);y0=Math.min(y0,y);y1=Math.max(y1,y)}const W=x1-x0+1,H=y1-y0+1,o=Buffer.alloc(W*H*4);for(let y=0;y<H;y++)d.copy(o,y*W*4,((y+y0)*w+x0)*4,((y+y0)*w+x0+W)*4);return{d:o,w:W,h:H}}
(async()=>{fs.mkdirSync(OUT,{recursive:true});
 for(const f of fs.readdirSync(SRC)){let im=await raw(path.join(SRC,f));if(/^(keeley|sniper|elf|robot)/.test(f)){cleanFeet(im);cleanHoles(im)}defringe(im,2);if(!/fx_|surprised|alarm|defeat|attack/.test(f))despeck(im,0.05);im=crop(im);await finish(im,path.join(OUT,f),f.startsWith('item')?2:S)}
 // reindeer: chroma key magenta with un-mixing
 const sh=await raw(path.join(__dirname,'src/reindeer_sheet.png'));const{d,w,h}=sh;
 for(let i=0;i<w*h;i++){const r=d[i*4],g=d[i*4+1],b=d[i*4+2];const m=Math.min(r,b)-g;let a=1-Math.max(0,Math.min(1,(m-18)/150));if(a<0.12)a=0;if(a>0&&a<1){d[i*4]=Math.max(0,Math.min(255,(r-255*(1-a))/a));d[i*4+1]=Math.min(255,g/a);d[i*4+2]=Math.max(0,Math.min(255,(b-255*(1-a))/a))}
  if(d[i*4+2]>d[i*4+1])d[i*4+2]=d[i*4+1];d[i*4+3]=a*255}
 const names=['idle','walk1','walk2','run1','run2','graze'];const cw=w/3|0,ch=h/2|0;
 for(let k=0;k<6;k++){const cx=k%3,cy=k/3|0,o=Buffer.alloc(cw*ch*4);for(let y=0;y<ch;y++)d.copy(o,y*cw*4,((y+cy*ch)*w+cx*cw)*4,((y+cy*ch)*w+cx*cw+cw)*4);let im={d:o,w:cw,h:ch};despeck(im,0.05);im=crop(im);await finish(im,path.join(OUT,'reindeer_'+names[k]+'.png'),1);console.log(names[k],im.w,im.h)}
 const list=['keeley_idle','keeley_run2','sniper_run1','sniper_sit','elf_walk','elf_work','robot_idle','robot_work','santa_idle','reindeer_idle','reindeer_run1','reindeer_graze'];const c=[];let i=0;for(const n of list){c.push({input:await sharp(path.join(OUT,n+'.png')).resize({height:380,width:380,fit:'inside'}).png().toBuffer(),left:(i%6)*390,top:(i/6|0)*390});i++}
 await sharp({create:{width:2340,height:780,channels:3,background:'#7a90b8'}}).composite(c).png().toFile(path.join(__dirname,'../../np-work/zoom.png'))})()
