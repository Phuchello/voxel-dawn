// Render the serialized Studio data for a 1x / 3x review before Play.
const fs=require('node:fs'),path=require('node:path'),{PNG}=require('pngjs')
const assert=require('node:assert/strict')
const dir=process.argv[2]
const {palette,views,mounts,aim,magic,reload,swap}=JSON.parse(fs.readFileSync(path.join(dir,'OutfitData.luau'),'utf8').split('[=[')[1].split(']=]')[0])
const swaps=new PNG({width:768,height:768})
for(const [row,view] of ['side','front','back'].entries()){
  const poses=swap[view]
  for(const [dir,[from,to]] of [['rifle','staff'],['staff','rifle']].entries()){
    const ready=(to==='staff'?magic.banks:aim)[[18,29,7][row]].stages[0]
    const sequence=[...poses[from],poses.clear,poses[to][1],poses[to][0],ready]
    sequence.forEach(({parts,mount},i)=>{
      const items=parts.filter(([key])=>key==='rifle'||key==='staff')
      assert.deepEqual(items.map(([key])=>key),i===2?[]:[i<2?from:to])
      if(i===2)assert.deepEqual(mount,{})
      else for(const point of [mount.grip,mount.support]){
        const p=point[1]*64+point[0]
        for(const [,data] of [...items,parts.find(([k])=>k==='holdHands')])
          assert(data.some((s,j)=>j%3===0 && p>=s && p<s+data[j+1]),view+' '+i+' contact')
      }
      const draw=([,data])=>{
        for(let j=0;j<data.length;j+=3)for(let p=data[j];p<data[j]+data[j+1];p++){
          const dest=2*((64*(2*row+dir)+(p>>6))*swaps.width+64*i+p%64)
          for(const offset of [0,1,768,769])swaps.data.writeUInt32LE(palette[data[j+2]-1],4*(dest+offset))
        }
      }
      for(const layer of views[view][16]){
        const k=layer[0]
        if(k==='rifle')parts.forEach(draw)
        else if(!/^hold|Arm$|Sleeve$|Foot$|^skirt$/.test(k) && !(view==='side'&&['body','coat'].includes(k)))draw(layer)
      }
    })
  }
}
fs.writeFileSync(path.join(dir,'Switch.png'),PNG.sync.write(swaps))
console.log('PASS: 36 weapon switch poses, hand contacts and layer counts')
assert.equal(reload.length,12)
assert.deepEqual(reload[11],aim[18].stages[0])
const sheet=new PNG({width:768,height:576})
reload.forEach(({mount,parts},i)=>{
  const pix=new Uint32Array(4096).fill(0xff30211c)
  const draw=([,data])=>{
    for(let j=0;j<data.length;j+=3)pix.fill(palette[data[j+2]-1],data[j],data[j]+data[j+1])
  }
  for(const [name,data] of views.side[16]){
    if(name==='rifle')parts.forEach(draw)
    else if(!/^hold|Arm$|Sleeve$|Foot$|^(body|coat|skirt)$/.test(name))draw([name,data])
  }
  for(const [name,[x,y]] of [['holdHands',mount.support],['holdHands',mount.grip],['rifle',mount.grip]]){
    const spans=parts.find(([k])=>k===name)[1]
    assert(spans.some((v,j)=>j%3===0 && v<=64*y+x && v+spans[j+1]>64*y+x),i+' '+name)
  }
  for(let y=0;y<192;y++)for(let x=0;x<192;x++)
    sheet.data.writeUInt32LE(pix[Math.floor(y/3)*64+Math.floor(x/3)],4*((Math.floor(i/4)*192+y)*768+i%4*192+x))
})
fs.writeFileSync(path.join(dir,'Reload.png'),PNG.sync.write(sheet))
assert.equal(aim.length,37)
for(const bank of aim){
  assert.equal(bank.stages.length,3)
  for(const {parts,mount} of bank.stages){
    const pixels=name=>{
      const spans=parts.find(([key])=>key===name)[1], result=new Set()
      for(let i=0;i<spans.length;i+=3)for(let j=0;j<spans[i+1];j++)result.add(spans[i]+j)
      return result
    }
    const gun=pixels('rifle'),hands=pixels('holdHands')
    for(const [key,[x,y]] of Object.entries(mount)){
      if(key!=='muzzle')assert(hands.has(y*64+x))
      assert([...gun].some(i=>Math.abs(i%64-x)<=1&&Math.abs(Math.floor(i/64)-y)<=1))
    }
    if(bank.view==='back')assert(mount.muzzle[0]>=51)
  }
}
console.log('PASS: 37 aim directions x 3 recoil stages')
const zoom=new PNG({width:192*5,height:192*3})
const strip=new PNG({width:1024,height:384})
const sample=[16,0,4,8,12]
for(const [row,v] of ['side','front','back'].entries()){
  for(const [f,pose] of views[v].entries()){
    const {grip,support,muzzle}=mounts[v][f]
    const mask=new Set()
    const gun=pose.find(([k])=>k==='rifle')[1]
    for(let i=0;i<gun.length;i+=3)for(let n=0;n<gun[i+1];n++)mask.add(gun[i]+n)
    for(const [x,y] of [grip,support,muzzle]){
      assert([...mask].some(i=>Math.abs(x-i%64)<=1 && Math.abs(y-Math.floor(i/64))<=1),v+' '+f+' mount off rifle')
    }
    for(const coat of [true,false]){
      const pixels=new Uint32Array(4096)
      for(const [key,spans] of pose){
        if(/Foot$|^skirt$/.test(key))continue
        if(/Arm$|Sleeve$/.test(key)&&(!key.startsWith('hold')||coat!==key.endsWith('Sleeve')))continue
        if(!coat && /coat$|^pack$/.test(key))continue
        if(v==='side'&&f===16&&['body','coat'].includes(key))continue
        for(let i=0;i<spans.length;i+=3)pixels.fill(palette[spans[i+2]-1],spans[i],spans[i]+spans[i+1])
      }
      for(let i=0;i<4096;i++){
        const x=i%64,y=Math.floor(i/64)
        if(f<16)strip.data.writeUInt32LE(pixels[i],4*((row*128+(coat?0:64)+y)*1024+64*f+x))
        if(sample.includes(f)&&coat===(sample.indexOf(f)%2===0)){
          for(let a=0;a<3;a++)for(let b=0;b<3;b++)
            zoom.data.writeUInt32LE(pixels[i]||0xff4a3840,4*((row*192+y*3+a)*zoom.width+192*sample.indexOf(f)+3*x+b))
        }
      }
    }
  }
}
for(const [name,img] of [['Rifle-poses',zoom],['Rifle-1x',strip]])fs.writeFileSync(path.join(dir,name+'.png'),PNG.sync.write(img))
console.log('PASS: 51 poses, 153 rifle mount checks')

