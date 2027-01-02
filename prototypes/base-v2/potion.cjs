// node potion.cjs VictoryWearFixData.luau OutfitData.luau
const fs=require('fs'),path=require('path'),{PNG}=require('pngjs'),assert=require('assert')
const [input,output]=process.argv.slice(2)
const text=fs.readFileSync(input,'utf8'),a=text.indexOf('[=[')+3,b=text.lastIndexOf(']=]')
const rig=JSON.parse(text.slice(a,b))
const sheet=PNG.sync.read(fs.readFileSync(path.join(__dirname,'AnhVuKhi/Potion-E/drink_E.png')))
assert(sheet.width===1408&&sheet.height===704)
const art={}
for(const [key,spans] of rig.views.side[16]){
 const layer=art[key]=new Map()
 for(let i=0;i<spans.length;i+=3)for(let j=0;j<spans[i+1];j++)
  layer.set(spans[i]+j,rig.palette[spans[i+2]-1])
}
// The last cell has a sparkle on the wrist. Return to the clean first pose.
rig.potionEast=[0,1,2,3,4,5,6,0].map(k=>{
 const pose={pack:[],body:[],shoes:[],skirt:[],coat:[],hair:[]}
 const tilt=k===4
 for(let p=0;p<4096;p++){
  const x=p%64,y=p>>6
  const u=(k%4)*352+Math.floor((x+.5)*5.5),v=(k>>2)*352+Math.floor((y+.5)*5.5)
  const c=sheet.data.readUInt32LE(4*(v*1408+u))
  function stamp(key,color){if((color>>>24)>145)pose[key].push(p,color)}
  const arm=x>=38&&y>=33&&y<=49
  const face=y<=32
  stamp('body',face||arm?c:art.body.get(p))
  for(const key of ['pack','shoes','skirt']){
   if(key==='skirt'&&arm&&x>=41)continue
   stamp(key,art[key].get(p))
  }
  const hair=art.hair.get(tilt?p+3-64:p)
  if(!(x>=35&&y>=24&&k>=3&&k<=5&&(c>>>24)>145))stamp('hair',hair)
  if(!arm && !(tilt&&x>=42&&x<=45&&y>=31)){stamp('coat',art.coat.get(p));continue}
  // Cut each sleeve at the wrist, clear of the red glass and gripping fingers.
  const limit=[44,43,42,39,36,41,43][k]
  const r=c&255,g=c>>>8&255,blue=c>>>16&255
  const cuff=tilt ? (y>=31&&x<=45) : (y>=34&&x<=(k===3&&y>=36?45:k===5&&y>=39?44:42))
  if(cuff&&y<=limit&&r>blue+30&&g>80&&r>146&&(k!==5||x<=41||y>=39))
   stamp('coat',r<196?0xff93899c:g<175?0xffc2bcc5:0xffeee9ec)
  else if(x<=39&&g>110&&Math.abs(r-blue)<32)stamp('coat',art.carry_coat.get(p))
 }
 return pose
})
fs.writeFileSync(output,text.slice(0,a)+JSON.stringify(rig)+text.slice(b))
