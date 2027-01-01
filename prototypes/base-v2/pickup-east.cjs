// Import the seven original pose cells as in-game 64px sprite spans.
// Usage: node pickup-east.cjs <Pickup-E folder> <OutfitData.luau> <output.luau>
const {PNG}=require('pngjs')
const fs=require('node:fs'), path=require('node:path'), assert=require('node:assert/strict')
const [folder,dataPath,dest]=process.argv.slice(2)
const read=n=>PNG.sync.read(fs.readFileSync(path.join(folder,n)))
const sheet=read('Refs/pickup_E_sheet_v1.png'), extra=read('Frames/pickup_E_F04b.png')
for(const p of [sheet,extra]) assert(p.width===1024&&p.height===1024)
const raw=fs.readFileSync(dataPath,'utf8'), start=raw.indexOf('[=[')+3, end=raw.lastIndexOf(']=]')
const rig=JSON.parse(raw.slice(start,end))
// Source cell, offset to planted foot. Sample the centre of each logical pixel.
rig.pickupEast=[[0,12,1],[1,14,1],[2,13,1],[3,13,1],[6,0,0],[4,14,1],[5,12,1]].map(([cell,dx,dy])=>{
 const solo=cell===6, size=solo?16:8, image=solo?extra:sheet
 const ox=solo?0:Math.round(cell%3*1024/3), oy=solo?0:Math.floor(cell/3)*512
 const spans=[]
 for(let y=0;y<64;y++)for(let x=0;x<64;x++){
  const u=x-dx,v=y-dy
  if(u<0||v<0||u>=(solo?64:42)||v>=62)continue
  const idx=4*((oy+v*size+size/2)*1024+ox+u*size+size/2)
  const rgba=image.data.readUInt32LE(idx)
  if((rgba>>>24)<128)continue
  spans.push(y*64+x,rgba)
 }
 return spans
})
// Per-pose crown center, neckline, waist, sleeve endpoints and backpack.
// All coordinates are in the unmirrored 64px source cell.
const poseAnchors=[
 [32,8,33,34,33,48,22,46,42,46,0],
 [37,9,34,35,33,48,20,45,46,45,0.10],
 [37,12,34,38,32,50,19,48,46,48,0.16],
 [38,17,34,42,31,52,19,50,45,54,0.25],
 [35,11,34,38,33,50,21,49,46,49,0.10],
 [34,10,33,36,34,49,22,47,44,44,0.06],
 [32,8,33,34,33,48,22,46,44,42,0]
]
const art={}
for(const [key,spans] of rig.views.side[16]){
 const pixels=art[key]=new Map()
 for(let i=0;i<spans.length;i+=3)for(let j=0;j<spans[i+1];j++)pixels.set(spans[i]+j,rig.palette[spans[i+2]-1])
}
rig.pickupWear=poseAnchors.map(([hx,hy,nx,ny,wx,wy,lx,ly,rx,ry,angle],frame)=>{
 const layers={pack:[],shoes:[],skirt:[],coat:[],hair:[]}
 const body=new Map()
 const raw=rig.pickupEast[frame]
 for(let i=0;i<raw.length;i+=2)body.set(raw[i],raw[i+1])
 for(let p=0;p<4096;p++){
  const x=p%64,y=p>>6,base=body.get(p)
  const add=(key,color)=>{if((color>>>24)>=100)layers[key].push(p,color)}
  function sample(key,u,v){
   u=Math.round(u);v=Math.round(v)
   if(u>=0&&u<64&&v>=0&&v<64)return art[key].get(v*64+u)
  }
  const dx=x-hx,dy=y-hy
  add('hair',sample('hair',32+dx*Math.cos(angle)+dy*Math.sin(angle),5+dy*Math.cos(angle)-dx*Math.sin(angle)))
  add('pack',sample('pack',x-nx+33+angle*(y-ny),y-ny+34))
  if(y>=53)add('shoes',sample('shoes',x,y))
  if(x<42 || y<49)add('skirt',sample('skirt',x-wx+33,y-wy+47))
  const t=Math.max(0,Math.min(1,(y-ny)/(wy-ny)))
  const axis=nx+(wx-nx)*t
  if(y>=ny-1&&y<=wy-1&&Math.abs(x-axis)<=8){
   const u=x-axis+33,v=33+14*t
   add('coat',sample('carry_coat',u,v))
  }
  // Follow the arm silhouettes, keeping wrists and fingertips uncovered.
  if(!base||y<ny+1)continue
  const red=base&255,green=base>>>8&255,blue=base>>>16&255
  if(red<green||red<blue+18)continue
  const side=x<axis?-1:1
  const ax=nx+side*6,bx=side<0?lx:rx,by=side<0?ly:ry
  const progress=(y-ny-1)/(by-ny-1)
  const distance=x-ax-progress*(bx-ax)
  if(progress<=1&&Math.abs(distance)<=3.4&&Math.abs(x-axis)>4){
   const shade=red<140?0xff463045:distance>1?0xff93899c:distance>0?0xffc2bcc5:0xffeee9ec
   add('coat',shade)
  }
 }
 return layers
})

fs.writeFileSync(dest,raw.slice(0,start)+JSON.stringify(rig)+raw.slice(end))
