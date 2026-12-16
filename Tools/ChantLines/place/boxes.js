// usage: node boxes.js in.txt out.json out.png
const fs=require('fs');const {chromium}=require('playwright');
(async()=>{
const [,, inp,outj,outp]=process.argv;
const L=fs.readFileSync(inp,'utf8').trim().split('\n');
const vb=L[1].split(' ').map(Number);
let els=[];
for(const l of L.slice(2)){const i=l.indexOf(' ');const k=l.slice(0,i);for(const d of l.slice(i+1).split('|')){
 let a='';if(k=='I')a='fill="#111"';else if(k=='R')a='fill="#b00"';else if(k=='W')a='fill="#fff"';else if(k[0]=='S')a=`fill="none" stroke="#111" stroke-width="${k.slice(1)}"`;else a=`fill="none" stroke="#b00" stroke-width="${k.slice(1)}"`;
 els.push(`<path data-k="${k}" ${a} d="${d}"/>`);}}
const html=`<body style="margin:0;background:#fff"><svg xmlns="http://www.w3.org/2000/svg" viewBox="${vb.join(' ')}" width="${vb[2]*3}" height="${vb[3]*3}">${els.join('')}</svg>`;
const b=await chromium.launch();const p=await b.newPage({viewport:{width:Math.ceil(vb[2]*3),height:Math.ceil(vb[3]*3)}});
await p.setContent(html);
const bx=await p.evaluate(()=>[...document.querySelectorAll('path')].map(e=>{const r=e.getBBox();return {k:e.dataset.k,x:r.x,y:r.y,w:r.width,h:r.height}}));
fs.writeFileSync(outj,JSON.stringify({vb,boxes:bx}));
if(outp)await p.screenshot({path:outp,fullPage:true});
await b.close();})();
