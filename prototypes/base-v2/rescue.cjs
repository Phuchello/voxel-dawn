const fs=require('fs'),assert=require('node:assert/strict')
const [input,out]=process.argv.slice(2)
const raw=fs.readFileSync(input,'utf8'),start=raw.indexOf('[=[')+3,end=raw.lastIndexOf(']=]')
const rig=JSON.parse(raw.slice(start,end))
const sheets=rig.rescue={}
for(const [key,file,cols,scale,ground] of [
 ['down','down_E.webp',3,8,[480,480,474,473,472,472]],
 ['rise','revive_E.png',4,7,[473,472,473,472,472,472,472]],
 ['help','assist_E.png',4,7.4,Array(7).fill(480)]
]){
 const data=fs.readFileSync(out+'.'+file+'.bgra')
 assert.equal(data.length,4194304)
 sheets[key]=ground.map((base,k)=>{
  const x0=Math.round(k%cols*1024/cols),w=Math.round((k%cols+1)*1024/cols)-x0
  const y0=k>=cols?512:0
  const layer=[]
  for(let p=0;p<4096;p++){
   const sx=Math.floor(w/2+(p%64-31.5)*scale), sy=Math.floor(base+((p>>6)-61.5)*scale)
   if(sx<0||sx>=w||sy<0||sy>=512)continue
   const i=4*((sy+y0)*1024+sx+x0),b=data[i],g=data[i+1],r=data[i+2],a=data[i+3]
   if(a<160||key==='down'&&Math.max(r,g,b)-Math.min(r,g,b)<4&&r<160)continue
   layer.push(p,(r|g<<8|b<<16|a<<24)>>>0)
  }
  assert(layer.length>900)
  return layer
 })
}
// Reuse Grove's side wardrobe art. Per pose: crown x/y, waist x/y,
// left/right footwear centers and the lower limit of each sleeve.
const anchors={
 down:[[31,10,32,48,27,39,44,44],[32,12,31,49,26,38,44,44],[32,15,30,52,24,40,47,48],
 [34,18,27,53,20,39,56,54],[31,18,29,55,37,45,55,48],[30,18,29,55,37,45,55,48]],
 rise:[[30,19,29,55,37,45,55,48],[30,19,29,55,37,45,55,45],[31,18,26,54,23,43,55,45],
 [32,20,28,53,24,39,50,46],[32,10,30,48,25,39,48,43],[31,7,32,46,26,39,46,44],[31,5,32,45,26,39,44,43]],
 help:[[33,16,27,51,22,39,51,50],[33,12,31,49,25,38,46,46],[33,12,31,49,25,38,46,46],
 [33,9,32,47,24,41,43,43],[31,6,31,46,24,40,42,41],[31,5,31,45,25,39,44,42],[31,5,31,45,25,39,44,43]]
}
const art={}
for(const [name,spans] of rig.views.side[16]){
 const target=art[name]=new Map()
 for(let i=0;i<spans.length;i+=3)for(let j=0;j<spans[i+1];j++)target.set(spans[i]+j,rig.palette[spans[i+2]-1])
}
const wear=rig.rescueWear={}
for(const [name,seq] of Object.entries(anchors)){
 wear[name]=seq.map(([hx,hy,wx,wy,lx,rx,near,far],k)=>{
  const base=sheets[name][k],body=new Map()
  for(let i=0;i<base.length;i+=2)body.set(base[i],base[i+1])
  const layers={hair:[],shoes:[],skirt:[],coat:[],pack:[]}
  const brace=(name==="down"&&k===3)||(name==="rise"&&k===2)||name==="help"&&k===0
  for(let p=0;p<4096;p++){
   const x=p%64,y=p>>6,c=body.get(p)
   function add(layer,src,u,v){
    if(u<0||u>=64||v<0||v>=64)return
    const col=art[src].get(Math.round(v)*64+Math.round(u))
    if(col)layers[layer].push(p,col)
   }
   add('hair','hair',x-hx+32,y-hy+(hy>=9?7:6))
   const neck=hy+25,t=Math.max(0,Math.min(1,(y-neck)/(wy-neck)))
   const center=Math.round(hx*(1-t)+wx*t)
   add('pack','pack',x-Math.round((hx+wx)/2)+33,y-neck+32)
   const skin=c&&((c&255)>(c>>>16&255)+24)
   if(y>=wy-3&&y<=Math.min(wy+7,60)&&!(skin&&(y<wy+1||brace&&x>=26&&x<=34)))
    add('skirt','skirt',x-wx+33,42+(y-wy+3)*12/Math.min(10,63-wy))
   if(y>=54&&!(brace&&skin&&x>=26&&x<=34)){
    const right=x>=(lx+rx)/2
    const u=right?x-rx+39:x-lx+28
    if(right?u>=34:u<34)add('shoes','shoes',u,y)
   }
   if(y<neck-1||!c)continue
   if(!skin&&y<wy&&(c&255)>100) add('coat','carry_coat',x-center+33,32+t*14)
   if(skin && y>=neck+1 && y<(x<center?near:far) && (x<center-5||x>center+5||brace&&x<center+2) && x<41 && x>15 && y<wy+3){
    const col=(c&255)<140?0xff463045:(c>>>8&255)<160?0xff93899c:(c>>>8&255)<186?0xffc2bcc5:0xffeee9ec
    layers.coat.push(p,col)
   }
  }
  return layers
 })
}

fs.writeFileSync(out,raw.slice(0,start)+JSON.stringify(rig)+raw.slice(end))
