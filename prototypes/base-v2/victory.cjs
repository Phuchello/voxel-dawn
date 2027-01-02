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
// The sheet plants at x=25, Grove side idle at x=28.
const idleOffset=28-25
// Align the wardrobe to the neck and hips; the hands and props already
// belong to the supplied pose, so protect them before stamping the clothes.
function dress(add,c,x,y,mode,k){
 const rifle=mode==='rifle',staff=mode==='staff',free=mode==='unarmed'
 const dip=free&&k===1?2:0, u=x+idleOffset,v=y-dip
 const sample=(name,a,b)=>a>=0&&a<64?art[name].get(b*64+a):0
 const r=c&255,g=c>>>8&255,b=c>>>16&255
 const skin=r>b+32&&r>146&&g>75
 // Keep the Grove foot contact and shoe cutouts during all six poses.
 add('body',y>=54?sample('body',u,y):c)
 add('hair',sample('hair',u-dip,v))
 add('pack',sample('pack',u,v))
 add('shoes',sample('shoes',u,y))
 const raised=k===3||k===4||(!rifle&&k===2)
 const fist=raised&&x>=43&&v<=36
 const near=rifle
  ? x>=21&&x<=(v<41?26:25)&&v<=(k===0?43:45)
  : x<=(free&&k===2&&v>=42?21:25)&&v<=(staff&&k===0?38:44)
 // The supporting arm crosses behind the rifle, then clears the barrel.
 // Clip to each pose's wrist before applying the wood/metal mask.
 const rifleSleeve=rifle&&(
  (k===1||k===5) && x>=37 && x<=39 && v<=38 ||
  k===2 && x>=39 && x<=42 && v>=37 && v<=42 ||
  k===3 && x>=38 && x<=44 && v>=(x>=43?37:36) && v<=40 ||
  k===4 && x>=37 && x<=44 && v>=(x>=42?38:35) && v<=41
 )
 const far=rifle?rifleSleeve:x>=37&&!fist&&(raised?v<=41:v<=43)
 const shaft=staff&&(k===0?v>=39&&v<=45:v>=47&&v<=50 && (v<50||x>=29||x<=21))
 const gun=rifle&&!rifleSleeve&&v>=36&&(x>=27||v>=38&&x<=20)
 if(v>=33&&v<=46&&skin&&(near||far)&&!shaft&&!gun){
  add('coat',r<196?0xff93899c:g<175?0xffc2bcc5:0xffeee9ec)
 }
 if(v>=31&&v<=47&&x>=20&&x<40&&!shaft&&((v<=36&&x>=26&&x<=36&&!rifle)||(g>100&&Math.abs(r-b)<35&&(!gun||v<=37&&x<33))))
  add('coat',sample('carry_coat',u,v))
 const hand=skin&&(x<=26||x>=37)&&v<=50
 const magazine=rifle&&v<=(k===0?48:49)&&x>=28
 if(v>=44&&!hand&&!magazine&&!shaft&&!(staff&&k!==0&&x>=37)&&!(rifle&&v<=47&&x<=28))
  add('skirt',sample('skirt',u,v))
}
rig.victoryEast=[]
// Match the approved V2 player. Anchor the supporting foot, and sample the replacement F06 separately.
for(let k=0;k<6;k++){
 const img=k===5?last:sheet,ox=[0,341,683,0,341,132][k],oy=k===5?27:k>=3?512:0
 const w=[341,342,341,341,342,724][k],h=k===5?980:512
 const pose={body:[],pack:[],hair:[],coat:[],skirt:[],shoes:[]}
 for(let p=0;p<4096;p++){
  const x=p%64-idleOffset,y=p>>6
  const sx=Math.floor((x-11+0.5)*w/(k===5?42:43)),sy=Math.floor((y-(k===5?6:1)+0.5)*h/(k===5?57:64))
  const c=sx>=0&&sx<w&&sy>=0&&sy<h?img.data.readUInt32LE(4*((sy+oy)*1024+sx+ox)):0
  const add=(layer,col)=>{if((col>>>24)>145)pose[layer].push(p,col)}
  dress(add,c,x,y,'rifle',k)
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

  const pose={body:[],pack:[],hair:[],coat:[],skirt:[],shoes:[]}
  for(let p=0;p<4096;p++){
   const x=p%64-idleOffset,y=p>>6
   const u=foot+(x-25)*8,v=ground+(y-62)*8+4
   const c=u>=0&&u<341&&v>=0&&v<512?img.data.readUInt32LE(4*((oy+v)*1024+ox+u)):0
   const add=(key,color)=>{if((color>>>24)>145)pose[key].push(p,color)}
   dress(add,c,x,y,name,k)
  }
  poses.push(pose)
 }
 poses.push(poses[staff?1:0])
 rig[staff?'victoryStaff':'victoryUnarmed']=poses
}
fs.writeFileSync(output,raw.slice(0,start)+JSON.stringify(rig)+raw.slice(end))
