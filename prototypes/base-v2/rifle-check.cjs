// Render the serialized Studio data for a 1x / 3x review before Play.
const fs=require('node:fs'),path=require('node:path'),{PNG}=require('pngjs')
const assert=require('node:assert/strict')
const dir=process.argv[2]
const {palette,views,mounts,aim}=JSON.parse(fs.readFileSync(path.join(dir,'OutfitData.luau'),'utf8').split('[=[')[1].split(']=]')[0])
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
