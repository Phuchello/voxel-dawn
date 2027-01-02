// node longbow.cjs WaveData.luau LongbowData.luau
const fs=require('fs'),path=require('path'),{PNG}=require('pngjs'),assert=require('assert')
const [input,output]=process.argv.slice(2)
const text=fs.readFileSync(input,'utf8'),a=text.indexOf('[=[')+3,b=text.lastIndexOf(']=]')
const rig=JSON.parse(text.slice(a,b)),idle=rig.waveEast[0]
const sheet=PNG.sync.read(fs.readFileSync(path.join(__dirname,'AnhVuKhi/Longbow-E/longbow_fire_E.png')))
assert(sheet.width===1408&&sheet.height===704)
function map(pairs){
 const out=new Map()
 for(let i=0;i<pairs.length;i+=2)out.set(pairs[i],pairs[i+1])
 return out
}
const coat=map(idle.coat),body=map(idle.body)
rig.longbowEast=Array.from({length:8},(_,k)=>{
 const rest=k===0||k===7,release=k===5||k===6
 const pose={pack:idle.pack,body:[],shoes:idle.shoes,skirt:idle.skirt,coat:[],hair:idle.hair,front:[]}
 // Source cells are 352 px across. Align the head and feet to the Grove side tile.
 const ox=k%4*352,oy=(k>>2)*352
 function read(x,y){return sheet.data.readUInt32LE(4*(x+ox+1408*(y+oy)))}
 for(let y=0;y<64;y++)for(let x=0;x<64;x++){
  const u=x-4,p=y*64+x
  let c=0
  if(u>=0){
   const sx=Math.floor((u+.5)*5.5),sy=Math.floor((y+.5)*5.5)
   c=read(sx,sy)
   // Preserve subpixel bow tips and the thin string through downsampling.
   if((c>>>24)<140)for(const [dx,dy] of [[-1,0],[1,0],[0,1],[0,-1]]){
    const v=read(sx+dx,sy+dy)
    if((v>>>24)>185){c=v;break}
   }
  }
  let r=c&255,g=c>>>8&255,b=c>>>16&255
  const top=y<29,legs=y>=47&&u<=38
  if(top||legs){
   if(body.has(p)&&(!legs||x>=24&&x<=42||y>=51))pose.body.push(p,body.get(p))
   if(top&&coat.has(p))pose.coat.push(p,coat.get(p))
  }
  if((c>>>24)<145)continue
  if(top&&u<39)continue
  if(legs&&!(rest&&u>=26&&u<=38&&y>=49&&u>37-(y-49)*.78))continue
  if(k===7&&u>=39&&u<=46&&y>=37&&y<=43&&r>240&&b>215)c=read(sx-12,sy)
  const skin=r>155&&r-b>50&&r-g>22
  const arrow=!release&&k!==7&& (rest?y>=39&&y<=42&&u>=29:y>=27&&y<=33&&u>=26&&u<60&&(!skin||u>35))
  const string=rest?Math.abs(u-(45-(y-20)*.62))<2&&!skin&&g>145:
   !release&&y>=31&&y<=57&&u>=24&&r>175&&g>150&&b>=110&&r-g<38&&g>b+10
  const front=top||legs||arrow||string||u>=40
  ;(front?pose.front:pose.body).push(p,(c&0xffffff)+0xff000000)
  if(front)continue
  // Only clothe torso and upper arms. Wrist and fingers retain the original skin.
  const fabric=!skin&&Math.abs(r-b)<40&&r>82&&u>=21&&u<=36&&y>=32
  const sleeve=skin&&(rest?y>=34&&y<=42&&(u<=21||u>=35&&u<=38):
    y>=(release?34:32)&&y<=37&&(u<=20||u>=35&&u<=39))
  if(fabric||sleeve){
   let tint=coat.get(p)
   if(sleeve)tint=g<145?0xff94879b:g<182?0xffc4bdc6:0xffeee9ec
   else if(!tint)continue
   pose.coat.push(p,tint)
  }
 }
 // Measured tip / nock / tip coordinates in the original 352 px cells.
 // Collapse the ivory stroke to one continuous texel instead of point-sampling gaps.
 const anchors=[
 [[272,94],[159,319]],[[223,31],[155,176],[226,305]],
 [[224,40],[145,171],[223,313]],[[224,40],[138,168],[223,314]],
 [[220,40],[138,168],[223,315]],[[226,40],[226,315]],
 [[229,40],[229,315]],[[272,98],[158,323]]
 ][k]
 for(let i=1;i<anchors.length;i++){
  const [ax,ay]=anchors[i-1],[bx,by]=anchors[i]
  for(let y=Math.floor(ay/5.5);y<Math.floor(by/5.5);y++){
   const sy=Math.floor((y+.5)*5.5),sx=Math.round(ax+(bx-ax)*(sy-ay)/(by-ay))
   let best=0
   for(let d=-4;d<=4;d++){
    const v=read(sx+d,sy),r=v&255,g=v>>>8&255,b=v>>>16&255
    if(v>>>24>125&&g>145&&r>=g&&r-g<38&&g>b+6&&g>(best>>>8&255))best=v
   }
   if(best)pose.front.push(64*y+4+Math.floor(sx/5.5),(best&0xffffff)+0xff000000)
  }
 }
 // Source hand and arrow-rest landmarks rounded to the 64px Grove tile.
 pose.mount=[
  [49,43,33,41,49,40],[53,32,32,33,53,29],[53,34,30,32,53,31],[53,34,29,31,53,31],
  [53,34,29,31,53,31],[53,34,45,31,53,31],[53,34,45,31,53,31],[49,43,41,39,49,40]
 ][k]
 return pose
})
fs.writeFileSync(output,text.slice(0,a)+JSON.stringify(rig)+text.slice(b))
