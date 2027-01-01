// Register the repository rifle and both hands in the same 64px pose.
// No combat state or network messages. The unarmed layers remain untouched.
const fs=require('node:fs')
const path=require('node:path')
const {PNG}=require('pngjs')
const assert=require('node:assert/strict')
// Sample only the artwork region on the source pixel grid. Keep source PNGs intact.
function sprite(name, size, top, bottom){
  const src=PNG.sync.read(fs.readFileSync(path.join(__dirname,'AnhVuKhi',name+'.png')))
  assert(src.width===1024 && src.height===1024)
  const img=new PNG({width:size,height:size})
  const center=i=>Math.floor((i+.5)*1024/size)
  for(let y=top;y<=bottom;y++)for(let x=1;x<size-1;x++){
    const p=(center(y)*1024+center(x))*4
    if(src.data[p+3]>160)img.data.writeUInt32LE((src.data.readUInt32LE(p)|0xff000000)>>>0,4*(y*size+x))
  }
  return img
}
const rifle=sprite('rifle_turn_E',80,28,51)
const staff=sprite('staff_turn_E',80,31,48)
const pitch=[0,0,2,2,2,0,0,0]
const drawGun=(gx,gy,degrees,scale=.55,wand=false,empty=false)=>{
  const r=degrees*Math.PI/180,c=Math.cos(r),s=Math.sin(r)
  const [px,py]=wand?[26,40]:[28,46],source=wand?staff:rifle
  function socket(x,y){
    const dx=x-px,dy=y-py
    return [gx+Math.round(scale*(dx*c-dy*s)),gy+Math.round(scale*(dx*s+dy*c))]
  }
  const img=new PNG({width:64,height:64})
  // Nearest opaque texel within the destination footprint preserves the
  // single-pixel barrel and sight. No translucent interpolation.
  const best=new Float32Array(4096).fill(Infinity)
  for(let y=0;y<source.height;y++)for(let x=0;x<source.width;x++){
    if(empty && x>=37 && x<=46 && y>=44)continue
    const src=(80*y+x)*4
    if(!source.data[src+3])continue
    const [u,v]=socket(x,y)
    assert(u>=0 && u<64 && v>=0 && v<64,'rifle clipped')
    const err=(scale*((x-px)*c-(y-py)*s)+gx-u)**2+(scale*((x-px)*s+(y-py)*c)+gy-v)**2
    const i=64*v+u
    if(err<best[i]){
      best[i]=err
      source.data.copy(img.data,i*4,src,src+4)
    }
  }
  if(wand)return {img,grip:[gx,gy],support:socket(47,40),seed:socket(67,40)}
  return {img,grip:socket(28,46),support:socket(53,40),muzzle:socket(76,36)}
}

module.exports=function equip({views,read,spans,lifts,drawArms}){
  const mounts={}
  for(const [view,sequence] of Object.entries(views)){
    const side=view==='side',back=view==='back'
    const body=read('base_'+view),coat=read('top_hoodie_'+view)
    mounts[view]=[]
    sequence.forEach((pose,f)=>{
      const idle=f===16
      const bob=(side||back?0:-1)+(idle?0:lifts[f%8])
      const sway=idle||side?0:Math.round(Math.cos((f-1)*Math.PI/8))*(back?-1:1)
      const gx=(side?34:back?29:31)+sway
      const gy=(side?43:back?42:44)+bob
      const angle=(side?8:back?-17:24)+(idle?0:pitch[f%8])
      const {img,grip,support,muzzle}=drawGun(gx,gy,angle)
      const gun=['rifle',spans(img,0)]
      mounts[view].push({grip,support,muzzle})
      const arms=drawArms({view,grip,support,bob,sway,body,coat})
      // The static side base contains baked arms. Replace its torso and
      // hoodie only while equipped to avoid a second pair of hands.
      if(side && idle){
        for(const [name,source,x0,x1] of [['body',body,26,41],['coat',coat,26,41]]){
          const trimmed=new PNG({width:64,height:64})
          source.data.copy(trimmed.data)
          for(let y=32;y<=50;y++)for(let x=0;x<64;x++){
            if(x<x0 || x>x1)trimmed.data.writeUInt32LE(0,4*(y*64+x))
          }
          const i=pose.findIndex(([k])=>k===name)
          pose.splice(i+1,0,['carry_'+name,spans(trimmed,0,-1)])
        }
      }
      const group=Object.entries(arms).map(([k,v])=>[k,spans(v,0)])
      const under=group.filter(([k])=>k.startsWith('holdFar'))
      const over=group.filter(([k])=>!k.startsWith('holdFar'))
      const at=k=>pose.findIndex(([name])=>name===k)
      if(back){
        // Carry across the chest, behind the body and backpack from the rear.
        pose.unshift(...under,gun,...over)
      }else{
        const cut=at('head')>=0?at('head'):at('hair')
        pose.splice(cut,0,...under,gun,...over)
      }
      for(const [x,y] of [grip,support]){
        assert(arms.holdHands.data[4*(arms.holdHands.width*y+x)+3],view+' missing hand contact')
      }
    })
  }
  return mounts
}

