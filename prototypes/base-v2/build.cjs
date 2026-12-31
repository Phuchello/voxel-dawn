const fs=require('node:fs'), assert=require('node:assert/strict')
const {PNG}=require('pngjs'),{GIFEncoder}=require('gifenc')
const {draw,colors,parts,poses}=require('./art.cjs')
const {nearLeg,farLeg}=require('./stride.cjs')
const palette=colors.map((s,i)=>i?Buffer.from(s+'ff','hex'):Buffer.alloc(4))
const names=['Plain','M02','F02','Hazel','Onyx']
const out='export/'
fs.mkdirSync(out+'layers',{recursive:true})
function stamp(p,src,x,y,k=1){
 src.forEach((c,n)=>{
  if(c)for(let b=0;b<k;b++)for(let a=0;a<k;a++)
   palette[c].copy(p.data,4*((y+Math.floor(n/48)*k+b)*p.width+x+(n%48)*k+a))
 })
}
const save=(name,p)=>fs.writeFileSync(out+name+'.png',PNG.sync.write(p))
const png=(width,height)=>new PNG({width,height})
const merge=l=>Object.values(l).reduce((res,a)=>{a.forEach((v,i)=>{if(v)res[i]=v});return res},new Uint8Array(2304))
const frames=[],dict=new Map(),sprites=[],byLayer={}
const contact=png(960,384),large=png(1920,768),atlas=png(672,960)
const strideSheet=png(8*144,2*144)
for(let y=0;y<20;y++){
 const elf=y>=10,back=y%10>=5,style=y%5
 const name=names[style]+(back?'-rear':'-front')+(elf?'-elf':'')
 const sheet=png(80*14,80)
 for(let f=0;f<14;f++){
  const l=draw(style,back,elf,f),flat=merge(l)
  if(style===2&&!elf&&f>=3&&f<=10)stamp(strideSheet,flat,(f-3)*144,back?144:0,3)
  const ids=parts.map(k=>{
   const a=l[k],hash=Buffer.from(a).toString('base64')
   if(!dict.has(hash)){
    const spans=[]
    for(let n=0;n<a.length;){
     const c=a[n],start=n++
     while(n<a.length&&a[n]===c)n++
     if(c)spans.push(start,n-start,c)
    }
    dict.set(hash,sprites.push(spans))
   }
   byLayer[k]??=png(672,960)
   stamp(byLayer[k],a,48*f,48*y)
   return dict.get(hash)
  })
  assert(!flat.slice(45*48).some(Boolean))
  assert.equal(flat.slice(44*48,45*48).some(Boolean),poses[f]!=='flight')
  if(f>=3&&f<=10){
   const j=f-3,leg=j<4?farLeg:nearLeg
   if(j%4<3){
    const pivot=leg[j][2]
    assert.equal(l[j<4?'legR':'legL'][44*48+pivot],1,'Missing plant')
    assert.equal(pivot+4*(j%4),leg[j<4?0:4][2],'Sliding plant in stride study')
   }
  }
  if(elf)assert.deepEqual(ids.filter((_,j)=>j!==7),frames[y*14+f-140].filter((_,j)=>j!==7))
  frames.push(ids)
  stamp(atlas,flat,f*48,y*48)
  stamp(sheet,flat,80*f+16,32)
  if(!f){
   const one=png(80,80);stamp(one,flat,16,32);save(name,one)
   if(!elf)stamp(contact,flat,style*192,back*192,4)
   if(!elf)stamp(large,flat,style*384,back*384,8)
  }
 }
 save('Motion-'+name,sheet)
}
for(const k of parts)save('layers/'+k,byLayer[k])
save('Atlas',atlas);save('Lineup',contact)
save('Stride',strideSheet)
save('Lineup-8x',large)
const seq=[0,0,1,1,2,0,3,4,5,6,7,8,9,10,3,4,5,6,7,8,9,10,11,12,13,0]
const review=GIFEncoder()
for(let tick=0;tick<16;tick++){
 const w=144,h=48,canvas=new Uint8Array(w*h)
 for(let x=0;x<w;x++){
  canvas[45*w+x]=11
  if((x+tick*4)%16===0)canvas[46*w+x]=11
 }
 for(const [i,s] of [2,1,3].entries()){
  const frame=merge(draw(s,i===2,i===1,tick%8+3))
  frame.forEach((c,j)=>{if(c)canvas[Math.floor(j/48)*w+i*48+j%48]=c})
 }
 const big=new Uint8Array(w*h*16)
 for(let i=0;i<big.length;i++)big[i]=canvas[Math.floor(i/w/16)*w+Math.floor(i%(w*4)/4)]
 review.writeFrame(big,w*4,h*4,{palette:[[173,198,219],...palette.slice(1).map(c=>Array.from(c.slice(0,3)))],delay:tick%2?130:120,repeat:0})
}
review.finish()
fs.writeFileSync(out+'Classic-run.gif',review.bytes())
for(const k of [1,3]){
 const g=GIFEncoder(),w=192*k
 for(const [j,f] of seq.entries()){
  const pix=new Uint8Array(192*48),buf=new Uint8Array(w*48*k)
  const cells=[[1,0,0],[2,0,1],[3,1,0],[4,1,1]]
  cells.forEach(([s,b,e],i)=>merge(draw(s,b,e,f)).forEach((c,n)=>{pix[Math.floor(n/48)*192+48*i+n%48]=c}))
  for(let n=0;n<buf.length;n++)buf[n]=pix[Math.floor(n/w/k)*192+Math.floor(n%w/k)]
  g.writeFrame(buf,w,48*k,{palette:[[147,171,197],...palette.slice(1).map(c=>Array.from(c.slice(0,3)))],delay:j%2?130:120,repeat:0})
 }
 g.finish();fs.writeFileSync(out+'Preview-'+k+'x.gif',g.bytes())
}
const rgb=palette.map(c=>c.readUInt32LE())
fs.writeFileSync(out+'Rig.json',JSON.stringify({names,parts,poses,rgb,frames,sprites}))
console.log('PASS',frames.length,'poses,',sprites.length,'distinct pieces, ear swap, ground and flight')
const rig='game:GetService("HttpService"):JSONDecode([=['+fs.readFileSync(out+'Rig.json','utf8')+']=])'
fs.writeFileSync('Rig.luau','return '+rig)
fs.writeFileSync('preview.luau',fs.readFileSync('Gallery.client.luau','utf8').replace('require(script.Rig)',rig))
