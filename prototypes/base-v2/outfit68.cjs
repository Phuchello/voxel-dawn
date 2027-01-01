// Internal preview only. Run with the art/ directory from #68 a9761f9 and an output folder.
const fs = require('node:fs')
const path = require('node:path')
const assert = require('node:assert/strict')
const {PNG} = require('pngjs')
const {step} = require('./contact-study.cjs')
const [, , source, dest] = process.argv
const read = name => {
  const png = PNG.sync.read(fs.readFileSync(path.join(source, name+'.png')))
  assert(png.width === 64 && png.height === 64)
  return png
}
const [body, hair, coat, skirt, shoes, pack] =
  ['base','hair_bob','top_hoodie','bottom_skirt','shoes_socks','back_pack'].map(k=>read(k+'_side'))
const sheet = new PNG({width:1024,height:64})
let layers = {}
let frame, target
function layer(name) {
  target = layers[name] ??= new PNG({width:1024,height:64})
}
function pixel(img,x,y,u,v) {
  const index = 4*(y*64+x)
  if (!img.data[index+3]) return
  u=Math.round(u)
  v=Math.round(v)
  assert(u>=0 && u<64 && v>=0 && v<64)
  target.data.writeUInt32LE(img.data.readUInt32LE(index),4*(v*1024+frame*64+u))
}
function crop(img,x0,y0,x1,y1,dx,dy) {
  for(let y=y0;y<=y1;y++) for(let x=x0;x<=x1;x++) pixel(img,x,y,x+dx,y+dy)
}
// Sample a source strip along a bone. Only the limb rotates. The skull and
// torso keep native pixel dimensions, independent of ground contact.
function bone(img,patch,a,b) {
  const [x,y,w,h,slope=0]=patch
  const dx=b[0]-a[0],dy=b[1]-a[1],len=Math.hypot(dx,dy)
  for(let v=Math.min(a[1],b[1])-4;v<=Math.max(a[1],b[1])+4;v++){
    for(let u=Math.min(a[0],b[0])-4;u<=Math.max(a[0],b[0])+4;u++){
      const t=((u-a[0])*dx+(v-a[1])*dy)/len
      const i=Math.round(((u-a[0])*dy-(v-a[1])*dx)/len+(w-1)/2)
      if(i<0 || i>=w || t < -1 || t>len+1) continue
      const j=Math.max(0,Math.min(h-1,Math.round(t/len*(h-1))))
      pixel(img,x+i+Math.round(slope*j),y+j,u,v)
    }
  }
}
// One leg's contact, load, push, flight and recovery. The other is half a cycle away.
const soles=[[6,61],[4,61],[2,61],[0,61],[-2,61],[-5,59],[-8,56],[-10,54],
  [-10,53],[-9,54],[-7,56],[-4,57],[0,57],[3,56],[6,56],[7,58]]