// One pose per angle and kick stage. The locomotion cycle supplies bob at runtime.
module.exports.aim=function({read,spans,drawArms}){
  const banks=[]
  for(let deg=-90;deg<=90;deg+=5){
    const view=deg<-35?'back':deg>35?'front':'side'
    const body=read('base_'+view),coat=read('top_hoodie_'+view)
    // Rear projection carries the barrel past the hair on the leading shoulder.
    const projected=deg < -35 ? -35+(deg+35)*.48 : deg
    const r=projected*Math.PI/180,sy=Math.sin(r),cx=Math.cos(r)
    const scale=.54-.08*Math.max(sy,0)**2
    const stages=[]
    for(const kick of [0,1,2]){
      const angle=projected-kick*2*cx
      // Lift the barrel to shoulder level. Offset vertical aim beside the head.
      const offset=view==='back'?Math.max(0,23-26*cx):0
      const gx=Math.round(32+offset-sy*scale*10-kick*cx)
      const gy=Math.round(36+cx*scale*10-kick*sy+(view==='back'?2:0))
      const {img,grip,support,muzzle}=drawGun(gx,gy,angle,scale)
      if(view==='back')assert(muzzle[0]>=51,'rear muzzle occluded')
      const arms=drawArms({view,grip,support,bob:0,sway:0,body,coat,aiming:true})
      const parts=Object.entries(arms).map(([k,v])=>[k,spans(v,0)])
      parts.splice(2,0,['rifle',spans(img,0)])
      for(const [x,y] of [grip,support])assert(arms.holdHands.data[4*(arms.holdHands.width*y+x)+3])
      stages.push({parts,mount:{grip,support,muzzle}})
    }
    banks.push({view,stages})
  }
  return banks
}

// East-facing QA cycle. The actor's legs, clothes and facing remain runtime layers.
module.exports.reload=function({read,spans,drawArms,aim}){
  const view='side',body=read('base_side'),coat=read('top_hoodie_side')
  // grip x/y, pitch, optional free hand x/y. The last pose is the actual aim sprite.
  const keys=[
    [32,42,3],[31,43,9],[31,43,13,42,44],[31,43,13,40,47],
    [31,43,13,45,50],[31,43,13,41,49],[31,43,13,38,47],
    [31,44,13,38,48],[31,43,12,42,45],[31,43,9],[32,42,4]
  ]
  const frames=keys.map(([x,y,angle,hx,hy],i)=>{
    const free=i>=3 && i<=5
    const gun=drawGun(x,y,angle,.54,false,free)
    const grip=gun.grip,support=hx===undefined?gun.support:[hx,hy]
    if(free){
      // A single blue token with a gold stripe travels with the supporting palm.
      const colors=[0xff291c20,0xff995634,0xffd89f62,0xff51cffa]
      for(let v=-3;v<=3;v++)for(let u=-2;u<=2;u++){
        const px=hx+u-Math.round(v*(i===4?.8:.3)),py=hy+v
        const edge=Math.abs(v)===3||Math.abs(u)===2
        gun.img.data.writeUInt32LE(colors[edge?0:v===2?3:u===0?2:1],4*(py*64+px))
      }
    }
    const arms=drawArms({view,grip,support,bob:0,sway:0,body,coat,aiming:true})
    const parts=Object.entries(arms).map(([k,v])=>[k,spans(v,0)])
    parts.splice(2,0,['rifle',spans(gun.img,0)])
    return {parts,mount:{grip,support,muzzle:gun.muzzle}}
  })
  return [...frames,aim[18].stages[0]]
}

