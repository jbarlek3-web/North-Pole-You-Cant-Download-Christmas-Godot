// node tools/sheet.js <dir> <out.jpg> [cols] [width] [names,comma]
const sharp=require(process.env.SHARP || "sharp"),fs=require("fs"),path=require("path");
(async()=>{const [,,dir,out,c="2",w="800",names]=process.argv;const W=+w,H=Math.round(W*9/16),C=+c;
let f=names?names.split(",").map(n=>n+".jpg"):fs.readdirSync(dir).filter(x=>x.endsWith(".jpg")&&!x.startsWith("_"));
const comp=await Promise.all(f.map(async(x,i)=>({input:await sharp(path.join(dir,x)).resize(W,H,{fit:"cover"}).toBuffer(),left:(i%C)*W,top:Math.floor(i/C)*H})));
await sharp({create:{width:W*C,height:H*Math.ceil(f.length/C),channels:3,background:"#000"}}).composite(comp).jpeg({quality:85}).toFile(out);console.log(f.join(" "))})()