const lifts=[-1,0,0,0,-1,-2,-3,-2]
const swing=[-7,-6,-4,-1,2,5,7,8,8,7,5,3,0,-2,-5,-7]
for(frame=0;frame<16;frame++){
  const bob=lifts[frame%8]
  function leg(far) {
    const i=(frame+(far?0:8))%16
    const [offset,y]=soles[i],hip=far?35:30,x=hip+offset
    const knee=[hip+Math.round(offset/2)+(i>=7 && i<=13?4:2),Math.min(54+bob,y-2)]
    layer(far?'farLeg':'nearLeg')
    bone(body,[26,54,6,3],[hip,49+bob],knee)
    bone(body,[26,54,5,4],knee,[x,y-3])
    layer(far?'farFoot':'nearFoot')
    crop(body,35,57,42,61,x-37,y-61)
    layer(far?'farShoe':'nearShoe')
    if(far) crop(shoes,35,54,43,62,x-37,y-62)
    else crop(shoes,25,54,32,63,x-28,y-63)
  }
  function arm(far,dressed) {
    const s=swing[(frame+(far?8:0))%16],x=far?39:27
    const shoulder=[x,37+bob],elbow=[x+s,44+bob-Math.round(Math.abs(s)/3)]
    const hand=[x+s+5,elbow[1]-Math.round(s*0.62)]
    layer((far?'far':'near')+(dressed?'Sleeve':'Arm'))
    const img=dressed?coat:body
    bone(img,dressed?[23,36,6,6,-0.4]:[24,36,5,7,-0.4],shoulder,elbow)
    bone(img,dressed?[21,40,5,6,-0.2]:[22,40,5,6,-0.4],elbow,hand)
    crop(body,19,46,24,50,hand[0]-22,hand[1]-48)
  }
  layer('pack');crop(pack,0,0,63,63,-1,bob)
  arm(true,false);arm(true,true)
  leg(true);leg(false)
  layer('body')
  crop(body,27,32,39,36,0,bob)
  crop(body,27,37,40,46,0,bob)
  crop(body,26,47,41,53,0,bob)
  layer('skirt');crop(skirt,0,0,63,63,0,bob)
  layer('coat');crop(coat,26,31,41,48,0,bob)
  arm(false,false);arm(false,true)
  layer('head');crop(body,0,0,63,31,0,bob)
  layer('hair');crop(hair,0,0,63,31,0,bob)
}
function visible(k,opts){
  if(/Shoe$/.test(k))return opts.shoes
  if(/Foot$/.test(k))return !opts.shoes
  if(/Arm$/.test(k))return !opts.coat
  if(/Sleeve$/.test(k))return opts.coat
  return opts[k]??true
}
for(const [k,img] of Object.entries(layers)){
  if(!visible(k,{coat:true,shoes:true}))continue
  for(let i=0;i<img.data.length;i+=4) if(img.data[i+3])sheet.data.writeUInt32LE(img.data.readUInt32LE(i),i)
}
for(let i=0;i<16;i++){
  assert.equal(step(i*2).frame,i)
  for(const key of ['nearFoot','farFoot','nearShoe','farShoe']){
    const a=layers[key].data
    let bottom=-1
    for(let y=0;y<64;y++)for(let x=0;x<64;x++)if(a[(y*1024+i*64+x)*4+3])bottom=y
    assert.equal(bottom,soles[(i+(key.startsWith('far')?0:8))%16][1],key+' '+i)
  }
}
fs.mkdirSync(dest,{recursive:true})
fs.writeFileSync(path.join(dest,'Outfit-16.png'),PNG.sync.write(sheet))
const data=Object.fromEntries(Object.entries(layers).map(([k,v])=>[k,PNG.sync.write(v).toString('base64')]))
const template=fs.readFileSync(path.join(__dirname,'outfit68.html'),'utf8')
fs.writeFileSync(path.join(dest,'Hero-68.html'),template.replace('/*LAYERS*/',JSON.stringify(data)).replace('/*VISIBLE*/',visible.toString()))
console.log('PASS: 16 poses, 64 sole checks, '+Object.keys(data).length+' modular layers')
if(process.argv.includes('--studio')){
  const palette=new Map(), poses=[]
  function spans(img,f,dy=0){
    const rows=[]
    for(let i=0;i<4096;i++){
      const src=(Math.floor(i/64)-dy)*img.width+64*f+i%64
      if(src<0 || src*4>=img.data.length) continue
      const rgba=img.data.readUInt32LE(src*4)
      if(!(rgba>>>24))continue
      if(!palette.has(rgba))palette.set(rgba,palette.size+1)
      const id=palette.get(rgba),n=rows.length
      if(n && rows[n-1]===id && rows[n-3]+rows[n-2]===i)rows[n-2]++
      else rows.push(i,1,id)
    }
    return rows
  }
  for(let f=0;f<16;f++)poses.push(Object.entries(layers).map(([k,v])=>[k,spans(v,f)]))
  poses.push(Object.entries({pack,body,skirt,coat,shoes,hair}).map(([k,v])=>[k,spans(v,0,k==='shoes'?-2:-1)]))
  // Only static front/back art exists in #68. Articulate separate limbs on
  // the same contact clock as side view. Screen y increases toward camera.
  const views={side:poses}
  for(const view of ['front','back']){
    const back=view==='back'
    const [base,hair,coat,skirt,shoes,pack]=
      ['base','hair_bob','top_hoodie','bottom_skirt','shoes_socks','back_pack'].map(k=>read(k+'_'+view))
    const sequence=views[view]=[]
    const preview=new PNG({width:1024,height:128})
    for(let pose=0;pose<=16;pose++){
      frame=pose%16
      const idle=pose===16
      const bob=(back?0:-1)+(idle?0:lifts[frame%8])
      const sway=idle?0:Math.round(Math.cos((frame-1)*Math.PI/8))
      const shift=back?-sway:sway
      // Per-frame ordering puts the trailing arm behind the rib cage.
      layers={}
      const legs=[-1,1].map(sign=>{
        const i=(frame+((sign===1)!==back?0:8))%16
        const lead=idle?0:Math.cos((i+1)*Math.PI/8)
        const heel=idle?61:(back
          ? [57,58,59,60,61,61,60,58,57,56,56,56,56,56,56,56]
          : [61,60,59,58,57,56,55,54,53,53,54,55,56,57,58,59])[i]
        return {sign,i,heel,reach:(back?1:-1)*lead}
      })
      function arm({sign,reach},dressed){
        const shoulder=[32+sign*(back?6:8)+shift,36+bob]
        let elbow=[32+sign*11+shift,43+bob-Math.round(2*Math.abs(reach))]
        let hand=[32+sign*(idle?11:Math.round(10-5*reach))+shift,
          (idle?47:44-Math.round(4*reach+2*reach*reach))+bob]
        if(back && !idle){
          // Positive reach: the elbow travels back toward the viewer while
          // the bent forearm points forward. Negative: the wrist passes
          // behind the torso. Swap depth only on the neutral passing keys.
          const trail=Math.max(0,reach), forward=Math.max(0,-reach)
          elbow=[32+shift+sign*Math.round(10+trail-3*forward),
            43+bob-Math.round(2*trail+3*forward)]
          hand=[32+shift+sign*Math.round(10-6*forward),
            47+bob-Math.round(3*trail+10*forward)]
        }
        layer((sign<0?'l':'r')+(dressed?'Sleeve':'Arm'))
        const cloth=dressed?coat:base
        const start=back?21:22
        bone(cloth,[start,36,5,7,-.45],shoulder,elbow)
        if(Math.hypot(hand[0]-elbow[0],hand[1]-elbow[1])>=1)
          bone(cloth,[start-2,40,5,5,-.23],elbow,hand)
        if(!back || idle || reach>-.5)
          crop(base,back?17:18,46,back?22:23,49,hand[0]-(back?20:21),hand[1]-47)
      }
      const behind=leg=>back && !idle ? (leg.i>=3 && leg.i<11) : leg.reach<0
      for(const leg of legs)if(behind(leg)){arm(leg,false);arm(leg,true)}
      for(const {sign,i,heel} of legs){
        const left=sign<0, prefix=left?'l':'r'
        const x=32+sign*(idle?5:[5,5,5,5,5,6,6,6,6,5,5,4,4,4,5,5][i])
        const knee=[x,Math.min(heel-3,55+bob)]
        layer(prefix+'Leg')
        bone(base,[25,54,6,3],[32+sign*4,49+bob],knee)
        if(heel-2>knee[1])bone(base,[25,54,5,3],knee,[x,heel-2])
        const dx=x-(left?27:37)
        layer(prefix+'Foot')
        crop(base,left?21:32,57,left?31:43,62,dx,heel-(back?61:62))
        layer(prefix+'Shoe')
        crop(shoes,left?21:32,54,left?31:43,63,dx,heel-(back?62:63))
        for(const suffix of ['Foot','Shoe']){
          const bytes=layers[prefix+suffix].data
          let bottom=-1
          for(let y=0;y<64;y++)for(let u=0;u<64;u++)
            if(bytes[4*(y*1024+64*frame+u)+3])bottom=y
          assert.equal(bottom,heel,view+' '+frame+' '+prefix+suffix)
        }
      }
      layer('body')
      crop(base,26,33,37,39,shift,bob)
      if(back){
        crop(base,24,34,25,39,shift,bob)
        crop(base,38,34,39,39,shift,bob)
      }
      crop(base,25,40,38,42,shift,bob)
      crop(base,24,43,39,47,shift,bob)
      crop(base,back?23:24,48,40,53,0,bob)
      layer('skirt');crop(skirt,0,0,63,63,0,bob)
      // In rear view the lifted heel comes toward the camera. Keep the
      // sole in front of the hem, leaving the sock behind it.
      if(back && !idle)for(const {sign,i,heel} of legs){
        if(i<5 || i>13)continue
        const prefix=sign<0?'l':'r'
        for(const suffix of ['Foot','Shoe']){
          const src=layers[prefix+suffix]
          layer(prefix+'Heel'+suffix)
          for(let y=heel-4;y<=heel;y++){
            const start=(y*1024+frame*64)*4
            src.data.copy(target.data,start,start,start+256)
          }
        }
      }
      layer('coat');crop(coat,25,31,39,47,shift,bob)
      layer('pack');crop(pack,0,0,63,63,shift,bob+(idle?0:frame%8===5?1:0))
      for(const leg of legs)if(!behind(leg)){arm(leg,false);arm(leg,true)}
      layer('head');crop(base,0,0,63,32,shift,bob)
      layer('hair');crop(hair,0,0,63,63,shift,bob)
      sequence.push(Object.entries(layers).map(([k,v])=>[k,spans(v,frame)]))
      if(!idle)for(const [key,img] of Object.entries(layers)){
        for(let row=0;row<2;row++){
          if(!visible(key,{coat:!row,shoes:!row,pack:!row,skirt:false,hair:true}))continue
          for(let y=0;y<64;y++)for(let x=0;x<64;x++){
            const p=4*(y*1024+64*frame+x)
            if(img.data[p+3])preview.data.writeUInt32LE(img.data.readUInt32LE(p),p+row*64*1024*4)
          }
        }
      }
    }
    fs.writeFileSync(path.join(dest,view+'-16.png'),PNG.sync.write(preview))
  }
  function drawArms({view,grip,support,bob,sway,body,coat,aiming}){
    frame=0
    layers={}
    const side=view==='side',back=view==='back'
    for(const far of [true,false]){
      const hand=far?support:grip
      const shoulder=[(far?39:side?27:25)+sway,36+bob]
      const elbow=[(far?side?42:43:side?26:22)+sway,(back?43:45)+bob]
      if(aiming){
        elbow[0]=Math.round((shoulder[0]+hand[0])/2)+(far?2:-3)
        elbow[1]=Math.round((shoulder[1]+hand[1])/2)+5
      }
      for(const dressed of [false,true]){
        layer((far?'holdFar':'holdNear')+(dressed?'Sleeve':'Arm'))
        const src=dressed?coat:body
        const sx=side?(dressed?23:24):back?21:22
        bone(src,[sx,36,5,6,-.4],shoulder,elbow)
        bone(src,[sx-2,40,5,5,-.25],elbow,hand)
      }
      layer('holdHands')
      const cx=side?22:back?20:21
      const cy=side?48:47
      crop(body,cx-2,cy-1,cx+2,cy+1,hand[0]-cx,hand[1]-cy)
    }
    return layers
  }
  const mounts=require('./rifle68.cjs')({views,read,spans,lifts,drawArms})
  const aim=require('./rifle68.cjs').aim({read,spans,drawArms})
  const magic=require('./rifle68.cjs').magic({read,spans,drawArms})
  const reload=require('./rifle68.cjs').reload({read,spans,drawArms,aim})
  const swap=require('./rifle68.cjs').swap({read,spans,drawArms})
  const rig={magic,reload,swap,palette:[...palette.keys()],views,mounts,aim,lifts}
  const moduleText='return game:GetService("HttpService"):JSONDecode([=['+JSON.stringify(rig)+']=])'
  fs.writeFileSync(path.join(dest,'OutfitData.luau'),moduleText)
}