// Shared hip poses. Play outward for holstering and inward for drawing.
module.exports.swap=function({read,spans,drawArms}){
  const poses={}
  for(const view of ['side','front','back']){
    const back=view==='back',front=view==='front'
    const body=read('base_'+view),coat=read('top_hoodie_'+view)
    const pose=(weapon,low)=>{
      const staff=weapon==='staff'
      const x=back? (low?32:36) : (low?26:staff?28:31)
      const y=low?47:45
      const angle=back?(low?-12:-28):front?(low?19:31):(low?22:15)
      const scale=(staff?.55:.54)-(front?.08:0)
      const item=weapon?drawGun(x,y,angle,scale,staff):null
      const grip=item?item.grip:[back?29:26,47]
      const support=item?item.support:[39,46]
      const arms=drawArms({view,grip,support,bob:0,sway:0,body,coat,aiming:true})
      const parts=Object.entries(arms).map(([k,v])=>[k,spans(v,0)])
      if(!item)return {parts,mount:{}}
      const {img,...mount}=item
      parts.splice(2,0,[weapon,spans(img,0)])
      return {parts,mount}
    }
    poses[view]={clear:pose(null,true)}
    for(const weapon of ['rifle','staff'])poses[view][weapon]=[pose(weapon,false),pose(weapon,true)]
  }
  return poses
}

module.exports.magic=function({read,spans,drawArms}){
  const banks=[]
  for(let deg=-90;deg<=90;deg+=5){
    const view=deg<-35?'back':deg>35?'front':'side'
    const body=read('base_'+view),coat=read('top_hoodie_'+view)
    const stages=[]
    // Zero-based Aim.luau poses: tilt, vertical offset and forward push.
    // Move the entire staff between poses, with both hands fixed in its local space.
    const gestures=[
      [0,0,0], [0,-2,2], [0,-2,2], [9,1,0], [6,1,0],
      [3,0,0], [1,-1,-1], [0,-2,-1], [0,-2,0],
      [0,-2,2], [0,-2,2], [0,-2,2], [0,-2,1],
      [0,-1,1], [0,-1,0]
    ]
    for(const [tilt,lift,push] of gestures){
      const angle=view==='back'?Math.max(-56,Math.min(-36,deg+tilt)):Math.min(72,deg+tilt)
      const r=angle*Math.PI/180
      const gx=(view==='back'?39:29)+Math.round(push*Math.cos(r)),gy=42+lift+Math.round(push*Math.sin(r))
      const {img,grip,support,seed}=drawGun(gx,gy,angle,.55-.17*Math.max(0,Math.sin(r))**2,true)
      const arms=drawArms({view,grip,support,bob:0,sway:0,body,coat,aiming:true})
      const parts=Object.entries(arms).map(([k,v])=>[k,spans(v,0)])
      parts.splice(2,0,['staff',spans(img,0)])
      stages.push({parts,mount:{grip,support,seed}})
    }
    banks.push({view,stages})
  }
  return {banks,bolt:spans(sprite('staff_travel_E',64,26,37),0),flash:spans(sprite('rifle_flash_E_F02',64,24,39),0)}
}
