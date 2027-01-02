// Node 22+, pngjs 7. Read original project sprites, emit native 80px layers.
const fs=require('node:fs'), {PNG}=require('pngjs'), assert=require('node:assert/strict');
const blank=(w=80,h=80)=>new PNG({width:w,height:h});
const px=(im,x,y)=>im.data.readUInt32BE((y*im.width+x)*4);
const set=(im,x,y,c)=>im.data.writeUInt32BE(c,(y*im.width+x)*4);
function line(im,x,y,end,c){for(;x<=end;x++)set(im,x,y,c)}
const tile=80, sheet=blank(8*tile,2*tile), chart=blank(8*tile,2*tile);
const names=['body','coat','mantle','bob','braids','bobCap','braidsCap','cap'];
const copper=[0x281f35ff,0x59263aff,0x883b3dff,0xc05b42ff,0xe38a57ff,0xffc880ff];
function hair(c){
 const l=(c>>>24)+(c>>>16&255)+(c>>>8&255);
 return copper[[140,260,405,540,660].filter(t=>l>t).length];
}
function braid(im,x,y,side){
 for(let n=0;n<6;n++){
  const a=x+side*(n%2);
  for(let j=0;j<5;j++){
   const w=j===0||j===4?1:2;
   line(im,a-w,y+j,a+w,copper[0]);
   line(im,a-w+1,y+j,a+w-1,copper[j===1?4:j===2?3:2]);
  }
  y+=4;
 }
 line(im,x-2,y-1,x+2,0x17384aff);
 line(im,x-2,y,x+2,0x51dfceff);
 line(im,x-1,y+1,x+1,0xfce09aff);
 for(let j=0;j<4;j++)line(im,x-2,y+2+j,x+1-(j>>1),copper[3-(j>>1)]);
}
function mantle(im,rear){
 const ink=0x151831ff,shade=0x283561ff,blue=0x355483ff,teal=0x43b2b5ff,gold=0xffcf78ff;
 for(let y=42;y<=69;y++)for(let x=19;x<=58;x++){
  const c=px(im,x,y),r=c>>>24,g=c>>>16&255;
  if(!c||r>195||r<g||(y>57&&x>31&&x<50))continue;
  set(im,x,y,r<53?ink:r<94?shade:r<135?blue:teal);
 }
 for(let x=22;x<=56;x++){
  const d=Math.abs(x-40), top=42+Math.floor(d/7), bottom=(rear?61:52)-Math.floor(d/2);
  if(!rear&&d<4)continue;
  for(let y=top;y<=bottom;y++)set(im,x,y,y===bottom?ink:y===bottom-1?gold:y===bottom-2?teal:d%7<2?shade:blue);
 }
 for(let j=-3;j<=3;j++){
  const w=3-Math.abs(j);
  line(im,40-w,47+j,40+w,gold);
  if(w>0)line(im,41-w,47+j,39+w,teal);
 }
}
for(let side=0;side<2;side++){
 const parts=names.map(()=>blank());
 const [body,coat,cape,bob,plaits,short,tied,cap]=parts;
 const src=['','_hat'].map(s=>PNG.sync.read(fs.readFileSync('../sprites/hero_marksman_female/chuan_80px/marksman_'+(side?'back':'front')+s+'.png')));
 for(let y=0;y<79;y++)for(let x=0;x<80;x++){
  const a=px(src[0],x,y),b=px(src[1],x,y),v=y+side;
  const head=y<=42 && (side||y<16||x<27||x>52||((a>>>8&255)>=(a>>>24)-12&&y<27));
  if((a&255)>127){
   const out=head?bob:y>=43&&y<70?coat:body;
   set(out,x,v,a);
   if(head)set(plaits,x,v,hair(a));
  }
  const hatRegion=side?y<26:y<22||(x<33&&y<26)||(x>51&&y<25);
  if(hatRegion){
   if((b&255)>127)set(cap,x,v,b);
  }else if(head&&(a&255)>127){
   set(short,x,v,a);set(tied,x,v,hair(a));
  }
 }
 for(const im of [plaits,tied]){
  braid(im,21,31+side,-1);braid(im,56,31+side,1);
 }
 coat.data.copy(cape.data);mantle(cape,side);
 parts.forEach((p,i)=>PNG.bitblt(p,sheet,0,0,80,80,80*i,80*side));
 const unique=new Set();
 for(let i=0;i<8;i++){
  const outfit=i>>2,style=i>>1&1,hat=i&1;
  const layers=[body,parts[1+outfit],parts[3+style+2*hat],...(hat?[cap]:[])];
  let sole=0,signature='';
  for(let y=0;y<80;y++)for(let x=0;x<80;x++){
   let c=0;
   for(const p of layers)if(px(p,x,y))c=px(p,x,y);
   if(c)sole=y;
   if(!side&&y>=27&&y<=37&&x>=28&&x<=51)assert.equal(c,px(src[0],x,y));
   if(y>=71)assert.equal(c,(px(src[0],x,y-side)&255)>127?px(src[0],x,y-side):0);
   signature+=String.fromCharCode(c&65535,c>>>16);
   set(chart,80*i+x,80*side+y,c||0x223048ff);
  }
  assert.equal(sole,76);unique.add(signature);
 }
 assert.equal(unique.size,8);
}
const png=PNG.sync.write(sheet);
fs.writeFileSync('layers.png',png);
fs.writeFileSync('lineup.png',PNG.sync.write(chart));
fs.writeFileSync('Marksman.html',fs.readFileSync('template.html','utf8').replace('@SHEET@',png.toString('base64')));
console.log('PASS 16 views, face region, boots, common y=76');
