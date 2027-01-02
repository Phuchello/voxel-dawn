// node wave.cjs DrinkData.luau OutfitData.luau
const fs=require('fs'),path=require('path'),{PNG}=require('pngjs'),assert=require('assert')
const [input,output]=process.argv.slice(2)
const text=fs.readFileSync(input,'utf8'),a=text.indexOf('[=[')+3,b=text.lastIndexOf(']=]')
const rig=JSON.parse(text.slice(a,b))
const sheet=PNG.sync.read(fs.readFileSync(path.join(__dirname,'AnhVuKhi/Wave-E/wave_E_v2.png')))
assert(sheet.width===1408&&sheet.height===704)
const art={}
for(const [key,spans] of rig.views.side[16]){
 const layer=art[key]=new Map()
 for(let i=0;i<spans.length;i+=3)for(let j=0;j<spans[i+1];j++)
  layer.set(spans[i]+j,rig.palette[spans[i+2]-1])
}
// Keep Grove's exact standing pose. Only the waving arm changes.
// Reuse the clean idle at both ends (the last source cell has a sparkle).
rig.waveEast=[0,1,2,3,4,5,6,0].map(k=>{
 const pose={pack:[],body:[],shoes:[],skirt:[],coat:[],hair:[]}
 for(let p=0;p<4096;p++){
  const x=p%64,y=p>>6
  const arm=k!==0&&y>=27&&y<50&&x>=(y<32?43:y<35?42:y<40?39:40)
  for(const key of Object.keys(pose)){
   if(arm&&(key==='body'||key==='coat'))continue
   const col=art[key].get(p)
   if(col)pose[key].push(p,col)
  }
  if(!arm)continue
  const u=(k%4)*352+Math.floor((x+.5)*5.5),v=(k>>2)*352+Math.floor((y+.5)*5.5)
  const c=sheet.data.readUInt32LE(4*(v*1408+u))
  if((c>>>24)<=145)continue
  pose.body.push(p,c)
  const r=c&255,g=c>>>8&255,blue=c>>>16&255
  const wrist=k===1||k===6?39:k===2||k===4?36:37
  if(y>=35&&(x<42||y>=wrist)&&x<=46&&r>blue+30&&g>80&&r>146)
   pose.coat.push(p,r<196?0xff93899c:g<175?0xffc2bcc5:0xffeee9ec)
 }
 return pose
})
fs.writeFileSync(output,text.slice(0,a)+JSON.stringify(rig)+text.slice(b))
