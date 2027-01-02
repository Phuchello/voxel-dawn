// node victory.cjs AnhVuKhi/Victory-E PickupNSData.luau VictoryData.luau
const fs=require('fs'),path=require('path'),{PNG}=require('pngjs'),assert=require('assert')
const [folder,input,output]=process.argv.slice(2)
const read=file=>PNG.sync.read(fs.readFileSync(path.join(folder,file)))
const sheet=read('Victory-E-v1.png'),last=read('Victory-E-F06.png')
for(const img of [sheet,last])assert(img.width===1024&&img.height===1024)
const raw=fs.readFileSync(input,'utf8'),start=raw.indexOf('[=[')+3,end=raw.lastIndexOf(']=]')
const rig=JSON.parse(raw.slice(start,end)),art={}
for(const [name,spans] of rig.views.side[16]){
 const m=art[name]=new Map()
 for(let i=0;i<spans.length;i+=3)for(let j=0;j<spans[i+1];j++)m.set(spans[i]+j,rig.palette[spans[i+2]-1])
}
rig.victoryEast=[]
// Match the approved V2 player. Anchor the supporting foot, and sample the replacement F06 separately.
for(let k=0;k<6;k++){
 const img=k===5?last:sheet,ox=[0,341,683,0,341,132][k],oy=k===5?27:k>=3?512:0
 const w=[341,342,341,341,342,724][k],h=k===5?980:512
 const pose={body:[],pack:[],hair:[],coat:[],skirt:[],shoes:[]}
 for(let p=0;p<4096;p++){
  const x=p%64,y=p>>6
  const sx=Math.floor((x-11+0.5)*w/(k===5?42:43)),sy=Math.floor((y-(k===5?6:1)+0.5)*h/(k===5?57:64))
  const c=sx>=0&&sx<w&&sy>=0&&sy<h?img.data.readUInt32LE(4*((sy+oy)*1024+sx+ox)):0
  const add=(layer,col)=>{if((col>>>24)>145)pose[layer].push(p,col)}
  add('body',c)
  const sample=(name,u,v)=>art[name].get(v*64+u)
  add('hair',sample('hair',x+2,y-2))
  add('pack',sample('pack',x+3,y))
  if(y>=53)add('shoes',sample('shoes',x+2,y))
  if(y>=46&&x<=39&&(y>=49||x<23))add('skirt',sample('skirt',x+3,y))
  const r=c&255,g=c>>>8&255,b=c>>>16&255
  // Mask the existing hoodie sleeve palette onto the two moving forearms.
  const near=y>=34&&y<=(k===0?45:47)&&x>=20&&x<=(y<41?26:25)&&x>=21-(y===41?1:0)
  const far=(k===3||k===4)&&x>=37&&x<44&&y>=35&&y<=41
  if((near||far)&&r>203&&r>b+32&&g>108)
    add('coat',r<224?0xff93899c:g<175?0xffc2bcc5:0xffeee9ec)
  if(y>=33&&y<48&&x>=19&&x<40&&g>100&&Math.abs(r-b)<35)
    add('coat',sample('carry_coat',x+3,y))
 }
 rig.victoryEast.push(pose)
}
// Match the approved paired preview. Anchor the planted foot and reuse
// a resting pose at the end because the original last cells contain an overlay.
for(const [name,staff] of [['staff',true],['unarmed',false]]){
 const img=read(name+'_victory_E.png')
 assert(img.width===1024&&img.height===1024)
 const poses=[]
 for(let k=0;k<5;k++){
  const ox=Math.round(k%3*1024/3),oy=k>=3?512:0
  const foot=(staff?[138,138,137,137,138]:[128,123,125,128,131])[k]
  const ground=staff?(k<3?500:499):504
  const dip=!staff&&k===1?2:0
  const pose={body:[],pack:[],hair:[],coat:[],skirt:[],shoes:[]}
  for(let p=0;p<4096;p++){
   const x=p%64,y=p>>6
   const u=foot+(x-25)*8,v=ground+(y-62)*8+4
   const c=u>=0&&u<341&&v>=0&&v<512?img.data.readUInt32LE(4*((oy+v)*1024+ox+u)):0
   const add=(key,color)=>{if((color>>>24)>145)pose[key].push(p,color)}
   const sample=(key,a,b)=>art[key].get(b*64+a)
   add('body',c)
   add('hair',sample('hair',x+3-dip,y-1-dip))
   add('pack',sample('pack',x+4,y-dip))
   if(y>=53)add('shoes',sample('shoes',x+2,y))
   const r=c&255,g=c>>>8&255,b=c>>>16&255
   const shaft=staff&&y>=(k===0?39:46)&&y<=(k===0?45:51)
   if(y>=46+dip&&x<=39&&!(shaft&&(r>b+12||x<23||y<50)))
    add('skirt',sample('skirt',x+4,y-dip))
   const near=x<24&&y>=34+dip&&y<=(staff&&k===0?39:45)
   const far=x>=36&&y>=34+dip&&y<=(k>=2?39:44)
   if((near||far)&&r>203&&r>b+32&&g>108)
    add('coat',r<224?0xff93899c:g<175?0xffc2bcc5:0xffeee9ec)
   if(y>=33+dip&&y<48+dip&&x>=20&&x<40&&g>100&&Math.abs(r-b)<35)
    add('coat',sample('carry_coat',x+4,y-dip))
  }
  poses.push(pose)
 }
 poses.push(poses[staff?1:0])
 rig[staff?'victoryStaff':'victoryUnarmed']=poses
}
fs.writeFileSync(output,raw.slice(0,start)+JSON.stringify(rig)+raw.slice(end))
