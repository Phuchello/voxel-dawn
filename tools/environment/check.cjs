const assert=require('node:assert/strict')
const path=require('node:path')
const fs=require('node:fs')
const {PNG}=require('pngjs')
process.chdir(path.resolve(__dirname,'../..'))
const read=p=>PNG.sync.read(fs.readFileSync(p))
const atlas=require('../../assets/environment/atlas.json')
const sources=require('../../assets/environment/sources.json')
const manifest=require('../../assets/sprites/package_a/atlas_manifest.json')
const sheet=read('assets/sprites/package_a/'+atlas.atlas)
const mask=new Set()
let count=0,animated=0
for(const [name,frames] of Object.entries(atlas.rects)){
  const encoded=new Set()
  for(const {offset:[x,y],size:[w,h]} of frames){
    assert(x>0&&y>0&&x+w<sheet.width&&y+h<sheet.height,name)
    const p=new PNG({width:w,height:h})
    PNG.bitblt(sheet,p,x,y,w,h,0,0)
    assert(p.data.some((a,i)=>i%4===3&&a>0),name)
    for(let dy=-1;dy<=h;dy++)for(let dx=-1;dx<=w;dx++){
      const off=(y+dy)*sheet.width+x+dx
      assert(!mask.has(off),name+' overlap')
      mask.add(off)
      if(dx<0||dx===w||dy<0||dy===h)assert.equal(sheet.data[4*off+3],0,name+' bleed')
    }
    encoded.add(p.data.toString('base64'))
    count++
  }
  if(frames.length>1){
    assert.equal(frames.length,8)
    assert.equal(encoded.size,8,name+' duplicate frames')
    animated++
  }
}
assert.equal(count,manifest.atlases[atlas.atlas].frameCount)
assert.equal(animated,7)

assert.equal(sources.length,60)
for(const s of sources){
  const im=read('assets/environment/'+s.path)
  const rect=atlas.rects[s.key][0]
  const crop=new PNG({width:s.width,height:s.height})
  PNG.bitblt(sheet,crop,...rect.offset,...rect.size,0,0)
  assert(im.data.equals(crop.data),s.key)
  for(let i=0;i<im.data.length;i+=4){
    const r=im.data[i],g=im.data[i+1],b=im.data[i+2],a=im.data[i+3]
    if(s.kind==='tile')assert.equal(a,255,s.key)
    if(a){
      assert(Math.min(r,b)-g<60,s.key+' matte')
      if((i/4)%s.width>s.width*.86&&Math.floor(i/4/s.width)>s.height*.86)
        assert(Math.min(r,g,b)<190,s.key+' inspect corner')
    }
  }
}
for(const e of Object.values(manifest.entities))for(const c of Object.values(e.clips)){
  assert(manifest.atlases[c.atlas],c.atlas)
  if(c.atlas===atlas.atlas)assert(Object.values(atlas.rects).some(f=>JSON.stringify(f)===JSON.stringify(c.frames)))
}
console.log('PASS',sources.length,'assets,',count,'atlas cells,',animated,'animated loops')
