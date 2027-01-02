// Convert the supplied vertical sheets to the same RGBA span format as pickup-east.
const {PNG}=require('pngjs')
const fs=require('node:fs'),path=require('node:path'),assert=require('node:assert/strict')
const [dir,input,output]=process.argv.slice(2)
const data=fs.readFileSync(input,'utf8'),start=data.indexOf('[=[')+3,end=data.lastIndexOf(']=]')
const rig=JSON.parse(data.slice(start,end))
assert(rig.pickupWear && rig.pickupEast)
rig.pickupVertical={}
for(const view of ['front','back']){
 const back=view==='back'
 const img=PNG.sync.read(fs.readFileSync(path.join(dir,back?'pickup_N_sheet.png':'pickup_S_sheet.png')))
 assert(img.width===1024&&img.height===1024)
 const art={}
 for(const [name,spans] of rig.views[view][16]){
  const layer=art[name]=new Map()
  for(let i=0;i<spans.length;i+=3)
   for(let j=0;j<spans[i+1];j++)layer.set(spans[i]+j,rig.palette[spans[i+2]-1])
 }
 const poses=rig.pickupVertical[view]=[]
 // Head centre, crown, neckline, belt and the two wrist anchors.
 const anchors=back?[
  [32,6,32,34,32,48,21,46,43,46],[32,8,32,36,32,49,20,47,43,47],
  [33,13,32,39,32,50,19,50,44,54],[35,17,34,42,32,51,18,51,44,56],
  [33,12,32,38,32,50,19,50,43,52],[32,7,32,35,32,48,21,47,42,44],
  [32,6,32,34,32,48,21,46,42,45]
 ]:[
  [32,5,32,32,32,47,21,45,43,45],[32,8,32,34,32,48,21,47,43,47],
  [33,13,33,38,32,50,18,48,45,51],[33,16,33,41,32,51,17,50,46,55],
  [33,14,33,39,32,51,17,50,44,51],[32,8,32,35,32,49,21,47,42,45],
  [32,5,32,32,32,47,21,45,42,43]
 ]
 // Cell 8 is the empty-hand recovery. Use the game's native idle for that pose.
 for(const [k,[hx,hy,nx,ny,wx,wy,lx,ly,rx,ry]] of anchors.entries()){
  const body=[],wear={hair:[],coat:[],skirt:[],shoes:[],pack:[]}
  const cellX=k%4*256,sole=back?(k<4?479:991):(k<4?475:951)
  const scale=back?7.6:6.4
  for(let p=0;p<4096;p++){
   const x=p%64,y=p>>6
   const sx=Math.round(128+(x-32)*scale),sy=Math.round(sole-(61.5-y)*scale)
   let c=0
   if(sx>=0&&sx<256&&y<=61){
    c=img.data.readUInt32LE(4*(sy*1024+cellX+sx))
    if(c>>>24>=150)body.push(p,c)
    else c=0
   }
   function sample(name,u,v){
    const val=art[name].get(Math.round(v)*64+Math.round(u))
    if(val>>>24>=100)wear[name.endsWith('Shoe')?'shoes':name].push(p,val)
   }
   sample('hair',x-hx+32,y-hy+(back?6:5))
   const t=Math.max(0,Math.min(1,(y-ny)/(wy-ny)))
   const axis=Math.round(nx*(1-t)+wx*t)
   sample('pack',x-axis+32,33+(y-ny)*(back?16/(wy-ny+1):1))
   if(y>=ny-2&&y<=wy)sample('coat',x-axis+32,32+14*(y-ny)/(wy-ny))
   if(y<=55)sample('skirt',x-wx+32,46+(y-wy)*8/(55-wy))
   if(y>=53)sample(x<32?'lShoe':'rShoe',x,y)
   const side=x<axis?-1:1
   const u=(y-ny-1)/((side<0?ly:ry)-ny-1)
   const delta=x-((nx+side*7)*(1-u)+(side<0?lx:rx)*u)
   const red=c&255,blue=(c>>>16)&255
   if(u>=0&&u<1&&red>blue+20&&Math.abs(delta)<4&&Math.abs(x-axis)>5)
    wear.coat.push(p,red<135?0xff483648:delta>1?0xff998f9b:delta>0?0xffc6c0c8:0xffeee9ee)
  }
  poses.push({body,wear})
 }
}
fs.writeFileSync(output,data.slice(0,start)+JSON.stringify(rig)+data.slice(end))
