// Run from this folder with npm run build. Only normalized project PNGs are required.
const fs = require('node:fs'), path = require('node:path'), assert = require('node:assert/strict')
const { PNG } = require('pngjs')
const { GIFEncoder, quantize, applyPalette } = require('gifenc')
process.chdir(path.resolve(__dirname, '../..'))
const art = 'assets/environment/', pkg = 'assets/sprites/package_a/'
const list = JSON.parse(fs.readFileSync(art+'sources.json'))
const read = name => PNG.sync.read(fs.readFileSync(name))
const write = (name,img) => fs.writeFileSync(name,PNG.sync.write(img))
const blank = (width,height) => new PNG({width,height})
const input = {}
for(const {key,path,width,height} of list){
  const im=read(art+path)
  assert.equal(im.width,width)
  assert.equal(im.height,height)
  assert(!input[key])
  input[key]=im
}
assert.equal(Object.keys(input).length,60)
const manifest = JSON.parse(fs.readFileSync(pkg+'atlas_manifest.json'))
const atlas='atlas_env_package_a.png'
const entities=manifest.entities
const glow=blank(64,64)
const oldRect=entities.env_arena_pack.clips.glow_pool.frames[0]
PNG.bitblt(read(pkg+atlas),glow,...oldRect.offset,64,64,0,0)
function composite(dst,src,ox,oy){
  for(let y=0;y<src.height;y++) for(let x=0;x<src.width;x++){
    const i=(y*src.width+x)*4, u=x+ox,v=y+oy
    if(u<0||v<0||u>=dst.width||v>=dst.height||!src.data[i+3])continue
    src.data.copy(dst.data,4*(v*dst.width+u),i,i+4)
  }
}
function frames(n,fn){return Array.from({length:n},(_,i)=>fn(i,2*Math.PI*i/n))}
function candles(key,limit){
  return frames(8,(i,t)=>{
    const src=input[key],im=blank(src.width,src.height)
    composite(im,src,0,0)
    for(let y=0;y<limit;y++)for(let x=0;x<im.width;x++){
      const j=(y*im.width+x)*4,p=im.data
      if(!p[j+3]||p[j]<135||p[j]<p[j+2]*1.35)continue
      const d=Math.round(19*Math.sin(t+y*.32)+10*Math.cos(2*t+x*.35))
      p[j+1]=Math.max(0,Math.min(255,p[j+1]+d))
      p[j+2]=Math.max(0,Math.min(255,p[j+2]+d))
    }
    return im
  })
}
// Animate emitted light and drifting cinders independently of the stonework.
const flames=frames(8,(i,t)=>{
  const im=blank(48,64)
  composite(im,input.hearth_flame,6,16)
  for(let y=16;y<64;y++)for(let x=0;x<48;x++){
    const j=(y*48+x)*4,p=im.data
    if(!p[j+3]||p[j]<180)continue
    const heat= Math.sin(t*2+y*.27)+Math.cos(t+x*.27)
    p[j+1]=Math.min(255,p[j+1]+Math.round(22*heat))
    if(y>39&&Math.abs(x-24)<(y-38)*.26+heat*1.6&&y<60)p.set([255,235,157,255],j)
  }
  for(let k=0;k<4;k++){
    const age=(i+2*k)%8,x=Math.round(9+k*10+Math.sin(t+k)*3),y=37-age*5
    im.data.set([255,175+age*7,72,255],(48*y+x)*4)
    if(age<5)im.data.set([255,98,42,255],(48*(y+1)+x)*4)
  }
  return im
})
const bowls=flames.map(f=>{
  const im=blank(48,99)
  composite(im,input.brazier,6,57)
  composite(im,f,0,4)
  return im
})
const active=candles('beacon_active',31)
const ring=candles('portal_veil',84)
const clips={...Object.fromEntries(list.map(o=>[o.key,[input[o.key]]])),glow_pool:[glow],fire:flames,
  burning_bowl:bowls,beacon_pulse:active,gate_light:ring,lamp_light:candles('camp_lamp',25),
  candle_light:candles('candle',12),forge_light:candles('ember_forge',80)}
