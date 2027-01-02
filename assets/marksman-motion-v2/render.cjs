// Node 22+, pngjs 7, ImageMagick 7. Run from this folder.
const fs=require('node:fs'),assert=require('node:assert/strict'),{PNG}=require('pngjs');
const {execFileSync:run}=require('node:child_process');
const img=(width=80,height=80)=>new PNG({width,height});
const read=f=>PNG.sync.read(fs.readFileSync('input/'+f+'.png'));
const save=(f,p)=>fs.writeFileSync(f+'.png', PNG.sync.write(p));
const get=(p,x,y)=>p.data.readUInt32BE(4*(p.width*y+x));
function put(p,x,y,c){
 assert(x>=0&&x<p.width&&y>=0&&y<p.height);
 p.data.writeUInt32BE(c,4*(p.width*y+x));
}
function over(p,s,x=0,y=0){
 for(let j=0;j<s.height;j++)for(let i=0;i<s.width;i++){
  let c=get(s,i,j);if(c&255)put(p,x+i,y+j,c);
 }
}
function fill(p,x,y,w,h,c){
 for(let j=0;j<h;j++)for(let i=0;i<w;i++)put(p,x+i,y+j,c);
}
const round=Math.round, ink=0x211e34ff;
const silver=[ink,0x48465fff,0x757991ff,0x9ba5b9ff,0xd0d2d6ff,0xe7e5dfff,0xfff6dfff,0x215267ff,0x43cabaff];
const poses=['M_front','M_front_hat','M_back','M_back_hat','F_front','F_front_hat','F_back','F_back_hat'];
const src=poses.map(read);
const atlas=read('atlas');
const rows=poses.map((key,i)=>({key,i,back:!!(i&2),hat:!!(i&1),female:i>=4}));
const ground=76;
function tail(p,back,hat,dy,lag){
 // Stream behind the head, with a lower socket and shorter free end under a cap.
 const top=(hat?11:3)+dy, len=hat?27:35;
 for(let j=0;j<len;j++){
  const u=j/(len-1);
  const cx=round(26-13*Math.sin(Math.pow(u,0.51)*2.25)-9*u**5 +lag*u*u);
  const w=round(Math.min(7,3+11*u**0.4,1+9*(1-u)**0.85));
  for(let a=-w;a<=w;a++){
   const q=a/w, stripe=q+0.2*Math.sin(u*7);
   let k=(Math.abs(a)===w||j===0||j===len-1)?0:
    q<-.72?3:stripe<-.22?5:stripe<.07?4:stripe<.42?3:2;
   if(k>=4&&j>=4&&j<=7)k=6;
   if(j>len-6&&k>1)k--;
   if(j>9 && j<len-3 && a===round(Math.sin(u*6)*2-1)) k=3;
   if(u>0.34&&u<0.87&&a===w-2)k=4;
   if(u>0.50&&u<0.9&&a===-w+2)k=6;
   if(u>0.79 && a===1)k=1;
   put(p,back?79-cx-a:cx+a,top+j,silver[k]);
  }
 }
 for(let j=0;j<6;j++)for(let a=0;a<5;a++){
  const x=21+a+Math.floor(j/2);
  put(p,back?79-x:x,top+4+j,silver[a===0||a===4?0:a===2?8:7]);
 }
}
function stamp(p,x,y,pattern){
 pattern.forEach((s,j)=>[...s].forEach((v,i)=>{if(v!=='.')put(p,x+i,y+j,silver[+v])}));
}
function locks(p,female,back,hat,dy){
 if(!female){
  // Wind-swept nape and asymmetrical forelock.
  stamp(p,20,28+dy,['..1344443','..1345433','.01344332','.12343321','012333232','0012233321','..012233321','...01323321','..013321221','..00122101','....0110','.....00']);
  if(!back)stamp(p,36,(hat?21:17)+dy,['...3555432','..3555542','..3555432','.3554432','1344332','123321','0110']);
 }else if(!back){
  stamp(p,37,(hat?21:16)+dy,['.345555432','..34555432','..3455432','...345432','...34432','....332','....12']);
 }
}
// Per-frame poses. Grounded foot travels -1 px per tick relative to the moving hip.
const clips={idle:[0,5],run:[6,13],stop:[14,17]};
const arm=[0,0,0,0,0,0,-3,-2,0,2,3,2,0,-2,-2,-1,0,0];
const bob=[0,0,-1,-1,0,0,1,0,-2,-1,1,0,-2,-1,1,0,-1,0];
const lag=[0,0,0,1,1,0,0,-1,-3,-4,-3,-1,0,-2,-3,-1,1,0];
function draw(row,t){
 const {i,back,hat,female}=row,base=src[i],dy=bob[t],swing=arm[t];
 const p=img(),hair=img(),torso=img(),arms=img(),boots=img();
 const runCycle=t>=6&&t<14,phase=t-6;
 if(female)tail(hair,back,hat,dy,lag[t]);
 // Hips continue under the jacket at passing poses.
 // Draw behind the moving pieces, from the hip to each boot's own cuff.
 const legs=[true,false].map(left=>{
  const k=(phase+(left?0:4))%8;
  const rise=runCycle?[0,0,0,0,2,5,6,3][k]:0;
  const dx=(back?-1:1)*(runCycle?[2,1,0,-1,-2,-1,0,1][k]:0);
  const down=left?0:(back?1:2);
  const hip=(left?34:46),start=59+dy,end=69+down-rise;
  for(let y=start;y<=end;y++){
   const center=hip+round(dx*(y-start)/(end-start));
   fill(boots,center-3,y,7,1,0x191525ff);
   fill(boots,center-2,y,5,1,0x392837ff);
   fill(boots,center-2,y,2,1,0x543834ff);
  }
  return {k,rise,dx,down};
 });
 if(t>=6&&t<=15){
  fill(torso,31,57+dy,18,7,0x422d35ff);
  fill(torso,26,48+dy,27,11,0x623821ff);
 }
 let contact;
 for(let y=0;y<80;y++)for(let x=0;x<80;x++){
  const a=get(base,x,y);
  if((a&255)<=127)continue;
  let c=(a|255)>>>0;
  const v=y+Number(back), left=x<41,side=left?1:-1;
  if(v>=63 && (v>=71||(x>=30&&x<=50)) && (!female||v>=67)){
   const {k,rise,dx,down}=legs[left?0:1];
   const yy=v+down-rise;
   if(yy<=76)put(boots,x+dx,yy,c);
   if(runCycle&&k<4&&v+down===76)contact=Math.max(contact??0,x+dx);
   continue;
  }
  if(v>=48&&v<=61&&(x<=29||x>=51||(x===50&&v<=59&&!female))){
   const reach=Math.min(1,(v-47)/8);
   const push=round(reach*swing*side);
   const ax=x-side*round(reach*Math.abs(swing));
   if(v<56&&v>48&&push>0)put(arms,ax,v+dy+push-1,c);
   put(arms,ax,v+dy+push,c);
   continue;
  }
  if(v>=43&&v<=51&&x<24){
   put(torso,x,v+dy+round(lag[t]*(24-x)/10),c);continue;
  }
  if(v<=42){
   const isHair=back||v<16||x<27||x>52||((a>>>8&255)>=(a>>>24)-12&&v<27);
   // Taper the loose bob at the jaw to expose the tied tail.
   if(female&&v>28&&(x<21+Math.floor((v-28)/2)||x>57-Math.floor((v-28)/2)))continue;
   put(isHair?hair:torso,x,v+dy,c);continue;
  }
  put(torso,x,v+dy,c);
 }
 locks(hair,female,back,hat,dy);
 over(p,boots);over(p,torso);over(p,arms);
 if(!back&&t===4){
  for(const x of [33,47]){
   fill(p,x,26,6,8,0xffc59aff);fill(p,x,30,6,1,ink);
  }
 }
 const body=img();over(body,p);over(p,hair);
 let floor=-1;
 for(let y=0;y<80;y++)for(let x=0;x<80;x++)if(get(p,x,y)&255)floor=y;
 assert.equal(floor,ground,row.key+' '+t);
 return {p,hair,contact,body};
}
function floor(w,h,shift=0){
 const p=img(w,h);
 for(let y=0;y<h;y++)for(let x=0;x<w;x++)put(p,x,y,get(atlas,2+(x+shift)%96,323+y%96));
 return p;
}
function show(p,s,x,y){
 for(let j=-3;j<=3;j++)for(let a=-19;a<=19;a++)if(a*a+32*j*j<360)put(p,x+40+a,y+76+j,0x1b1b2aff);
 over(p,s,x,y);
}
const board=floor(320,164),frames=[];
const anchors=[];
for(const r of rows){
 const body=img(480,240),tiles=[],sheet=img(480,240),hair=img(480,240);
 for(let t=0;t<18;t++){
  const f=draw(r,t),x=(t%6)*80,y=Math.floor(t/6)*80;
  tiles.push(f.p);over(body,f.body,x,y);over(sheet,f.p,x,y);over(hair,f.hair,x,y);
  if(t>=6&&t<14){
   const position=f.contact+(r.back?1: -1)*(6-t);
   assert(Number.isFinite(position));
   if(t!==6&&t!==10)assert.equal(position,anchors.at(-1).toeX);
   anchors.push({row:r.key,frame:t,toeX:position});
  }
 }
 frames.push(tiles);
 save('out/'+r.key+'_body',body);save('out/'+r.key,sheet);save('out/'+r.key+'_hair',hair);
 show(board,tiles[0],(r.i%4)*80,Math.floor(r.i/4)*82);
}
save('out/lineup',board);
const timeline=[];
for(const back of [0,2]){
 for(const t of [0,1,2,3,4,5,6,7,8,9,10,11,12,13,6,7,8,9,10,11,12,13,14,15,16,17,0,1,2,3,4,5]){
  const n=timeline.length%32;
  const cap=Number(back?n<26:n>=26);
  const progress=Math.min(16,Math.max(0,n-5));const dx=back?16-progress:progress;
  const p=floor(208,96);
  for(let i=0;i<2;i++)show(p,frames[4*i+back+cap][t],4+i*104+dx,7);
  timeline.push(p.data);
 }
}
run('magick',['out/lineup.png','+dither','-colors','200','palette.png']);
run('magick',['-size','208x96','-depth','8','-delay','9','rgba:-','+dither','-remap','palette.png','-scale','300%','-layers','Optimize','-loop','0','out/Marksman.gif'],{input:Buffer.concat(timeline)});
run('magick',['out/Marksman.gif','-coalesce','-scale','208x96!','-layers','Optimize','out/preview.gif']);
fs.unlinkSync('palette.png');
fs.writeFileSync('out/frames.json',JSON.stringify({size:80,columns:6,anchor:[40,76],clips,tickMs:90,rows:poses,anchors},null,2));
console.log('PASS 144 cells, 8 stances, 16 planted intervals');
