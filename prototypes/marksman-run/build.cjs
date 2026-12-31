// Node 22+ and pngjs 7. All coordinates are native texels, not screen pixels.
const fs=require('node:fs'), assert=require('node:assert/strict'), {PNG}=require('pngjs')
const read=file=>PNG.sync.read(fs.readFileSync(file+'.png'))
const png=(width=80,height=80)=>new PNG({width,height})
const save=(key,p)=>fs.writeFileSync(key+'.png',PNG.sync.write(p))
const get=(p,x,y)=>p.data.readUInt32BE(4*(p.width*y+x))
function put(p,x,y,c){
 if((c&255)<128)return
 assert(x>=0&&x<p.width&&y>=0&&y<p.height)
 p.data.writeUInt32BE(c,4*(p.width*y+x))
}
const art=read('wardrobe'), round=Math.round
const names=['base','jacket','coat','scarf','hair','capHair','cap','boots','hands']
const sheets=Object.fromEntries(names.map(k=>[k,png(640,160)]))
const poses=[], demo=png(640,480)
const bob=[0,1,0,-1,0,1,0,-1], lift=[0,0,0,0,1,4,7,4], travel=[0,0,0,0,-2,-3,0,3]
const arm=[0,2,3,2,0,-2,-3,-2]
const loop=(v)=>((v%8)+8)%8
function each(fn){for(let y=0;y<80;y++)for(let x=0;x<80;x++)fn(x,y)}
for(let dir=0;dir<2;dir++){
 const key=dir?'back':'front',src=read(key)
 const wardrobe=(layer,x,y)=>get(art,80*layer+x,dir*80+y)
 for(let f=0;f<8;f++){
  const dy=bob[f], ox=f*80,oy=dir*80
  const plot=(k,x,y,c)=>{if(c&255){assert(x>=0&&x<80&&y>=0&&y<80);put(sheets[k],ox+x,oy+y,c)}}
  const meta={direction:key,frame:f,head:[40,23+dy],shoulders:[[33,42+dy],[47,42+dy]],hip:[40,56+dy],hands:[],feet:[],support:f<4?'screenLeft':'screenRight'}
  each((x,y)=>{
   const c=get(src,x,y)
   if(y<59 && !(y>=42 && (x<32 || x>47)))plot('base',x,y+dy,c)
   for(const [k,col] of [['hair',3],['capHair',5],['cap',7]])plot(k,x,y+dy-1,wardrobe(col,x,y))
  })
  for(let side=0;side<2;side++){
   const q=loop(f+side*4), sign=side?1:-1, dx=travel[q]*sign, rise=lift[q]
   const ax=round(arm[q]*0.7), ay=-Math.max(0,arm[q])*2+Math.max(0,-arm[q])
   meta.hands.push([(side?51:28)+ax,57+dy+ay])
   meta.feet.push([(side?47:32)+dx,76-rise])
   // Inverse-map legs so the hip remains attached during compression.
   for(let y=58+dy;y<=76-rise;y++){
    const t=(y-58-dy)/(18-rise-dy)
    const v=round(58+t*18),sx=round(dx*t)
    for(let x=side?40:29;x<(side?52:40);x++){
     if(v<62&&(x<31||x>48))continue
     const c=get(src,v<62?Math.min(48,Math.max(31,x)):x,v)
     plot('base',x+sx,y,c)
     if(v>=70 && (c&255)){
      const r=c>>>24
      plot('boots',x+sx,y,r>120?0xb37548ff:r>42?0x654235ff:0x241c2eff)
     }
    }
   }
   for(let y=42+dy;y<=61+dy+ay;y++){
    const t=(y-42-dy)/(19+ay)
    const v=round(42+19*t)
    for(let x=side?48:22;x<(side?58:32);x++){
     const c=get(src,x,v),xx=x+round(ax*t)
     plot('base',xx,y,c)
     if(v>=54)plot('hands',xx,y,c)
     if(v<54&&(c&255)){
      const r=c>>>24
      plot('coat',xx,y,r>80?0x915531ff:r>44?0x593124ff:0x21182aff)
      plot('jacket',xx,y,r>80?0x357083ff:r>44?0x243b52ff:0x19172bff)
     }
    }
   }
  }
  // Reuse the two original coat panels and isolate the loose scarf.
  each((x,y)=>{
   if(y<41||y>69)return
   const c=wardrobe(1,x,y),d=wardrobe(2,x,y)
   const lag=arm[loop(f-1)]
   if(x<29&&y<=50&&(c>>>8&255)>(c>>>24)){
    plot('scarf',x+4,y+dy+round(lag*(29-x)/14),c)
   }
   if(x>=30&&x<=50&&y>=42&&y<=56){
    plot('jacket',x,y+dy,d)
   }
   if(!(y>=55 && y<=62 && (x<31||x>50))&&y>=43&&((y<60&&x>=30&&x<=50)||(y>=60&&x>=24&&x<=56 && (x<=33||x>=48||dir&&y<=64)))){
    let hem=round(Math.max(0,y-58)/11*lag)
    plot('coat',x+hem,y+dy,c)
   }
  })
  // Collar adapted from the existing sprite. No part of the scarf in the base layer.
  for(let y=40;y<=44;y++)for(let x=29;x<=50;x++){
   const c=wardrobe(0,x,y)
   if((c&255)&&((c>>>8&255)>(c>>>24)||y>=42))plot('scarf',x,y+dy,c)
  }
  meta.grip=meta.hands[1]
  meta.muzzle=[meta.grip[0]+48,meta.grip[1]-10]
  poses.push(meta)
  for(const [row,keys] of [
    ['base'],['base','jacket','hair','hands'],['base','boots','coat','scarf','capHair','cap','hands']
  ].entries()){
    for(const k of keys)each((x,y)=>put(demo,ox+x,(row*2+dir)*80+y,get(sheets[k],ox+x,oy+y)))
  }
 }
}
fs.mkdirSync('layers',{recursive:true})
for(const [k,v] of Object.entries(sheets))save('layers/'+k,v)
save('Run-1x',demo)
fs.writeFileSync('anchors.json',JSON.stringify({cell:80,studs:5,origin:'top left, zero based',poses},null,2)+'\n')
// Pack sparse RGBA texels into an offline Studio ModuleScript.
function bytes(t){
 return 'buffer.fromstring("'+Buffer.from(t).toString('hex').replace(/../g,'\\x$&')+'")'
}
const rig=poses.map((pose,i)=>{
 const fields=names.map(k=>{
  const arr=[]
  each((x,y)=>{
   const c=get(sheets[k],i%8*80+x,(i>>3)*80+y)
   if(c&255)arr.push(x,y,c>>>24,c>>>16&255,c>>>8&255,255)
  })
  return k+'='+bytes(arr)
 })
 return '{left={'+pose.hands[0]+'},right={'+pose.hands[1]+'},'+fields.join(',\n')+'}'
})
fs.writeFileSync('Sprites.luau','return {rifle='+bytes(read('rifle').data)+', poses={\n'+rig.join(',\n')+'}}\n'.replace(':','='))
// Keep generated Studio modules small enough to inspect individually.
fs.mkdirSync('Packed',{recursive:true})
rig.forEach((p,i)=>fs.writeFileSync('Packed/P'+(i+1)+'.luau','return '+p))
fs.writeFileSync('Packed/init.luau','return {rifle='+bytes(read('rifle').data)+', poses={'+rig.map((_,i)=>'require(script.P'+(i+1)+')').join(',')+'}}')
for(const key of ['front','back']){
 const src=read(key),big=png(800,800)
 for(let y=0;y<800;y++)for(let x=0;x<800;x++){
  const c=get(src,Math.floor(x/10),Math.floor(y/10))
  put(big,x,y,c&255?c:0xff00ffff)
 }
 save('RUN-'+key,big)
}