// 96 px = 8 studs. Use one 2x2 tile block per SurfaceGui label.
for(const [i,layout] of ['0001','1000','0102','2010','1111'].entries()){
  const block=blank(96,96)
  for(let k=0;k<4;k++)composite(block,input[['arena_slate','arena_worn','arena_crack'][layout[k]]],k%2*48,Math.floor(k/2)*48)
  clips[i===4?'border':'stone_'+i]=[block]
}
const sheet=blank(1024,1024), rects={}
let left=2,top=2,row=0,count=0
for(const [key,seq] of Object.entries(clips).sort((a,b)=>b[1][0].height-a[1][0].height)){
  rects[key]=seq.map(im=>{
    const {width:w,height:h}=im
    if(left+w>1022){top+=row+4;row=0;left=2}
    assert(top+h<=1022,key)
    const frame={offset:[left,top],size:[w,h]}
    PNG.bitblt(im,sheet,0,0,w,h,left,top)
    left+=w+4;row=Math.max(row,h);count++
    return frame
  })
}
function clip(name,fps=8){
  return {atlas,fps,loop:rects[name].length>1,flipXAllowed:false,cellSize:rects[name][0].size,frames:rects[name]}
}
const arena=entities.env_arena_pack
arena.note='Solar sanctuary environment from project-supplied PNGs. Legacy glow_pool retained.'
arena.clips=Object.fromEntries(['stone_0','stone_1','stone_2','stone_3','border','glow_pool','burning_bowl','sun_pillar'].map(k=>[k,clip(k)]))
arena.clips.sundial_seal=clip('outer_dial')
function prop(key,clips){
  const [w,h]=rects[key][0].size
  return {cellSize:[w,h],feetAnchorPx:[w/2,h-1],nativeBodyHeightPx:h,recommendedDisplayScale:1,recommendedWorldHeightStuds:h/12,clips}
}
entities.env_prop_crate=prop('cover_crate',{idle:clip('cover_crate'),damaged:clip('cover_damaged')})
entities.dawn_beacon=prop('beacon_dark',{idle:clip('beacon_dark'),activate:clip('beacon_pulse')})
delete manifest.atlases['atlas_dawn_beacon_obelysk.png']
manifest.atlases[atlas]={size:[1024,1024],frameCount:count,emptyFrames:[]}
manifest.sourceLicense='Mixed sources. See CREDITS.md and assets/environment/README.md.'
write(pkg+atlas,sheet)
fs.writeFileSync(pkg+'atlas_manifest.json',JSON.stringify(manifest,null,2)+'\n')
fs.writeFileSync(art+'atlas.json',JSON.stringify({atlas,fps:8,rects},null,2)+'\n')
const gif=GIFEncoder()
for(let i=0;i<8;i++){
  const stage=blank(360,128)
  for(let j=0;j<stage.data.length;j+=4)stage.data.set([28,33,48,255],j)
  for(const [seq,x,y] of [[bowls,12,17],[active,80,20],[ring,156,19],[clips.lamp_light,249,72],[clips.forge_light,273,36]])composite(stage,seq[i],x,y)
  const palette=quantize(stage.data,256)
  gif.writeFrame(applyPalette(stage.data,palette),360,128,{palette,delay:i%2?130:120})
}
gif.finish()
fs.writeFileSync(art+'motion.gif',gif.bytes())
console.log(count,'frames, atlas height',top+row)
// Preview the proposed 48 x 38 stud camp. No server or spawn logic.
function camp(i){
  const dst=blank(576,456)
  const put=(key,x,y)=>{const seq=clips[key],s=seq[i%seq.length];composite(dst,s,x-Math.floor(s.width/2),y-s.height)}
  for(let y=0;y<456;y+=48)for(let x=0;x<576;x+=48)
    composite(dst,input[x==240||x==288?'processional_path':'camp_flagstone'],x,y)
  for(let y=0;y<456;y++) for(let x=0;x<576;x++){
    const j=4*(576*y+x)
    if(x>=270&&x<306){
      const a=(y%48*48+(x-270)%28+10)*4
      input.processional_path.data.copy(dst.data,j,a,a+4)
    }
    const edge=Math.min(1, Math.hypot((x-288)/316,(y-228)/255))
    for(let k=0;k<3;k++)dst.data[j+k]*=.83-edge*.32
  }
  function light(x,y,r,amount){
    for(let v=Math.max(y-r,0);v<Math.min(456,y+r);v++)for(let u=Math.max(x-r,0);u<Math.min(576,x+r);u++){
      const a=amount*Math.max(0,1-Math.hypot(x-u,(y-v)*1.12)/r)**2
      const j=(Math.floor(v/2)*2*576+Math.floor(u/2)*2)*4
      for(const h of [j,j+4,j+2304,j+2308])for(let k=0;k<3;k++)dst.data[h+k]=Math.min(255,dst.data[h+k]+[40,22,6][k]*a)
    }
  }
  light(288,272,116,1+Math.sin(i*Math.PI/4)*.1)
  light(288,99,105,.65)
  light(476,238,80,.64)
  for(let x of [211,365])for(let y of [135,349])light(x,y,48,.48)
  for(let x=0;x<576;x+=48)put('camp_parapet',x+24,472)
  for(let x=0;x<576;x+=48)put('camp_parapet',x+24,49)
  for(let x of [36,177,399,540]){
    put('sun_pillar',x,74)
    put('camp_banner',x,79)
    put('ivy',x+17,66)
  }
  put('dawn_gate',288,123)
  put('gate_light',288,123)
  put('ready_ring',288,208)
  for(let [x,y] of [[288,120],[244,163],[332,163],[288,207]])put(y<200?'ready_lit':'ready_dim',x,y+10)
  put('sun_mosaic',288,335)
  put('camp_tent',100,141)
  for(let x of [50,105,160])put('class_plinth',x,176)
  put('training_dummy',81,259)
  put('supply_crate',29,264)
  put('barrel',45,283)
  put('pine',20,370)
  put('camp_bench',113,302)
  put('rubble',172,275)
  put('moss',120,105)
  put('camp_bench',447,303)
  put('pine',550,352)
  put('wardrobe',495,146)
  put('barrel',545,210)
  put('tool_rack',427,145)
  put('forge_light',478,244)
  put('anvil',435,261)
  put('sack',542,259)
  put('hearth_base',288,302)
  put('fire',288,275)
  for(let x of [211,365]){
    put('lamp_light',x,143)
    put('lamp_light',x,356)
  }
  put('guide_sign',219,405)
  put('codex',111,397)
  put('books',74,405)
  put('mode_board',461,395)
  for(let x of [20,103,181,403,519,559]){
    put('grass',x,424)
    put('moss',x+1,438)
  }
  return dst
}
write(art+'camp-preview.png',camp(3))
const anim=GIFEncoder()
for(let i=0;i<8;i++){
  const frame=camp(i), palette=quantize(frame.data,256)
  anim.writeFrame(applyPalette(frame.data,palette),576,456,{palette,delay:i%2?130:120})
}
anim.finish()
fs.writeFileSync(art+'camp-preview.gif',anim.bytes())