// Render the same layer order as Outfit.paint with the skirt, shoes and pack enabled.
assert(magic.flash.length && magic.bolt.length)
assert.equal(magic.banks.length,37)
for(const {stages} of magic.banks){
  assert.equal(stages.length,15)
  const arc=[4,5,6,7,8,1,9,2,10,11,12,13,14,0]
  for(let i=1;i<arc.length;i++){
    const a=stages[arc[i-1]].mount,b=stages[arc[i]].mount
    for(const key of ['support','seed','grip']){
      assert(Math.hypot(a[key][0]-b[key][0],a[key][1]-b[key][1])<=3.2,key+' jumped')
    }
  }
  for(const pose of [1,9,10,11])assert.deepEqual(stages[pose].mount.seed,stages[2].mount.seed)
  for(const {mount,parts} of stages){
    const hasPixel=(name,[x,y])=>{
      const data=parts.find(([key])=>key===name)[1]
      for(let i=0;i<data.length;i+=3)
        if(data[i]<=64*y+x && 64*y+x<data[i]+data[i+1])return true
      return false
    }
    assert(hasPixel('staff',mount.seed) && hasPixel('staff',mount.grip))
    assert(hasPixel('staff',mount.support),'support hand detached from staff')
    assert(hasPixel('holdHands',mount.grip) && hasPixel('holdHands',mount.support))
    assert(!mount.muzzle)
  }
}
const review=new PNG({width:8*64,height:4*64})
for(const [row,dir] of [18,0,18,0].entries()){
  const banks=row<2?aim:magic.banks
  const {view,stages}=banks[dir]
  console.log(row<2?'Rifle':'Dawnroot',view,stages[0].mount)
  for(const [col,stage] of [0,1,2,row<2?1:3,0,1,2,0].entries()){
    const pose=views[view][col<4?16:(col-4)*4]
    let inserted=false
    const draw=([key,s])=>{
      if(/Foot$|Arm$/.test(key)||(!key.startsWith('hold')&&key.endsWith('Sleeve')))return
      if(view==='side'&&col<4&&['body','coat'].includes(key))return
      for(let i=0;i<s.length;i+=3)for(let p=s[i];p<s[i]+s[i+1];p++){
        const y=(p>>6)+(key.startsWith('hold')||key==='rifle'||key==='staff'?col<4?0:-1:0)
        review.data.writeUInt32LE(palette[s[i+2]-1],4*((row*64+y)*review.width+col*64+p%64))
      }
    }
    for(const layer of pose){
      if(layer[0]==='rifle'||layer[0].startsWith('hold')){
        if(!inserted)stages[stage].parts.forEach(draw)
        inserted=true
      }else draw(layer)
    }
    assert(inserted)
  }
}
fs.writeFileSync(path.join(dir,'Weapons-1x.png'),PNG.sync.write(review))
console.log('PASS: 37 staff directions x 15 poses, palm arc, grip and steady release')

// Keep the source PNGs intact. Export the actual Studio pixels without hands or VFX.
const contrast=new PNG({width:512,height:512})
for(let y=0;y<512;y++)for(let x=0;x<512;x++){
  const c=review.data.readUInt32LE(4*((y%256)*512+x))
  contrast.data.writeUInt32LE(c||(y<256?0xff30221c:0xffeeeef4),4*(y*512+x))
}
fs.writeFileSync(path.join(dir,'Weapons-contrast.png'),PNG.sync.write(contrast))
for(const [key,banks,layer] of [['rifle',aim,'rifle'],['staff',magic.banks,'staff']]){
  for(const [direction,index] of [['E',18],['N',0]]){
    const pose=banks[index].stages[0]
    const pixels=new PNG({width:64,height:64})
    const s=pose.parts.find(([name])=>name===layer)[1]
    for(let i=0;i<s.length;i+=3)for(let j=0;j<s[i+1];j++){
      const rgba=palette[s[i+2]-1]
      assert.equal(rgba>>>24,255)
      pixels.data.writeUInt32LE(rgba,4*(s[i]+j))
    }
    fs.writeFileSync(path.join(dir,key+'-clean-'+direction+'.png'),PNG.sync.write(pixels))
  }
}
